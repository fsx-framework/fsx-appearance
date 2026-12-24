-- SPDX-License-Identifier: Apache-2.0
-- Work outfits of groups and starter outfits: those of config.lua, and
-- those saved in the game, which the core keeps for the whole server.

Uniforms = {}

local WORK, START = 'uniform.', 'starter.'
local MOST = 200 -- saved in the game, all together
local saved -- { [key] = { value, version } }, nil before the first read
local reading = false

local function readKeys(prefix, into)
    local keys, cursor = {}, nil
    repeat
        local page, err = FSX.data.listShared({ prefix = prefix, cursor = cursor })
        if type(page) ~= 'table' or type(page.items) ~= 'table' then
            return err ~= nil and (err.code == 'FORBIDDEN' or err.code == 'UNSUPPORTED')
        end
        for _, item in ipairs(page.items) do keys[#keys + 1] = item.key end
        cursor = page.nextCursor
    until not cursor
    for i = 1, #keys, 16 do
        local some, at = { table.unpack(keys, i, math.min(i + 15, #keys)) }, nil
        repeat
            local page = FSX.data.getShared({ keys = some, cursor = at })
            if type(page) ~= 'table' or type(page.items) ~= 'table' then return false end
            for _, item in ipairs(page.items) do
                if type(item.value) == 'table' then into[item.key] = { value = item.value, version = item.version } end
            end
            at = page.nextCursor
        until not at
    end
    return true
end

--- What was saved in the game, or nil when the core cannot say now. In a
--- coroutine.
local function all()
    while reading do Ops.pause(50) end
    if saved then return saved end
    reading = true
    local found = {}
    local done, ok = pcall(function() return readKeys(WORK, found) and readKeys(START, found) end)
    reading = false
    if done and ok then saved = found end
    return saved
end

local function entry(id, o, wear)
    return { id = id, label = o.label, grade = o.grade, clothes = wear.clothes, props = wear.props }
end

--- The work outfits of `group` for `body` up to `grade`, or nil when the
--- core cannot say now. In a coroutine.
function Uniforms.list(group, grade, body)
    local out = {}
    for i, o in ipairs(Config.uniforms[group] or {}) do
        if (o.grade or 0) <= grade and (not o.body or o.body == body) then out[#out + 1] = entry('c' .. i, o, Outfits.wear(o.wear)) end
    end
    local mine = all()
    if not mine then return nil end
    local prefix = WORK .. group .. '.'
    for key, item in pairs(mine) do
        local o = item.value
        if key:sub(1, #prefix) == prefix and (tonumber(o.grade) or 0) <= grade and o.body == body then
            local one = entry(key, o, Look.wear(o, o.body == 'female' and Pieces.female or Pieces.male))
            one.saved = true
            out[#out + 1] = one
        end
    end
    table.sort(out, function(a, b)
        if (a.grade or 0) ~= (b.grade or 0) then return (a.grade or 0) < (b.grade or 0) end
        return tostring(a.label):lower() < tostring(b.label):lower()
    end)
    return out
end

--- The outfits a new character with `body` can start in. In a coroutine.
function Uniforms.starters(body)
    local out = {}
    for i, o in ipairs(Config.starters[body] or {}) do out[i] = entry('c' .. i, { label = FSX.locale(o.label) }, Outfits.wear(o.wear)) end
    for key, item in pairs(all() or {}) do
        local o = item.value
        if key:sub(1, #START) == START and o.body == body then
            local one = entry(key, o, Look.wear(o, body == 'female' and Pieces.female or Pieces.male))
            one.saved = true
            out[#out + 1] = one
        end
    end
    return out
end

local function write(key, value)
    local mine = all()
    if not mine then return nil, 'UNAVAILABLE' end
    local id, problem = FSX.operation.new(nil)
    if not id then return nil, problem and problem.code or 'UNAVAILABLE' end
    local receipt, err = FSX.data.setShared({ key = key, value = value, expectedVersion = mine[key] and mine[key].version or '0' }, id)
    for _, ms in ipairs(receipt and {} or Config.settleMs) do
        Ops.pause(ms)
        receipt = FSX.operation.resolve(nil, id)
        if receipt then break end
    end
    if not receipt then return nil, err and err.code or 'UNAVAILABLE' end
    local ok, why = Ops.done(receipt)
    -- Read everything again next time: versions and all.
    saved = nil
    return ok or nil, why
end

local function count()
    local n = 0
    for _ in pairs(all() or {}) do n = n + 1 end
    return n
end

--- Save the clothes of `look` under `prefix`. True, or nil and a code.
local function add(prefix, look, label, grade)
    local name, body = Outfits.name(label), Pieces.body(look.model)
    if not name then return nil, 'BAD_NAME' end
    if not body then return nil, 'OTHER_BODY' end
    if count() >= MOST then return nil, 'OUTFITS_FULL' end
    local value = Look.outfit(look)
    value.label, value.body, value.grade = name, body, grade
    return write(('%s%x%04x'):format(prefix, os.time(), math.random(0, 0xffff)), value)
end

--- Save a work outfit of `group` from `grade` on. In a coroutine.
function Uniforms.add(group, grade, look, label)
    grade = math.type(grade) == 'integer' and grade >= 0 and grade <= 1000 and grade or 0
    if not group:match('^[a-z0-9_%-]+$') or #group > 32 then return nil, 'INVALID_ARGUMENT' end
    return add(WORK .. group .. '.', look, label, grade)
end

--- Save a starter outfit. In a coroutine.
function Uniforms.addStarter(look, label)
    return add(START, look, label)
end

--- Delete an outfit saved in the game: of `group`, or a starter outfit
--- without one. In a coroutine.
function Uniforms.delete(id, group)
    local prefix = group and WORK .. group .. '.' or START
    local mine = all()
    if type(id) ~= 'string' or id:sub(1, #prefix) ~= prefix or not mine or not mine[id] then return nil, 'NOT_FOUND' end
    return write(id, nil)
end
