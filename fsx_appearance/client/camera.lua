-- SPDX-License-Identifier: Apache-2.0
-- The camera of the editor: it stands in front of the player's ped, glides
-- between the views, and never goes through a wall. Camera.stop gives the
-- game back in every case.

Camera = { on = false }

local FOV = 34.0
local EASE = 7.0 -- how fast it glides
local AXES = { 'x', 'y', 'z', 'ax', 'ay', 'az' }
-- distance, and the height it looks at, from the middle of the ped
local VIEWS = {
    body = { 3.7, -0.03 }, face = { 1.0, 0.64 }, torso = { 1.75, 0.26 }, legs = { 1.9, -0.45 }, feet = { 1.15, -0.84 },
    head = { 1.2, 0.68 }, hands = { 1.9, 0.02 },
}

local cam, now, goal, sky, at
local round = 0 -- counts the starts: an older loop ends
local heading = 0.0 -- where the camera stands, seen from the ped
local view, zoom, tilt = 'body', 1.0, 2.0
local light = true

local function ahead(degrees)
    local a = math.rad(degrees)
    return -math.sin(a), math.cos(a)
end

--- How far it is free from the ped towards `degrees`, at most `far` metres.
local function free(degrees, far, height)
    local fx, fy = ahead(degrees)
    local ray = StartExpensiveSynchronousShapeTestLosProbe(at.x, at.y, at.z + height, at.x + fx * far, at.y + fy * far, at.z + height, 1 | 16, PlayerPedId(), 7)
    local _, hit, where = GetShapeTestResult(ray)
    if hit ~= 1 and hit ~= true then return far end
    return math.sqrt((where.x - at.x) ^ 2 + (where.y - at.y) ^ 2)
end

--- The heading with the most room, `wanted` first.
local function roomy(wanted)
    local best, most = wanted, free(wanted, 4.2, 0.3)
    if most >= 3.4 then return wanted end
    for i = 1, 11 do
        local try = (wanted + i * 30) % 360
        local room = free(try, 4.2, 0.3)
        if room > most + 0.2 then best, most = try, room end
    end
    return best
end

local function aim()
    if not Camera.on then return end
    local v = VIEWS[view]
    local distance = v[1] * zoom
    local lift = math.sin(math.rad(tilt)) * distance
    distance = math.min(distance, math.max(0.6, free(heading, distance + 0.3, v[2]) - 0.3))
    local fx, fy = ahead(heading)
    -- The panel covers one side of the screen, so the ped goes to the other.
    local side = Config.screen.side == 'right' and -1 or 1
    local shift = side * distance * math.tan(math.rad(FOV) / 2) * GetAspectRatio(false) * 0.27
    local rx, ry = fy * shift, -fx * shift
    goal = {
        x = at.x + fx * distance + rx, y = at.y + fy * distance + ry, z = at.z + v[2] + math.max(lift, -0.9 - v[2]),
        ax = at.x + rx, ay = at.y + ry, az = at.z + v[2],
    }
end

local function set()
    SetCamCoord(cam, now.x + 0.0, now.y + 0.0, now.z + 0.0)
    PointCamAtCoord(cam, now.ax + 0.0, now.ay + 0.0, now.az + 0.0)
end

local function glide(seconds)
    if not goal then return end
    local share = (not now or not Config.screen.motion) and 1.0 or 1.0 - math.exp(-EASE * seconds)
    local moved, step = now == nil, {}
    for _, k in ipairs(AXES) do
        local from = now and now[k] or goal[k]
        step[k] = from + (goal[k] - from) * share
        moved = moved or math.abs(goal[k] - from) > 0.0005
    end
    if not moved then return end
    now = step
    set()
end

--- A soft light from beside the camera, so clothes show at night too.
local function shine()
    if not light or not now then return end
    local dx, dy, dz = at.x - now.x, at.y - now.y, at.z + 0.3 - now.z - 0.5
    local far = math.sqrt(dx * dx + dy * dy + dz * dz)
    if far < 0.01 then return end
    DrawSpotLight(now.x, now.y, now.z + 0.5, dx / far, dy / far, dz / far, 255, 244, 230, far + 2.5, 2.2, 0.0, 28.0, 18.0)
end

local function run()
    round = round + 1
    local mine, last, tick = round, GetGameTimer(), 0
    while Camera.on and mine == round do
        local t = GetGameTimer()
        HideHudAndRadarThisFrame()
        DisableAllControlActions(0)
        if sky then NetworkOverrideClockTime(sky.hour, 0, 0) end
        glide(math.min(0.1, (t - last) / 1000))
        shine()
        Stand.frame()
        last = t
        if sky and t >= tick then
            tick = t + 1000
            SetOverrideWeather(sky.weather)
            SetWeatherTypeNowPersist(sky.weather)
        end
        Wait(0)
    end
end

--- Look at the ped standing at `coords`. `wanted` is where it looks; the
--- answer is where it should look, with room for the camera in front.
--- `hour` and `weather` of `sky_` are only for this player.
function Camera.start(coords, wanted, sky_, fixed)
    at = { x = coords.x, y = coords.y, z = coords.z }
    sky = type(sky_) == 'table' and tonumber(sky_.hour) and { hour = math.floor(sky_.hour) % 24, weather = tostring(sky_.weather or 'EXTRASUNNY') } or nil
    heading = fixed and wanted or roomy(wanted)
    view, zoom, tilt, now, goal, light = 'body', 1.0, 2.0, nil, nil, true
    if not Camera.on then
        Camera.on = true
        cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', false)
        SetCamFov(cam, FOV)
        CreateThread(run)
    end
    aim()
    glide(1.0)
    SetCamActive(cam, true)
    RenderScriptCams(true, not fixed and Config.screen.motion, 500, true, true)
    return heading
end

--- Look at one part: body, face, head, torso, legs, feet or hands.
function Camera.view(name)
    if not VIEWS[name] then return end
    view, zoom, tilt = name, 1.0, 2.0
    aim()
end

--- Come closer (below 0) or go away, and look from higher or lower.
function Camera.move(steps, degrees)
    zoom = math.max(0.45, math.min(1.5, zoom + steps))
    tilt = math.max(-25.0, math.min(50.0, tilt + degrees))
    aim()
end

function Camera.light(on) light = on end

--- Aim again, after a change of the settings.
Camera.aim = aim

function Camera.stop()
    if not Camera.on then return end
    Camera.on, now, goal = false, nil, nil
    RenderScriptCams(false, false, 0, true, true)
    SetCamActive(cam, false)
    DestroyCam(cam, false)
    cam = nil
    if sky then
        NetworkClearClockTimeOverride()
        ClearOverrideWeather()
        ClearWeatherTypePersist()
        sky = nil
    end
end
