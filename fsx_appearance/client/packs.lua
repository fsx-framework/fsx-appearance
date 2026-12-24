-- SPDX-License-Identifier: Apache-2.0
-- Clothing packs. The game counts the clothes of all packs through, so the
-- numbers move when a server adds a pack. A saved piece therefore also
-- names its pack and its number in it, and is found again by those.

Packs = {}

local HAIR = 2
local able

local function can(ped)
    if able == nil then
        able = GetPedCollectionNameFromDrawable ~= nil and GetPedCollectionLocalIndexFromDrawable ~= nil
            and GetPedDrawableGlobalIndexFromCollection ~= nil and GetPedCollectionNameFromProp ~= nil
            and GetPedCollectionLocalIndexFromProp ~= nil and GetPedPropGlobalIndexFromCollection ~= nil
            and (pcall(GetPedCollectionNameFromDrawable, ped, 11, 0))
    end
    return able
end

--- The pack ('' for the game itself) and the number in it of a drawable, or
--- nil.
function Packs.of(ped, prop, id, drawable)
    if drawable < 0 or not can(ped) then return nil end
    local name, number
    if prop then
        name, number = GetPedCollectionNameFromProp(ped, id, drawable), GetPedCollectionLocalIndexFromProp(ped, id, drawable)
    else
        name, number = GetPedCollectionNameFromDrawable(ped, id, drawable), GetPedCollectionLocalIndexFromDrawable(ped, id, drawable)
    end
    if type(name) ~= 'string' or type(number) ~= 'number' or number < 0 then return nil end
    return name, number
end

--- The drawable that piece number `number` of pack `name` has now, else
--- `drawable`.
local function find(ped, prop, id, name, number, drawable)
    if type(name) ~= 'string' or not number or not can(ped) then return drawable end
    local now = prop and GetPedPropGlobalIndexFromCollection(ped, id, name, number) or GetPedDrawableGlobalIndexFromCollection(ped, id, name, number)
    return type(now) == 'number' and now >= 0 and now or drawable
end

--- `look` with every piece named by its pack, for saving.
function Packs.name(ped, look)
    for _, group in ipairs({ 'clothes', 'props' }) do
        for id, piece in pairs(look[group] or {}) do
            piece[3], piece[4] = Packs.of(ped, group == 'props', tonumber(id), piece[1])
        end
    end
    if look.hair then look.hair.pack, look.hair.number = Packs.of(ped, false, HAIR, look.hair.style) end
    return look
end

--- `look` with the numbers the pieces have on this server now.
function Packs.resolve(ped, look)
    for _, group in ipairs({ 'clothes', 'props' }) do
        for id, piece in pairs(look[group] or {}) do
            piece[1] = find(ped, group == 'props', tonumber(id), piece[3], piece[4], piece[1])
        end
    end
    if look.hair then look.hair.style = find(ped, false, HAIR, look.hair.pack, look.hair.number, look.hair.style) end
    return look
end
