-- SPDX-License-Identifier: Apache-2.0
-- What a client may ask for. The player is the one the request came from,
-- and a place is named by its number in config.lua, never by coordinates.

--- The kind of a shop and its prices: nil when it is free.
local function shopOf(store)
    local kind = Config.shops[store.shop]
    local prices = store.prices
    if prices == nil and kind then prices = kind.prices end
    return kind, prices or nil
end

--- An entry of `list` the player stands at and may use, and how far it
--- reaches, or nil and a code.
local function place(src, list, n)
    local entry = math.type(n) == 'integer' and list[n]
    if not entry then return nil, 'NOT_FOUND' end
    local kind = entry.shop and Config.shops[entry.shop]
    local radius = entry.radius or kind and kind.radius or Config.store.radius
    if not FSXBase.near(src, entry, radius + 2.0) then return nil, 'TOO_FAR' end
    return entry, radius
end

local OPEN = {}

function OPEN.store(src, n)
    local store, radius = place(src, Config.stores, n)
    if not store then return nil, radius end
    local kind, prices = shopOf(store)
    if not kind then return nil, 'NOT_FOUND' end
    if not Gate.fits(src, store) or not Gate.fits(src, kind) then return nil, 'NOT_ALLOWED' end
    return Visit.begin(src, {
        kind = 'shop', shop = store.shop, tabs = store.tabs or kind.tabs, prices = Config.prices.enabled and prices or nil,
        label = FSX.locale(store.label or kind.label), at = store, radius = radius,
    })
end

function OPEN.wardrobe(src, n)
    local room, code = place(src, Config.wardrobes, n)
    if not room then return nil, code end
    if not Gate.fits(src, room) then return nil, 'NOT_ALLOWED' end
    return Visit.begin(src, { kind = 'wardrobe', tabs = { 'outfits' }, label = room.label and FSX.locale(room.label), at = room, radius = room.radius })
end

function OPEN.locker(src, n)
    local room, code = place(src, Config.lockers, n)
    if not room then return nil, code end
    return Visit.locker(src, room.group, room.boss, room)
end

--- Open the work outfits of `group` for player `src`; from grade `boss` on
--- with the tools to change them. `at` is the room, or nil anywhere.
function Visit.locker(src, group, boss, at)
    local grade, why = Gate.grade(src, group, Config.uniform.duty)
    if not grade then return nil, why or 'NOT_ALLOWED' end
    local leads = boss ~= nil and grade >= boss
    return Visit.begin(src, {
        kind = 'locker', tabs = leads and { 'uniforms', 'clothes' } or { 'uniforms' }, group = group, grade = grade, boss = leads, from = boss,
        at = at, radius = at and at.radius, label = at and at.label and FSX.locale(at.label),
    })
end

local function limited(src)
    return not FSX.rateLimit('ask:' .. src, Config.rate.burst, Config.rate.perSecond)
end

--- Offer `name`: `fn(src, args)` returns the answer, or nil and a code.
local function offer(name, fn)
    FSXBase.offer(name, function(src, args)
        if limited(src) then return nil, { code = 'RATE_LIMITED' } end
        local answer, code = fn(src, args)
        if answer == nil then return nil, { code = code or 'UNAVAILABLE' } end
        return answer
    end, true)
end

offer('open', function(src, args)
    for kind, fn in pairs(OPEN) do
        if args[kind] ~= nil then return fn(src, args[kind]) end
    end
    return nil, 'INVALID_ARGUMENT'
end)

-- A new character makes its look: only one that has none.
offer('create', function(src)
    return Visit.begin(src, Visit.creation())
end)

offer('save', Visit.save)
offer('uniform', Visit.uniform)

offer('outfit', function(src, args)
    local v, rec = Visit.check(src, args.visit)
    if not v then return nil, rec end
    if not v.set.outfits then return nil, 'CLOSED' end
    local ok, why = Ops.alone(rec, function() return Outfits.act(rec, args) end)
    if not ok then return nil, why end
    return { outfits = Outfits.list(rec) }
end)

--- Work and starter outfits: a leader in the locker room, or staff.
offer('manage', function(src, args)
    local v, rec = Visit.check(src, args.visit)
    if not v then return nil, rec end
    local staff = v.kind == 'staff'
    if not v.boss or not (staff or v.kind == 'locker') then return nil, 'NOT_ALLOWED' end
    if staff then
        if not Gate.staff(src) then return nil, 'NOT_ALLOWED' end
    else
        local grade, no = Gate.grade(src, v.group, Config.uniform.duty)
        if not grade or grade < v.from then return nil, no or 'NOT_ALLOWED' end
    end
    local ok, why
    if args.act == 'delete' then
        ok, why = Uniforms.delete(args.id, v.group)
    elseif args.act == 'save' then
        local look = Look.clean(args.look)
        if not look then return nil, 'BAD_LOOK' end
        if staff then
            ok, why = Uniforms.addStarter(look, args.name)
        else
            if Rules.broken(Gate.rules(src), nil, look) then return nil, 'NOT_ALLOWED' end
            ok, why = Uniforms.add(v.group, args.grade, look, args.name)
        end
    else
        return nil, 'INVALID_ARGUMENT'
    end
    if not ok then return nil, why end
    if staff then return { starters = { male = Uniforms.starters('male'), female = Uniforms.starters('female') } } end
    return { uniforms = Uniforms.list(v.group, v.grade, Pieces.body(rec.look.model)) or {} }
end)

RegisterNetEvent(FSXBase.RES .. ':close', function(id)
    local src = math.tointeger(tonumber(source))
    local v = src and Visit.open[src]
    if not v or v.id ~= id then return end
    Visit.close(src)
    if v.kind == 'creation' then TriggerEvent(FSXBase.RES .. ':creationLeft', src) end
end)
