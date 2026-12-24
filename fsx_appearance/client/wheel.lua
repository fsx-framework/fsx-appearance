-- SPDX-License-Identifier: Apache-2.0
-- The clothing wheel: take clothes off, wear them another way, and put them
-- on again, with a key, with commands or from another script. All of these
-- go through Wheel.act, so the same conditions count for each.

Wheel = {}

local EVENT = GetCurrentResourceName() .. ':'
local PLACES = { left = 0.28, centre = 0.5, right = 0.72 }
local AFTER = 300 -- ms without punches after the wheel closed
local LOOK_AGAIN = 250 -- ms between two looks at the clothes while it is open
-- Looking around, shooting, punching, the weapon wheel, the pause menu and
-- the radio, while the mouse is on the wheel.
local CONTROLS = {
    1, 2, 14, 15, 16, 17, 24, 25, 37, 45, 68, 69, 70, 85, 91, 92, 99, 100, 106, 114, 115, 140, 141, 142, 143, 199, 200, 257, 263, 264, 331,
}

local shown = false
local busy = false
local required -- { clothes, props } that a script makes the player wear
local blocks = {} -- [resource] = true: scripts that allow none of it now

local function listed(list, value)
    for _, v in ipairs(list) do
        if v == value then return true end
    end
    return false
end

--- Whether nothing can be taken off now.
local function blocked(ped)
    if not Config.wheel.enabled or next(blocks) or Editor.busy() or IsPauseMenuActive() then return true end
    if IsEntityDead(ped) or IsPedRagdoll(ped) or IsPedFalling(ped) or IsPedSwimmingUnderWater(ped) or IsPedCuffed(ped) then return true end
    return not Config.wheel.vehicle and IsPedInAnyVehicle(ped, false)
end

--- Whether a script makes the player wear this piece.
local function locked(piece)
    if not required then return false end
    local group, id = Pieces.find(piece == 'gloves' and 'arms' or piece)
    return group ~= nil and required[group] ~= nil and required[group][id] ~= nil
end

--- Whether a piece can be worn another way, but not taken off.
local function fixed(piece) return locked(piece) or listed(Config.wheel.fixed, piece) end

