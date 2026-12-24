-- SPDX-License-Identifier: Apache-2.0
-- What the server sends, and what other scripts can use (docs/scripting.md).

local on = {}

function on.open(data) Editor.open(data) end

--- Delete objects that hang on the player's ped: a phone or a cup another
--- script left there.
local function clear(ped)
    for _, object in ipairs(GetGamePool('CObject')) do
        if IsEntityAttachedToEntity(object, ped) then
            NetworkRequestControlOfEntity(object)
            SetEntityAsMissionEntity(object, true, true)
            DetachEntity(object, true, true)
            DeleteEntity(object)
        end
    end
end

function on.wear(d)
    if Editor.isOpen() and not d.close then return Editor.saved(d.look) end
    if d.close then Editor.close() end
    if d.reload then clear(PlayerPedId()) end
    if Dress.player(d.look) then TriggerEvent(FSXBase.RES .. ':changed') end
end

function on.shut() Editor.stop() end

--- The player is too far from where the menu was opened.
function on.left()
    if not Editor.close() then return end
    FSXBase.toast(FSXKit.text('notice.LEFT'), 'info')
end

--- Clothes a script makes the player wear, which stay on.
function on.required(d) Wheel.require(type(d.wear) == 'table' and d.wear or nil) end

RegisterNetEvent(FSXBase.RES .. ':client', function(kind, data)
    if on[kind] and type(data) == 'table' then CreateThread(function() on[kind](data) end) end
end)

--- What `ped` wears, without its face and hair, or nil when there is
--- nothing to remember.
exports('getPedAppearance', function(ped) return Dress.read(ped) end)

--- Put a look on a ped that has its model. Whether it worked.
exports('setPedAppearance', function(ped, look) return Dress.apply(ped, look) end)

--- Make the look of a new character where the player's ped stands now:
--- `options = { name?, model?, heading?, sky? = { hour, weather }, back? }`.
--- Returns whether the editor opened; else why not. Call it from a thread.
exports('openCreation', function(options)
    local data, err = FSXBase.call('create')
    if not data then return false, err and err.code or 'UNAVAILABLE' end
    local o = type(options) == 'table' and options or {}
    return Editor.open(data, { name = o.name, model = o.model, heading = tonumber(o.heading), sky = o.sky, back = o.back == true, scene = true })
end)

exports('isOpen', function() return Editor.busy() end)

--- Close the editor without saving.
exports('closeEditor', Editor.leave)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() or not Editor.isOpen() then return end
    local look = Editor.stop()
    DoScreenFadeIn(0)
    if look then Dress.player(look) end
end)
