-- SPDX-License-Identifier: Apache-2.0
-- A visit: what a player opened, where, and what it may change. The client
-- sends a whole look back; only the parts of this visit are taken from it,
-- the rules are checked, the bill is made again, and then it is paid and
-- saved.

Visit = { open = {} }

local EVENT = GetCurrentResourceName() .. ':'
local ALL = { 'body', 'parents', 'face', 'hair', 'makeup', 'skin', 'clothes', 'tattoos', 'outfits' }
local counter = 0
local WATCH_MS = 500
local watching = false
local required = {} -- [src] = the clothes a script makes the player wear
local handed = {} -- [src] = work clothes the character got here

local function set(list)
    local out = {}
    for _, name in ipairs(list) do out[name] = true end
    return out
end

--- What another script makes player `src` wear, or nil.
function Visit.required(src) return required[src] end

function Visit.require(src, wear)
    required[src] = wear
    FSXBase.send(src, 'required', { wear = wear or false })
end

--- Clothes player `src` got without buying them: a list of { clothes,
--- props }.
function Visit.handed(src)
    local out = { required[src] }
    out[#out + 1] = handed[src]
    return out
end

--- The character plays on in the clothes it left in.
function Visit.hand(src, wear) handed[src] = wear end

--- Whether the player still stands where the visit is.
local function near(src, v, more)
    return not v.at or FSXBase.near(src, v.at, (v.radius or Config.store.radius) + more)
end

--- Whether the player is further from where the visit began than the
--- setting allows, or in another world. Where nobody can tell, no.
local function strayed(src, v)
    local most, far = Config.leave.distance, v.start and FSXBase.reach(src, v.start)
    if most <= 0 or not far then return false end
    return far > most or GetPlayerRoutingBucket(src) ~= v.bucket
end

--- End the visit of player `src`, if it has one.
function Visit.close(src, saved)
    local v = Visit.open[src]
    if not v then return end
    Visit.open[src] = nil
    TriggerEvent(EVENT .. 'closed', src, v.kind, saved == true)
end

--- While someone has a menu open: close it for who has left the place. One
--- that is being paid is left alone.
local function watch()
    if watching then return end
    watching = true
    CreateThread(function()
        while next(Visit.open) do
            Wait(WATCH_MS)
            for src, v in pairs(Visit.open) do
                if not v.saving and strayed(src, v) then
                    Visit.close(src)
                    FSXBase.send(src, 'left', {})
                end
            end
        end
        watching = false
    end)
end

--- Visit `id` of player `src` and what is known of its character, or nil and
--- a code: it must be open, be this character's, and the player must stand
--- there. In a coroutine.
function Visit.check(src, id)
    local v = Visit.open[src]
    if not v or id ~= v.id then return nil, 'CLOSED' end
    if not near(src, v, 4.0) or strayed(src, v) then return nil, 'TOO_FAR' end
    local rec, code = Store.open(src)
    if not rec then return nil, code end
    if v.who ~= rec.id or Visit.open[src] ~= v then return nil, 'CLOSED' end
    return v, rec
end

--- Begin visit `v` = { kind, tabs, prices?, shop?, group?, boss?, from?, at?,
--- radius?, label? } for player `src`. Returns what the client needs, or
--- nil and a code. In a coroutine.
function Visit.begin(src, v)
    local rec, code = Store.open(src)
    if not rec then return nil, code end
    if required[src] and v.kind ~= 'staff' then return nil, 'REQUIRED' end
    if v.kind == 'creation' then
        if rec.look and not v.again then return nil, 'HAS_LOOK' end
    elseif not rec.look then
        return nil, 'NO_LOOK'
    end
    counter = counter + 1
    v.id, v.who, v.set = counter, rec.id, set(v.tabs)
    local body = rec.look and Pieces.body(rec.look.model)
    if v.kind ~= 'creation' and not body then
        -- A ped without a face has clothes only.
        local fits = {}
        for _, tab in ipairs(v.tabs) do
            if tab == 'body' or tab == 'clothes' or tab == 'outfits' then fits[#fits + 1] = tab end
        end
        if #fits == 0 then return nil, 'OTHER_BODY' end
        v.tabs, v.set = fits, set(fits)
    end
    local out = {
        visit = v.id, kind = v.kind, tabs = v.tabs, label = v.label, shop = v.shop, look = rec.look, prices = v.prices,
        rules = v.kind ~= 'staff' and Gate.rules(src) or {}, boss = v.boss, group = v.group,
    }
    if v.kind == 'creation' then
        out.bodies, out.peds = Gate.starts(src)
        if out.peds ~= 'all' and #out.bodies + #out.peds < 2 then
            -- Nothing to choose from.
            for i = #v.tabs, 1, -1 do
                if v.tabs[i] == 'body' then table.remove(v.tabs, i) end
            end
        end
    elseif v.set.body then
        out.peds = Gate.peds(src)
    end
    if v.set.outfits or v.prices then out.outfits = Outfits.list(rec) end
    if v.set.uniforms then
        out.uniforms = Uniforms.list(v.group, v.grade, body)
        if not out.uniforms then return nil, 'UNAVAILABLE' end
    end
    if v.kind == 'creation' or v.kind == 'staff' then
        out.starters = { male = Uniforms.starters('male'), female = Uniforms.starters('female') }
    end
    Visit.close(src)
    if v.kind ~= 'creation' then v.start, v.bucket = FSXBase.position(src), GetPlayerRoutingBucket(src) end
    Visit.open[src] = v
    if v.start then watch() end
    TriggerEvent(EVENT .. 'opened', src, v.kind)
    return out
end

--- Charge `total` dollars. True, or nil and a code.
local function charge(rec, total, shop, late)
    local digits = Config.money.digits
    local amount = ('%d'):format(math.floor(total * 10 ^ digits + 0.5))
    for _, kind in ipairs(Config.money.accounts) do
        local receipt, why = Ops.run(rec, 'payment', function(actor, id)
            return FSX.money.charge(actor, { kind = kind, amount = amount, reason = 'appearance.' .. (shop or 'shop'):gsub('[^a-z0-9_]', '') }, id)
        end, late)
        if receipt then
            local ok, reason = Ops.done(receipt)
            if ok then return true end
            why = reason
        end
        -- An account the server does not have, or with too little: the next.
        if why ~= 'INSUFFICIENT_FUNDS' and why ~= 'INVALID_ARGUMENT' then return nil, why end
    end
    return nil, 'INSUFFICIENT_FUNDS'
end

--- The look that visit `v` makes of what the client sent, or nil and a code.
local function result(rec, v, args)
    if v.kind ~= 'creation' and args.outfit ~= nil and not v.set.clothes then
        local o = v.set.outfits and math.type(args.outfit) == 'integer' and rec.outfits[args.outfit]
        if not o then return nil, 'NOT_FOUND' end
        if not Outfits.fits(o, rec.look) then return nil, 'OTHER_BODY' end
        return Outfits.put(rec.look, o)
    end
    local sent = Look.clean(args.look, Marks.known)
    if not sent then return nil, 'BAD_LOOK' end
    if v.kind == 'creation' then
        if not Gate.start(rec.source, sent.model) then return nil, 'NOT_ALLOWED' end
        if not v.set.clothes and Pieces.body(sent.model) then
            local all = Uniforms.starters(Pieces.body(sent.model))
            local pick = all[1]
            for _, o in ipairs(all) do
                if o.id == args.starter then pick = o end
            end
            sent.clothes, sent.props = {}, {}
            if pick then sent = Look.dressed(sent, pick) end
        end
        sent.tattoos = v.set.tattoos and sent.tattoos or (sent.tattoos and {})
        return sent
    end
    if sent.model ~= rec.look.model and not (v.set.body and Gate.ped(rec.source, sent.model)) then return nil, 'NOT_ALLOWED' end
    local out = Look.merge(rec.look, sent, v.set)
    if not out then return nil, 'BAD_LOOK' end
    -- An outfit of the player can bring its hair and make-up along.
    local o = Config.outfits.hair and v.set.outfits and math.type(args.outfit) == 'integer' and rec.outfits[args.outfit]
    if o and o.hair and Outfits.fits(o, out) and not v.set.hair then
        out.hair = Look.copy(o.hair)
        for id, one in pairs(o.makeup or {}) do out.overlays[id] = Look.copy(one) end
    end
    return out
end

local function finish(src, v, rec, before, names, total)
    Visit.close(src, true)
    if v.kind == 'creation' then TriggerEvent(EVENT .. 'created', src, Look.copy(rec.look)) end
    TriggerEvent(EVENT .. 'saved', src, { kind = v.kind, shop = v.shop, changed = names, paid = total, new = before == nil })
    return { look = rec.look, paid = total }
end

--- The part of Visit.save that nothing else may come between.
local function settle(src, v, rec, args)
    -- An older payment may have gone through by now.
    if not Ops.settle(rec) then return nil, 'BUSY' end
    if Visit.open[src] ~= v then return nil, 'CLOSED' end
    local before = rec.look
    local after, why = result(rec, v, args)
    if not after then return nil, why end
    local owned = Outfits.owned(rec)
    if v.kind ~= 'staff' then
        local rules = Gate.rules(src)
        after = Rules.kept(rules, before, after, owned, v.shop, v.prices)
        if Rules.broken(rules, before, after, v.shop) then return nil, 'NOT_ALLOWED' end
    end
    local names = before and Bill.changes(before, after, owned) or {}
    local total = v.prices and before and Bill.total(v.prices, before, after, owned, v.shop) or 0
    if total > 0 then
        -- The player pays what the page showed, never more.
        if args.total ~= total then return nil, 'PRICE_CHANGED' end
        local paid, problem = charge(rec, total, v.shop, function(receipt)
            -- The answer came late: what is paid is saved.
            if not Ops.done(receipt) then return end
            Store.keep(rec, after)
            FSXBase.send(src, 'wear', { look = after })
        end)
        if not paid then return nil, problem end
        Store.paid(rec, after)
    elseif not before or not Look.same(before, after) then
        local ok, problem = Store.look(rec, after)
        if not ok then return nil, problem end
    end
    return finish(src, v, rec, before, names, total)
end

--- The player is done: check, charge and save. Returns { look, paid }, or
--- nil and a code. In a coroutine.
function Visit.save(src, args)
    local v, rec = Visit.check(src, args.visit)
    if not v then return nil, rec end
    if v.kind == 'locker' then return nil, 'INVALID_ARGUMENT' end
    return Ops.alone(rec, function()
        v.saving = true
        local ok, answer, code = pcall(settle, src, v, rec, args)
        v.saving = nil
        if not ok then error(answer, 0) end
        return answer, code
    end)
end

--- Whether player `src` can put on work outfit `id` of the visit. Returns
--- its clothes, or nil and a code. In a coroutine.
function Visit.uniform(src, args)
    local v, rec = Visit.check(src, args.visit)
    if not v then return nil, rec end
    if v.kind ~= 'locker' then return nil, 'CLOSED' end
    if args.id == 'own' then
        Visit.close(src, true)
        handed[src] = nil
        return { look = rec.look }
    end
    local grade, why = Gate.grade(src, v.group, Config.uniform.duty)
    if not grade then return nil, why or 'NOT_ALLOWED' end
    for _, u in ipairs(Uniforms.list(v.group, grade, Pieces.body(rec.look.model)) or {}) do
        if u.id == args.id then
            if Visit.open[src] ~= v then return nil, 'CLOSED' end
            Visit.close(src, true)
            handed[src] = { clothes = u.clothes, props = u.props }
            TriggerEvent(EVENT .. 'uniform', src, v.group, u.id)
            return { look = Look.dressed(rec.look, u) }
        end
    end
    return nil, 'NOT_FOUND'
end

local function leave(src)
    required[src], handed[src] = nil, nil
    Gate.limit(src, nil)
    if not Visit.open[src] then return false end
    Visit.close(src)
    return true
end

Visit.ALL = ALL
AddEventHandler('playerDropped', function() leave(source) end)
-- Nothing of a character counts for the next one of the player.
FSX.on('player.closed', function(e)
    local src = type(e) == 'table' and math.tointeger(tonumber(e.source))
    if not src then return end
    if Visit.required(src) then Visit.require(src, nil) end
    if leave(src) then FSXBase.send(src, 'shut', {}) end
end)