--- What `all` takes off now: pieces of the wheel.
local function removable(ped)
    local out = {}
    for _, name in ipairs(Config.wheel.undress) do
        if listed(Config.wheel.pieces, name) and not fixed(name) and Layer.state(ped, name) == 'on' then out[#out + 1] = name end
    end
    return out
end

--- What the page shows: each piece with its state, and what the buttons in
--- the middle can do.
local function view(ped)
    local out = { pieces = {}, dress = Layer.any(), undress = false }
    for i, name in ipairs(Config.wheel.pieces) do
        local state = Layer.state(ped, name)
        out.pieces[i] = {
            name = name, state = state, locked = fixed(name) or nil, turned = Layer.turned(name) or nil,
            style = state == 'on' and not locked(name) and listed(Config.wheel.styles, name) and Layer.styled(ped, name) or nil,
        }
    end
    out.undress = #removable(ped) > 0
    return out
end

-- ------------------------------------------------------------ taking off

--- Play the move `name`. Returns how long to wait until the clothes change,
--- and from then to its end.
local function move(ped, name)
    local clip = Config.wheel.moves and Config.wheel.clips[name]
    if not clip or not Load.anim(clip[1]) then return 0, 0 end
    local still = clip.still and not IsPedInAnyVehicle(ped, false)
    TaskPlayAnim(ped, clip[1], clip[2], 3.0, 3.0, clip[3], still and 0 or 48, 0.0, false, false, false)
    RemoveAnimDict(clip[1])
    return clip[4], math.max(0, clip[3] - clip[4])
end

--- What `what` of `piece` would do now: a function that does it, and its
--- move. Else nil and the text that says why not.
local function plan(ped, piece, what)
    if piece == 'all' then
        local off = what == 'off' or what == 'turn' and not Layer.any()
        if not off then return Layer.any() and function() Layer.dress() end or nil, Layer.any() and 'all' or 'NOTHING_OFF' end
        local list = removable(ped)
        if #list == 0 then return nil, required and 'REQUIRED' or 'NOTHING_ON' end
        return function()
            for _, name in ipairs(list) do Layer.take(name, true) end
        end, 'all'
    end
    local state = Layer.state(ped, piece)
    if locked(piece) and state ~= 'off' then return nil, 'REQUIRED' end
    if what == 'style' then
        if state ~= 'on' or not listed(Config.wheel.styles, piece) or not Layer.styled(ped, piece) then return nil, 'NO_STYLE' end
        return function() Layer.next(ped, piece) end, 'style'
    end
    if fixed(piece) and state == 'on' and what ~= 'on' then return nil, 'REQUIRED' end
    if state == 'none' or what == 'off' and state == 'off' then return nil, 'NOTHING_ON' end
    if what == 'on' and state == 'on' then return nil, 'NOTHING_OFF' end
    local away = state == 'on'
    return function() Layer.take(piece, away) end, not away and Config.wheel.clips[piece .. '_on'] and piece .. '_on' or piece
end

local function run(piece, what)
    local ped = PlayerPedId()
    if blocked(ped) then return false, 'NOT_NOW' end
    Layer.sync(ped)
    local fn, name = plan(ped, piece, what)
    if not fn then return false, name end
    local before, after = move(ped, name)
    if before > 0 then Wait(before) end
    -- Much can happen in a second: another body, new clothes, handcuffs.
    if PlayerPedId() ~= ped or blocked(ped) then return false, 'NOT_NOW' end
    Layer.sync(ped)
    fn, name = plan(ped, piece, what)
    if not fn then return false, name end
    fn()
    Layer.apply(ped)
    TriggerEvent(EVENT .. 'worn', piece, piece ~= 'all' and Layer.state(ped, piece) or Layer.any() and 'off' or 'on')
    if after > 0 then Wait(after) end
    return true
end

--- Take `piece` off or put it on: `what` is on, off, turn (the other of the
--- two) or style (worn another way). `piece` can be 'all'. Returns whether
--- it worked, else false and a code. In a thread.
function Wheel.act(piece, what)
    if busy then return false, 'WAIT' end
    if piece ~= 'all' and not listed(Config.wheel.pieces, piece) then return false, 'NOT_FOUND' end
    busy = true
    local ok, done, code = pcall(run, piece, what)
    busy = false
    if ok then return done, code end
    print('[fsx_appearance] ' .. tostring(done))
    return false, 'UNAVAILABLE'
end

--- The same for the player, who hears why it did not work.
local function try(piece, what)
    local done, code = Wheel.act(piece, what)
    if not done and code ~= 'WAIT' then FSXBase.toast(FSXKit.text('notice.' .. code), 'error') end
    return done, code
end

--- Whether a hit knocks off the hat of `ped`. Without the wheel and this
--- setting it is left to the game and to other scripts.
function Wheel.hats(ped)
    if Config.wheel.enabled or Config.wheel.stay then SetPedCanLosePropsOnDamage(ped, not Config.wheel.stay, 0) end
end

--- The clothes a script makes the player wear, or nil. They stay on.
function Wheel.require(wear) required = wear end

-- ------------------------------------------------------------ the wheel

function Wheel.close()
    if not shown then return end
    shown = false
    Page.close()
end

local function punches()
    local stop = GetGameTimer() + AFTER
    while not shown and GetGameTimer() < stop do
        for _, control in ipairs({ 24, 25, 140, 141, 142, 257, 263, 264 }) do DisableControlAction(0, control, true) end
        Wait(0)
    end
end

--- While it is open: keep the mouse from the game, and show what changes.
local function watch(first)
    local told, next_ = json.encode(first), GetGameTimer() + LOOK_AGAIN
    while shown do
        for _, control in ipairs(CONTROLS) do DisableControlAction(0, control, true) end
        DisablePlayerFiring(PlayerId(), true)
        if GetGameTimer() >= next_ then
            next_ = GetGameTimer() + LOOK_AGAIN
            local ped = PlayerPedId()
            if blocked(ped) then
                Wheel.close()
            elseif not busy then
                Layer.sync(ped)
                local data = view(ped)
                local text = json.encode(data)
                if text ~= told then
                    told = text
                    Page.send('wheelState', data)
                end
            end
        end
        Wait(0)
    end
    punches()
end

--- Open the wheel. Whether it opened.
function Wheel.open()
    local ped = PlayerPedId()
    if shown or IsNuiFocused() or blocked(ped) then return false end
    Layer.sync(ped)
    local data = view(ped)
    data.walk, data.press = true, Config.wheel.mode == 'press'
    shown = true
    Page.show('wheel', data)
    SetCursorLocation(PLACES[Config.wheel.place] or PLACES.right, 0.5)
    CreateThread(function() watch(view(ped)) end)
    return true
end

function Wheel.isOpen() return shown end

if Config.wheel.enabled then
    FSXKeys.add({
        name = 'wheel', label = FSXKit.text('client.wheel'), key = Config.wheel.key, inMenus = true,
        onPress = function()
            if shown then return Wheel.close() end
            Wheel.open()
        end,
        onRelease = function()
            if Config.wheel.mode ~= 'press' then Wheel.close() end
        end,
    })
end

RegisterNUICallback('wheel', function(data, cb)
    if not shown or type(data) ~= 'table' then return cb({ ok = false }) end
    if data.act == 'close' then
        Wheel.close()
        return cb({ ok = true })
    end
    if data.act ~= 'turn' and data.act ~= 'style' and data.act ~= 'on' and data.act ~= 'off' then return cb({ ok = false }) end
    CreateThread(function()
        local done, code = try(tostring(data.piece), data.act)
        local ped = PlayerPedId()
        if not busy then Layer.sync(ped) end -- the body can be another one now
        cb({ ok = done, code = code, view = view(ped) })
    end)
end)

-- ------------------------------------------------------------ commands

local function command(name, piece, what, help)
    if type(name) ~= 'string' or name == '' then return end
    RegisterCommand(name, function()
        CreateThread(function() try(piece, what) end)
    end, false)
    TriggerEvent('chat:addSuggestion', '/' .. name, help)
end

if Config.wheel.enabled then
    for _, piece in ipairs(Config.wheel.pieces) do
        local label = FSXKit.text('piece.' .. piece)
        command(Config.wheel.commands[piece], piece, 'turn', FSXKit.text('client.turn', { piece = label }))
        if listed(Config.wheel.styles, piece) then
            command(Config.wheel.styleCommands[piece], piece, 'style', FSXKit.text('client.style', { piece = label }))
        end
    end
    command(Config.wheel.allCommand, 'all', 'turn', FSXKit.text('client.all'))
end

-- ------------------------------------------------------------ other scripts

exports('takeOff', function(piece) return Wheel.act(piece, 'off') end)
exports('putOn', function(piece) return Wheel.act(piece, 'on') end)
exports('otherStyle', function(piece) return Wheel.act(piece, 'style') end)
exports('openWheel', Wheel.open)
exports('closeWheel', Wheel.close)

--- `on`, `off`, or `none` when the player wears nothing there.
exports('getPiece', function(piece)
    if not listed(Config.wheel.pieces, piece) then return nil end
    local ped = PlayerPedId()
    if not busy then Layer.sync(ped) end
    return Layer.state(ped, piece)
end)

--- Allow none of it while `on` is true.
exports('blockWheel', function(on)
    blocks[GetInvokingResource() or ''] = on == true or nil
    if on == true then Wheel.close() end
end)

AddEventHandler('onResourceStop', function(name)
    blocks[name] = nil
    if name ~= GetCurrentResourceName() then return end
    Wheel.close()
    if not Layer.any() then return end
    local ped = PlayerPedId()
    Layer.sync(ped)
    Layer.dress()
    Layer.apply(ped)
end)

Wheel.hats(PlayerPedId())
