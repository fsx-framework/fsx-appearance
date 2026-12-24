-- SPDX-License-Identifier: Apache-2.0
-- Makes the pictures of the clothes: one piece after the other on the
-- player's own ped before a wall that is green, then pink. The page takes each picture and the
-- server writes it. The owner starts it with a command.

local EVENT = FSXBase.RES .. ':'
local HEAD, LEFT_HAND, RIGHT_HAND, SHOULDER = 31086, 18905, 57005, 45509 -- bones
-- { piece, height of the camera, its distance } with `turn` the degrees the
-- ped turns, or `bone` and `from`: a bone the camera looks at and where it
-- stands from there. `ears`: how the ped turns for each of them.
-- What shows nothing is looked at again from `near`: { height, distance }.
local PIECES = {
    { 'top', 0.22, 1.5 }, { 'undershirt', 0.22, 1.5 }, { 'arms', 0.15, 1.7 }, { 'legs', -0.45, 1.75 }, { 'shoes', -0.88, 0.8 },
    { 'neck', 0.22, 1.5, near = { 0.38, 0.75 } }, { 'vest', 0.28, 1.2 }, { 'bag', 0.2, 1.4, turn = 180 }, { 'mask', 0.66, 0.65 }, { 'hair', 0.68, 0.7 },
    { 'hat', 0.72, 0.65 }, { 'glasses', 0.68, 0.45 }, { 'decals', 0.22, 1.5 },
    { 'ears', bone = HEAD, from = { 0.0, 0.5, 0.0 }, ears = { 270, 90 } },
    { 'watch', bone = LEFT_HAND, from = { -0.2, 0.25, 0.2 } }, { 'bracelet', bone = RIGHT_HAND, from = { 0.2, 0.25, 0.2 } },
}
-- Shown without the face, which the game draws on every body.
local FACELESS = { top = true, undershirt = true, neck = true, vest = true, bag = true, decals = true }
local FACE = { mask = true, hat = true, glasses = true }
local HAIR_COLOUR = 3 -- dark brown
local PARENT = { male = 0, female = 21 }
-- Decals only show on something: a plain grey shirt.
local SHIRT = { male = 16, female = 49 }
local HIDDEN = -1 -- a drawable the game does not have: the part is not drawn
local SKY = 900.0 -- metres up, away from everything
local running = false
local pink = false -- the wall
local cam
local back, heading -- where the player stood
local worn -- and in what

--- Draw the wall and hold the light, every frame.
local function scene(at)
    CreateThread(function()
        while running do
            HideHudAndRadarThisFrame()
            DisableAllControlActions(0)
            NetworkOverrideClockTime(12, 0, 0)
            -- Behind the ped, seen from both sides.
            DrawBox(at.x - 25.0, at.y - 3.1, at.z - 25.0, at.x + 25.0, at.y - 3.0, at.z + 25.0, pink and 255 or 0, pink and 0 or 255, pink and 255 or 0, 255)
            DrawLightWithRange(at.x + 0.0, at.y + 2.0, at.z + 1.0, 255, 255, 255, 6.0, 1.2)
            Wait(0)
        end
    end)
end

local function bare(ped)
    for id = 0, 11 do SetPedComponentVariation(ped, id, HIDDEN, 0, 0) end
    ClearAllPedProps(ped)
    ClearPedDecorations(ped)
end

--- Keep the ped from looking around and shifting its weight, or let it.
local function calm(ped, on)
    SetPedCanHeadIk(ped, not on)
    SetPedCanTorsoIk(ped, not on)
    SetPedCanPlayAmbientAnims(ped, not on)
    SetPedCanPlayAmbientBaseAnims(ped, not on)
end

--- A plain face: one parent, no features, no beard or make-up. Hair has no
--- colour on a head without parents.
local function plain(ped, parent)
    SetPedHeadBlendData(ped, parent, parent, 0, parent, parent, 0, 0.0, 0.0, 0.0, false)
    Load.wait(function() return HasPedHeadBlendFinished(ped) end, 2000)
    for i = 0, 19 do SetPedFaceFeature(ped, i, 0.0) end
    for i = 0, 12 do SetPedHeadOverlay(ped, i, 255, 0.0) end
    SetPedHairColor(ped, HAIR_COLOUR, HAIR_COLOUR)
end

local waiting = {}
local count = 0

-- The page takes each picture before both walls.
RegisterNUICallback('wall', function(data, cb)
    pink = type(data) == 'table' and data.pink == true
    cb({ ok = true })
end)

