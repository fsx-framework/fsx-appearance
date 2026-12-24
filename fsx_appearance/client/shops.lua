-- SPDX-License-Identifier: Apache-2.0
-- The shops, wardrobes and locker rooms in the world: blips, the prompt
-- anywhere in the room, and the peds an owner puts there. The server checks
-- again who may use one, and where.

local CLOSE = 3.0 -- metres

local peds = {} -- [n of the store] = ped
local blips = {}
local asking = false

--- Ask the server to open something and show it.
local function open(what)
    if asking or Editor.isOpen() then return end
    asking = true
    local data, err = FSXBase.call('open', what)
    asking = false
    if data then return Editor.open(data) end
    local code = err and err.code or 'UNAVAILABLE'
    local text = FSXKit.text('notice.' .. code)
    FSXBase.toast(text ~= 'notice.' .. code and text or FSXKit.text('notice.failed', { code = code }), 'error')
end

--- Somebody at `at`, who looks towards its heading, while a player is near.
local function keeper(n, at, model)
    local near = false
    local function leave()
        near = false
        if peds[n] and DoesEntityExist(peds[n]) then DeleteEntity(peds[n]) end
        peds[n] = nil
    end
    FSX.client.addPoint({
        coords = at, distance = 45.0, onExit = leave,
        onEnter = function()
            near = true
            local hash = Load.model(model)
            if not hash or not near or peds[n] then return end
            local ped = CreatePed(4, hash, at.x + 0.0, at.y + 0.0, at.z - 1.0, (at.heading or 0) + 0.0, false, false)
            SetModelAsNoLongerNeeded(hash)
            peds[n] = ped
            FreezeEntityPosition(ped, true)
            SetEntityInvincible(ped, true)
            SetBlockingOfNonTemporaryEvents(ped, true)
        end,
    })
end

local function mark()
    for _, blip in ipairs(blips) do FSX.client.removeBlip(blip) end
    blips = {}
    if not Config.store.blips then return end
    for _, store in ipairs(Config.stores) do
        local kind = Config.shops[store.shop]
        local b = store.blip
        if b == nil then b = kind and kind.blip end
        if b then
            blips[#blips + 1] = FSX.client.addBlip({
                coords = store, sprite = b.sprite, colour = b.colour, scale = b.scale, name = FSX.locale(store.label or kind.label),
            })
        end
    end
end

--- Whether the player is in `group`, as far as the client knows.
local function member(group)
    local job, groups = FSX.client.get('job'), FSX.client.get('groups')
    if job == nil and groups == nil then return true end
    if type(job) == 'table' and job.groupId == group then return true end
    for _, g in ipairs(type(groups) == 'table' and groups or {}) do
        if g.groupId == group then return true end
    end
    return false
end

local function label(key, fallback)
    return FSX.locale(key or fallback)
end

--- Whether the player can use `place` now: not while the editor is open,
--- and from more than CLOSE metres only in the building the place is in, so
--- a shop does not open from the street.
local function here(place)
    if Editor.busy() then return false end
    local at, me = vector3(place.x + 0.0, place.y + 0.0, place.z + 0.0), PlayerPedId()
    if #(GetEntityCoords(me) - at) <= CLOSE then return true end
    local room = GetInteriorAtCoords(at.x, at.y, at.z)
    return room == 0 or GetInteriorFromEntity(me) == room
end

--- Offer `place` within `radius`: `o` = { label, use, marker?, visible? }.
local function offer(place, radius, o)
    local point = {
        coords = place, radius = radius, label = o.label, use = o.use,
        visible = function() return here(place) and (not o.visible or o.visible()) end,
    }
    if not o.marker then point.marker = false end
    FSXPoints.add(point)
end

--- What `store` says itself, else its kind.
local function said(store, kind, key)
    if store[key] ~= nil then return store[key] end
    return kind[key]
end

FSXPoints.key(Config.store.key, FSXKit.text('client.key'))

for n, store in ipairs(Config.stores) do
    local kind = Config.shops[store.shop]
    if kind then
        local ped = said(store, kind, 'ped')
        if type(ped) == 'table' then
            keeper(n, ped.x and ped or store, ped.model)
        elseif ped then
            keeper(n, store, ped)
        end
        offer(store, said(store, kind, 'radius') or Config.store.radius, {
            label = label(store.use, kind.use), marker = said(store, kind, 'marker'), use = function() open({ store = n }) end,
        })
    end
end
for n, room in ipairs(Config.wardrobes) do
    offer(room, room.radius or Config.store.radius, {
        label = label(room.use, 'use.wardrobe'), marker = room.marker ~= false, use = function() open({ wardrobe = n }) end,
    })
end
for n, room in ipairs(Config.lockers) do
    offer(room, room.radius or Config.store.radius, {
        label = label(room.label, 'use.locker'), marker = room.marker ~= false, use = function() open({ locker = n }) end,
        visible = function() return member(room.group) end,
    })
end

mark()
FSXOptions.onChange(function(changed)
    if changed['store.blips'] then mark() end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    for _, ped in pairs(peds) do
        if DoesEntityExist(ped) then DeleteEntity(ped) end
    end
end)
