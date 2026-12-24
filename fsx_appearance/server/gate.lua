-- SPDX-License-Identifier: Apache-2.0
-- Who may use an entry of config.lua: by group and grade, permission or
-- public number. The server decides; a client only hears the result.

Gate = {}

local function inGroup(src, groups, duty)
    local actor = FSX.actor(src)
    if not actor then return false end
    local job = FSX.player(actor, 'job')
    if type(job) == 'table' and groups[job.groupId] and (tonumber(job.grade) or 0) >= groups[job.groupId]
        and (not duty or job.duty == true) then
        return true
    end
    if duty then return false end
    local all = FSX.player(actor, 'groups')
    for _, g in ipairs(type(all) == 'table' and all or {}) do
        if groups[g.groupId] and (tonumber(g.grade) or 0) >= groups[g.groupId] then return true end
    end
    return false
end

local function numbered(src, list)
    local actor = FSX.actor(src)
    local profile = actor and FSX.player(actor, 'profile')
    local mine = {}
    for _, value in pairs(type(profile) == 'table' and type(profile.numbers) == 'table' and profile.numbers or {}) do
        mine[tostring(value)] = true
    end
    for _, wanted in ipairs(list) do
        if mine[tostring(wanted)] then return true end
    end
    return false
end

--- Whether player `src` fits one of the conditions of `entry`. An entry
--- without any fits nobody when `strict`, else everybody.
function Gate.fits(src, entry, strict)
    if not (entry.groups or entry.ace or entry.citizens) then return not strict end
    if entry.groups and inGroup(src, entry.groups, entry.duty) then return true end
    if entry.ace and IsPlayerAceAllowed(tostring(src), entry.ace) then return true end
    return entry.citizens ~= nil and numbered(src, entry.citizens)
end

--- The grade of player `src` in `group`, or nil; with `duty` only while on
--- duty in it.
function Gate.grade(src, group, duty)
    local actor = FSX.actor(src)
    if not actor then return nil end
    local job = FSX.player(actor, 'job')
    if type(job) == 'table' and job.groupId == group then
        if duty and job.duty ~= true then return nil, 'OFF_DUTY' end
        return tonumber(job.grade) or 0
    end
    if duty then return nil end
    local all = FSX.player(actor, 'groups')
    for _, g in ipairs(type(all) == 'table' and all or {}) do
        if g.groupId == group then return tonumber(g.grade) or 0 end
    end
end

--- Whether player `src` may use the command for staff.
function Gate.staff(src)
    return Config.commands.staff ~= '' and IsPlayerAceAllowed(tostring(src), 'command.' .. Config.commands.staff)
end

local KEEP = { 'piece', 'body', 'drawables', 'textures', 'shop', 'only' }

--- The rules of Config.rules that bind player `src`, without who they are
--- for.
function Gate.rules(src)
    local out = {}
    for _, rule in ipairs(Config.rules) do
        if not Gate.fits(src, rule, true) then
            local one = {}
            for _, k in ipairs(KEEP) do one[k] = rule[k] end
            out[#out + 1] = one
        end
    end
    return out
end

local listed -- the names of data/peds.json as a set

local function inList(model)
    if not listed then
        listed = {}
        local ok, all = pcall(json.decode, LoadResourceFile(GetCurrentResourceName(), 'data/peds.json') or '[]')
        for _, name in ipairs(ok and type(all) == 'table' and all or {}) do listed[name] = true end
    end
    return listed[model] == true
end

--- The other bodies player `src` may have: 'all', or a list of names.
function Gate.peds(src)
    local out, seen = {}, {}
    for _, entry in ipairs(Config.peds) do
        if Gate.fits(src, entry) then
            if entry.models == 'all' then return 'all' end
            for _, name in ipairs(entry.models) do
                if not seen[name] then seen[name], out[#out + 1] = true, name end
            end
        end
    end
    return out
end

--- Whether `model` is a body player `src` may have.
function Gate.ped(src, model)
    if Pieces.body(model) then return true end
    local all = Gate.peds(src)
    if all == 'all' then return inList(model) end
    for _, name in ipairs(all) do
        if name == model then return true end
    end
    return false
end

local limits = {} -- [src] = 'all', or { list, set } of a character script

--- Which bodies a new character of player `src` may have: 'all', a list of
--- names, or nil for male, female and what config.lua gives the player.
function Gate.limit(src, models)
    if type(models) ~= 'table' then
        limits[src] = models == 'all' and 'all' or nil
        return
    end
    local one = { list = {}, set = {} }
    for _, name in ipairs(models) do
        if type(name) == 'string' and not one.set[name] then one.set[name], one.list[#one.list + 1] = true, name end
    end
    limits[src] = #one.list > 0 and one or nil
end

--- What a new character of player `src` can choose from: the two bodies as a
--- list, and the others as Gate.peds has them.
function Gate.starts(src)
    local limit, two, others = limits[src], {}, {}
    if type(limit) ~= 'table' then return { Pieces.female, Pieces.male }, limit or Gate.peds(src) end
    for _, name in ipairs(limit.list) do
        local list = Pieces.body(name) and two or others
        list[#list + 1] = name
    end
    return two, others
end

--- Whether a new character of player `src` may have `model`.
function Gate.start(src, model)
    local limit = limits[src]
    if type(limit) == 'table' then return limit.set[model] == true end
    return Gate.ped(src, model) or limit == 'all' and inList(model)
end
