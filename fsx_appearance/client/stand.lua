-- SPDX-License-Identifier: Apache-2.0
-- The player's ped while the editor is open: it stands still, turns, takes
-- a pose, and takes clothes off for a look below them.

Stand = { on = false }

local POSES = { -- dictionary, clip, and the dictionary for a woman where it is another
    idle = { 'move_m@generic', 'idle', 'move_f@generic' },
    arms = { 'mp_sleep', 'bind_pose_180' },
    up = { 'missminuteman_1ig_2', 'handsup_base' },
}
-- What a body has on where it wears nothing: component = drawable.
local OFF = {
    male = { top = { ['11'] = 252, ['3'] = 15, ['8'] = 15, ['10'] = 0, ['5'] = 0, ['9'] = 0, ['7'] = 0 }, legs = { ['4'] = 61, ['6'] = 34 } },
    female = { top = { ['11'] = 15, ['8'] = 14, ['3'] = 15, ['10'] = 0, ['5'] = 0, ['9'] = 0, ['7'] = 0 }, legs = { ['4'] = 15, ['6'] = 35 } },
}
local base, turned = 0.0, 0.0
local pose = nil
local off = {}
local hidden, looked = {}, 0

local function ped() return PlayerPedId() end

local function play()
    local p = POSES[pose or 'idle']
    local dict = p[3] and not IsPedMale(ped()) and p[3] or p[1]
    if not Load.anim(dict) or not Stand.on then return end
    TaskPlayAnim(ped(), dict, p[2], 4.0, 4.0, -1, 1, 0.0, false, false, false)
    RemoveAnimDict(dict)
end

--- Take hold of the player's ped, looking towards `heading`.
function Stand.hold(heading)
    local me = ped()
    Stand.on, base, turned, pose, off = true, heading, 0.0, nil, {}
    ClearPedTasksImmediately(me)
    SetEntityHeading(me, heading + 0.0)
    FreezeEntityPosition(me, true)
    SetEntityInvincible(me, true)
    SetCurrentPedWeapon(me, GetHashKey('WEAPON_UNARMED'), true)
    CreateThread(play)
end

--- The ped is another one now, after a change of the body.
function Stand.renew()
    if not Stand.on then return end
    local me = ped()
    SetEntityHeading(me, base + turned + 0.0)
    FreezeEntityPosition(me, true)
    SetEntityInvincible(me, true)
    CreateThread(play)
end

function Stand.turn(degrees)
    if not Stand.on then return end
    turned = (turned + degrees) % 360
    SetEntityHeading(ped(), base + turned + 0.0)
end

--- Look to the camera again, or show the back.
function Stand.face(back)
    turned = 0.0
    Stand.turn(back and 180 or 0)
end

function Stand.pose(name)
    if not POSES[name] then return end
    pose = name
    CreateThread(play)
end

--- Take off or put on again: head, top or legs.
function Stand.off(part, on)
    off[part] = on or nil
end

--- `look` without what is taken off, for showing only.
function Stand.shown(look)
    local body = Pieces.body(look.model)
    if not body or not next(off) then return look end
    local out = Look.copy(look)
    for part in pairs(off) do
        for id, drawable in pairs(OFF[body][part] or {}) do out.clothes[id] = { drawable, 0 } end
    end
    if off.head then
        out.clothes['1'] = { 0, 0 }
        for _, id in ipairs({ '0', '1', '2' }) do out.props[id] = { -1, 0 } end
    end
    return out
end

--- Every frame: other people do not stand in the picture.
function Stand.frame()
    if not Stand.on then return end
    local t, me = GetGameTimer(), ped()
    if t >= looked then
        looked, hidden = t + 500, {}
        local at = GetEntityCoords(me)
        for _, other in ipairs(GetGamePool('CPed')) do
            if other ~= me and #(GetEntityCoords(other) - at) < 6.0 then hidden[#hidden + 1] = other end
        end
    end
    for _, other in ipairs(hidden) do
        if DoesEntityExist(other) then SetEntityLocallyInvisible(other) end
    end
end

--- Let go. With `still` the ped stays where the next script wants it.
function Stand.free(still)
    if not Stand.on then return end
    Stand.on, hidden, off = false, {}, {}
    local me = ped()
    ClearPedTasksImmediately(me)
    if still then return end
    FreezeEntityPosition(me, false)
    SetEntityInvincible(me, false)
end
