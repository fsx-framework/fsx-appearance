-- SPDX-License-Identifier: Apache-2.0
-- The page of this package: its texts, its settings, and what it shows.

Page = { open = false }

local RES = GetCurrentResourceName()
local ready = false
local current -- the last screen, for a page that starts late

function Page.send(kind, data)
    local message = { fsx = 1, type = kind }
    for k, v in pairs(data or {}) do message[k] = v end
    SendNUIMessage(message)
end

function Page.show(kind, data)
    current = { kind = kind, data = data }
    Page.open = true
    if ready then Page.send(kind, data) end
    SetNuiFocus(true, true)
    -- With `walk` the player goes on moving while the mouse is on the page.
    SetNuiFocusKeepInput(data ~= nil and data.walk == true)
end

function Page.close()
    current = nil
    if not Page.open then return end
    Page.open = false
    SetNuiFocusKeepInput(false)
    SetNuiFocus(false, false)
    Page.send('close')
end

local function readTexts(lang, into)
    local ok, all = pcall(json.decode, LoadResourceFile(RES, ('locales/%s.json'):format(lang)) or 'null')
    for key, text in pairs(ok and type(all) == 'table' and all or {}) do
        if type(text) == 'string' then into[key] = text end
    end
end

--- Every text, in the server's language and otherwise in English.
local function texts()
    local out, lang = {}, GetConvar('fsx_locale', 'en')
    readTexts('en', out)
    if lang ~= 'en' and lang:match('^[%a_-]+$') then readTexts(lang, out) end
    return out, lang
end

local function settings()
    Page.send('settings', { screen = Config.screen, sound = Config.sound, money = Config.money, numbers = Config.numbers, wheel = { size = Config.wheel.size, place = Config.wheel.place } })
end

RegisterNUICallback('ready', function(_, cb)
    ready = true
    local all, lang = texts()
    Page.send('texts', { texts = all, language = lang })
    settings()
    if current then Page.send(current.kind, current.data) end
    cb({ ok = true })
end)

FSXOptions.onChange(function()
    settings()
    if Camera then Camera.aim() end
end)

--- The text of an option in the language of the server, else `label`.
local function named(key, label)
    local text = FSXKit.text('option.' .. key)
    return text ~= 'option.' .. key and text or label
end

--- What the player can choose. Nothing about the wheel when it is off.
local function choices()
    local view = FSXOptions.view()
    local groups = {}
    for _, group in ipairs(view.groups) do
        local topic = group.settings[1].key:match('^[^.]+')
        if topic ~= 'wheel' or Config.wheel.enabled then
            group.label = named(topic, group.label)
            for _, setting in ipairs(group.settings) do
                setting.label = named(setting.key, setting.label)
                local options = setting.options and {}
                for i, o in ipairs(setting.options or {}) do
                    options[i] = { value = o.value, label = named(setting.key .. '.' .. tostring(o.value), o.label) }
                end
                setting.options = options
            end
            groups[#groups + 1] = group
        end
    end
    return { name = view.name, label = view.label, groups = groups }
end

-- The player's own settings: { key, value } changes one, { key } goes back
-- to the server's, { all = true } does that for all. Nothing only reads.
RegisterNUICallback('setting', function(data, cb)
    if type(data) ~= 'table' then return cb({ ok = false }) end
    if data.all == true or type(data.key) == 'string' then
        local key = data.all ~= true and data.key or nil
        if not FSXOptions.choose(key, key and data.value) then return cb({ ok = false }) end
    end
    cb({ ok = true, view = choices() })
end)