RegisterNUICallback('grabbed', function(data, cb)
    cb({ ok = true })
    local done = type(data) == 'table' and waiting[data.id]
    if done then
        waiting[data.id] = nil
        done(type(data.picture) == 'string' and data.picture, data.few == true)
    end
end)

--- Where a bone is on the screen, as shares of it.
local function onScreen(ped, bone, down)
    local at = GetPedBoneCoords(ped, bone, 0.0, 0.0, 0.0)
    local _, x, y = GetScreenCoordFromWorldCoord(at.x + 0.0, at.y + 0.0, at.z - down)
    return x, y
end

--- What of the screen belongs to the picture: { left, top, right, bottom }.
local function keep(ped, name)
    if name == 'arms' then
        -- One arm, large enough to see the glove.
        local x = onScreen(ped, SHOULDER, 0.0)
        return x > 0.5 and { x, 0, 1, 1 } or { 0, 0, x, 1 }
    end
    local _, y = onScreen(ped, HEAD, 0.02)
    return { 0, FACELESS[name] and y or 0, 1, 1 }
end

--- Take a picture: '' when the piece shows nothing, false when the page did
--- not answer. With `bare` it is the one without the piece: later
--- pictures that look the same show nothing.
local function grab(area, bare, face, ear)
    count = count + 1
    local id, p = count, promise.new()
    waiting[id] = function(picture, few) p:resolve({ picture, few }) end
    Page.send('grab', { id = id, size = 128, keep = area, bare = bare, face = face, ear = ear })
    SetTimeout(3000, function()
        if waiting[id] then
            waiting[id] = nil
            p:resolve({ false })
        end
    end)
    return table.unpack(Citizen.Await(p), 1, 2)
end

--- Put one piece on, or none with a nil `drawable`.
local function wear(ped, what, drawable)
    local colour = what.first[tostring(drawable)] or 0
    local group, id = what.group, what.id
    bare(ped)
    if what.name == 'decals' then SetPedComponentVariation(ped, Pieces.clothes.top, SHIRT[what.body], 0, 0) end
    if not drawable then return end
    if group == 'props' then
        ClearAllPedProps(ped)
        SetPedPropIndex(ped, id, drawable, colour, true)
    else
        SetPedComponentVariation(ped, id, drawable, colour, 0)
    end
end

--- Send a picture to the server; '' says that the piece shows nothing.
local function send(what, drawable, picture)
    TriggerLatentServerEvent(EVENT .. 'picture', 500000, { body = what.body, group = what.group, id = what.id, drawable = drawable, picture = picture })
end

--- Point the camera at what a view shows.
local function aim(ped, at, entry)
    local to, from = { at.x, at.y, at.z + (entry[2] or 0) }, entry.from or { 0.0, entry[3], 0.0 }
    if entry.bone then
        local b = GetPedBoneCoords(ped, entry.bone, 0.0, 0.0, 0.0)
        to = { b.x, b.y, b.z }
    end
    SetCamCoord(cam, to[1] + from[1] + 0.0, to[2] + from[2] + 0.0, to[3] + from[3] + 0.0)
    PointCamAtCoord(cam, to[1] + 0.0, to[2] + 0.0, to[3] + 0.0)
end

--- Grab both ears, each without the piece and at once with it; the second
--- gives the picture.
local function grabEars(ped, at, entry, area, what, drawable)
    local picture
    for ear, turn in ipairs(entry.ears) do
        wear(ped, what)
        SetEntityHeading(ped, turn + 0.0)
        Wait(80)
        aim(ped, at, entry)
        Wait(80)
        grab(area, true, false, ear)
        wear(ped, what, drawable)
        Load.wait(function() return HaveAllStreamingRequestsCompleted(ped) end, 2000)
        Wait(80)
        picture = grab(area, false, false, ear)
        if not picture then return picture end
    end
    return picture
end

