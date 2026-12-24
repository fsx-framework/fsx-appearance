-- SPDX-License-Identifier: Apache-2.0
-- The look and the outfits of each player's character: read from the core
-- once, then kept while the character is played. Every change is saved
-- before anybody hears that it happened.

Store = { records = {} }

local LOOK, OUTFIT = 'look', 'outfit.'
local OLD = 'fsx_characters' -- looks from before this package ran
local AGAIN = 15000 -- ms until a paid look that was not saved is tried again

--- The actor of `rec` while its character is still played, or nil.
function Store.actor(rec)
    if rec.gone then return nil end
    local id, actor = FSXBase.character(rec.source)
    return id == rec.id and actor or nil
end

--- Every value of this package for `actor`: { [key] = { value, version } },
--- or nil and a code.
local function readAll(actor)
    local out, cursor = {}, nil
    repeat
        local page, err = FSX.data.get(actor, { cursor = cursor })
        if type(page) ~= 'table' or type(page.items) ~= 'table' then return nil, err and err.code or 'UNAVAILABLE' end
        for _, item in ipairs(page.items) do out[item.key] = { value = item.value, version = item.version } end
        cursor = page.nextCursor
    until not cursor
    return out
end

--- The look the character script saved before this package ran, or nil.
--- False when it cannot be known now.
local function readOld(actor)
    local page, err = FSX.data.get(actor, { namespace = OLD, keys = { LOOK } })
    if type(page) == 'table' and type(page.items) == 'table' then
        return page.items[1] and Look.clean(page.items[1].value, Marks.known) or nil
    end
    local code = err and err.code
    -- Not allowed to read them: there are none for this server.
    if code == 'FORBIDDEN' or code == 'INVALID_ARGUMENT' or code == 'UNSUPPORTED' then return nil end
    return false
end

local function load_(rec, actor)
    local all, code = readAll(actor)
    if not all then return code end
    local saved = all[LOOK]
    rec.look = saved and Look.clean(saved.value, Marks.known) or nil
    rec.versions = { [LOOK] = saved and saved.version or nil }
    rec.outfits = {}
    for key, item in pairs(all) do
        local n = key:sub(1, #OUTFIT) == OUTFIT and math.tointeger(tonumber(key:sub(#OUTFIT + 1)))
        if n and type(item.value) == 'table' then
            rec.outfits[n] = item.value
            rec.versions[key] = item.version
        end
    end
    if rec.unsaved then rec.look = rec.unsaved end
    if not rec.look then
        local old = readOld(actor)
        if old == false then return 'UNAVAILABLE' end
        rec.look = old
    end
end

--- What is known of the character player `src` plays, or nil and a code. In
--- a coroutine.
function Store.open(src)
    local id, actor = FSXBase.character(src)
    if not id then return nil, 'NOT_READY' end
    local rec = Store.records[src]
    if rec and rec.id ~= id then
        Store.close(src)
        rec = nil
    end
    if not rec then
        rec = { source = src, id = id, versions = {}, outfits = {} }
        Store.records[src] = rec
    end
    while rec.loading do Ops.pause(50) end
    if rec.ready then return rec end
    if rec.gone then return nil, 'NOT_READY' end
    rec.loading = true
    local ok, code = pcall(load_, rec, actor)
    rec.loading = nil
    if not ok then
        print('[fsx_appearance] ' .. tostring(code))
        return nil, 'UNAVAILABLE'
    end
    if code then return nil, code end
    if rec.gone then return nil, 'NOT_READY' end
    rec.ready = true
    return rec
end

--- What is known already, without asking the core.
function Store.peek(src)
    local rec = Store.records[src]
    return rec and rec.ready and rec.id == FSXBase.character(src) and rec or nil
end

function Store.close(src)
    local rec = Store.records[src]
    if not rec then return end
    Store.records[src] = nil
    rec.gone = true
    Ops.leave(rec)
    if rec.unsaved then print(('[fsx_appearance] character %s left before a paid look was saved'):format(rec.id)) end
end

--- The version the core has for `key` now, or nil when it cannot say.
local function versionOf(rec, key)
    local actor = Store.actor(rec)
    local page = actor and FSX.data.get(actor, { keys = { key } })
    if type(page) ~= 'table' or type(page.items) ~= 'table' then return nil end
    return page.items[1] and page.items[1].version or '0'
end

--- Save `value` as `key`; nil deletes it. `apply()` runs when it is saved,
--- also when the core says so much later. True, or nil and a code.
local function write(rec, key, value, apply)
    local fresh = rec.versions[key] == nil
    local function late(receipt)
        if not Ops.done(receipt) then return end
        rec.versions[key] = value ~= nil and type(receipt.result) == 'table' and receipt.result.version or nil
        apply()
    end
    for _ = 1, 2 do
        local receipt, code = Ops.run(rec, 'save', function(actor, id)
            return FSX.data.set(actor, { key = key, value = value, expectedVersion = rec.versions[key] or '0' }, id)
        end, late)
        if not receipt then return nil, code end
        local ok, why = Ops.done(receipt)
        if ok then
            local result = type(receipt.result) == 'table' and receipt.result or {}
            rec.versions[key] = value ~= nil and (result.version or versionOf(rec, key)) or nil
            apply()
            return true
        end
        if why ~= 'STATE_CHANGED' then return nil, why end
        if fresh and key ~= LOOK then
            -- There is an outfit nobody told us of: read all of them again.
            rec.ready = nil
            return nil, 'BUSY'
        end
        rec.versions[key] = versionOf(rec, key)
    end
    return nil, 'STATE_CHANGED'
end

--- Save a look. True, or nil and a code. Inside Ops.alone.
function Store.look(rec, look)
    return write(rec, LOOK, look, function() rec.look, rec.unsaved = look, nil end)
end

--- A look that is paid counts from now on, and is saved in the background
--- until the core has it.
function Store.keep(rec, look)
    local trying = rec.unsaved ~= nil
    rec.look, rec.unsaved = look, look
    if trying then return end
    CreateThread(function()
        while rec.unsaved and not rec.gone do
            Ops.alone(rec, function()
                if rec.unsaved then return Store.look(rec, rec.unsaved) end
            end)
            if rec.unsaved and not rec.gone then Ops.pause(AGAIN) end
        end
    end)
end

--- Save a look that is paid. Inside Ops.alone.
function Store.paid(rec, look)
    local ok, code = Store.look(rec, look)
    if ok then return end
    print(('[fsx_appearance] a paid look of character %s is not saved yet (%s)'):format(rec.id, tostring(code)))
    Store.keep(rec, look)
end

--- Save outfit `n`; nil deletes it. True, or nil and a code. Inside
--- Ops.alone.
function Store.outfit(rec, n, value)
    return write(rec, OUTFIT .. n, value, function() rec.outfits[n] = value end)
end

AddEventHandler('playerDropped', function() Store.close(source) end)
FSX.on('player.closed', function(e)
    local src = type(e) == 'table' and math.tointeger(tonumber(e.source))
    if src then Store.close(src) end
end)
