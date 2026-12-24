-- SPDX-License-Identifier: Apache-2.0
-- Waiting with a limit, fades, models and animations.

Load = {}

--- Wait until `test()` is true, at most `ms`. Whether it became true.
function Load.wait(test, ms)
    local stop = GetGameTimer() + ms
    while not test() do
        if GetGameTimer() >= stop then return false end
        Wait(0)
    end
    return true
end

function Load.dark()
    if IsScreenFadedOut() then return end
    DoScreenFadeOut(Config.fadeMs)
    Load.wait(IsScreenFadedOut, Config.fadeMs + 1000)
end

function Load.bright()
    if not IsScreenFadedIn() then DoScreenFadeIn(Config.fadeMs) end
end

--- Load a model by name. Its hash, or nil.
function Load.model(name)
    local hash = GetHashKey(tostring(name))
    if not IsModelInCdimage(hash) or not IsModelValid(hash) then return nil end
    RequestModel(hash)
    return Load.wait(function() return HasModelLoaded(hash) end, Config.limits.model) and hash or nil
end

--- Load an animation dictionary. Whether it is there.
function Load.anim(dict)
    if not DoesAnimDictExist(dict) then return false end
    RequestAnimDict(dict)
    return Load.wait(function() return HasAnimDictLoaded(dict) end, 3000)
end