--- Take the pictures of `list` and send them. Returns the drawables that
--- show nothing.
local function pass(ped, at, entry, what, list)
    SetEntityHeading(ped, (entry.turn or 0) + 0.0)
    wear(ped, what)
    Wait(200)
    aim(ped, at, entry)
    Load.wait(function() return HaveAllStreamingRequestsCompleted(ped) end, 2000)
    Wait(200)
    local area, empty, face = keep(ped, what.name), {}, FACE[what.name] == true
    grab(area, true, face)
    for _, drawable in ipairs(list) do
        if not running then return empty end
        local function shot(wait)
            if entry.ears then return grabEars(ped, at, entry, area, what, drawable) end
            wear(ped, what, drawable)
            Load.wait(function() return HaveAllStreamingRequestsCompleted(ped) end, 2000)
            Wait(wait)
            return grab(area, false, face)
        end
        local picture, few = shot(60)
        if (picture == '' or few) and running then
            -- Little or nothing to see: once more, in case it was still
            -- loading, and compared with the face as it is now.
            if face then
                wear(ped, what)
                Wait(100)
                grab(area, true, face)
            end
            picture = shot(face and 60 or 300)
        end
        if picture == '' then
            empty[#empty + 1] = drawable
        elseif picture and running then
            send(what, drawable, picture)
        end
    end
    return empty
end

--- All pictures of one piece, or with `have`, the list of what is there, those
--- that are missing.
local function shoot(ped, body, at, entry, have)
    local name = entry[1]
    local group, id = 'hair', 2
    if name ~= 'hair' then
        group, id = Pieces.find(name)
        id = tonumber(id)
    end
    local all = Catalog.piece(ped, {}, nil, name)
    if not all then return end
    local what, away, list = { body = body, group = group, id = id, name = name, first = all.first }, {}, {}
    for _, n in ipairs(all.hidden) do away[n] = true end
    local key = ('%s_%d'):format(group, id)
    for _, k in ipairs({ key, key .. '_none' }) do
        for _, n in ipairs(have and have[k] or {}) do away[n] = true end
    end
    for n = 0, all.count - 1 do
        if not away[n] then list[#list + 1] = n end
    end
    list = #list > 0 and pass(ped, at, entry, what, list) or list
    if entry.near and running and #list > 0 then list = pass(ped, at, { name, entry.near[1], entry.near[2] }, what, list) end
    if not running then return end
    for _, n in ipairs(list) do send(what, n, '') end
    FSXBase.toast(FSXKit.text('client.pictures.piece', { body = body, piece = FSXKit.text('piece.' .. name), n = all.count }), 'info')
end

--- Give the camera, the clock and the ped back, where it stood.
local function restore()
    running = false
    RenderScriptCams(false, false, 0, true, true)
    DestroyCam(cam, false)
    NetworkClearClockTimeOverride()
    local ped = PlayerPedId()
    ClearPedTasksImmediately(ped)
    calm(ped, false)
    SetEntityCoordsNoOffset(ped, back.x + 0.0, back.y + 0.0, back.z + 0.0, false, false, false)
    SetEntityHeading(ped, heading + 0.0)
    FreezeEntityPosition(ped, false)
    SetEntityInvincible(ped, false)
end

--- The pictures of one body.
local function model(body, only, at, have)
    local ped = Dress.become(Pieces[body])
    if not ped then return end
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    SetEntityCoordsNoOffset(ped, at.x + 0.0, at.y + 0.0, at.z + 0.0, false, false, false)
    if Load.anim('mp_sleep') then TaskPlayAnim(ped, 'mp_sleep', 'bind_pose_180', 8.0, 8.0, -1, 1, 0.0, false, false, false) end
    calm(ped, true)
    plain(ped, PARENT[body])
    for _, entry in ipairs(PIECES) do
        if running and (not only or only == entry[1]) then shoot(ped, body, at, entry, have) end
    end
end

local function run(d)
    local ped = PlayerPedId()
    worn = Dress.read(ped)
    back, heading = GetEntityCoords(ped), GetEntityHeading(ped)
    local at = { x = back.x, y = back.y, z = SKY }
    running = true
    cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', false)
    SetCamFov(cam, 40.0)
    SetCamActive(cam, true)
    RenderScriptCams(true, false, 0, true, true)
    scene(at)
    local ok, problem = pcall(function()
        for _, body in ipairs(d.bodies) do
            if running then model(body, d.piece, at, d.have and (d.have[body] or {})) end
        end
    end)
    if not ok then print('[fsx_appearance] ' .. tostring(problem)) end
    restore()
    -- The server sends the saved look; this is for one without any.
    if worn then Dress.player(worn) end
    TriggerServerEvent(EVENT .. 'picturesDone')
end

RegisterNetEvent(EVENT .. 'pictures', function(d)
    if type(d) ~= 'table' then return end
    if running then
        running = false
        return
    end
    if d.stop or Editor.busy() or IsPedInAnyVehicle(PlayerPedId(), false) then
        if not d.stop then FSXBase.toast(FSXKit.text('notice.NOT_NOW'), 'error') end
        return TriggerServerEvent(EVENT .. 'picturesDone')
    end
    CreateThread(function() run(d) end)
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() or not running then return end
    restore()
    if worn then Dress.player(worn) end
end)
