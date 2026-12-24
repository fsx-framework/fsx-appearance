-- SPDX-License-Identifier: Apache-2.0
-- The names config.lua uses for the parts of a look, and the numbers the
-- game knows them by.

Pieces = {
    clothes = { top = 11, undershirt = 8, arms = 3, legs = 4, shoes = 6, neck = 7, bag = 5, vest = 9, mask = 1, decals = 10 },
    props = { hat = 0, glasses = 1, ears = 2, watch = 6, bracelet = 7 },
    overlays = {
        blemishes = 0, beard = 1, brows = 2, ageing = 3, makeup = 4, blush = 5, complexion = 6, sundamage = 7,
        lipstick = 8, freckles = 9, chest = 10, bodymarks = 11,
    },
    zones = { 'head', 'torso', 'left_arm', 'right_arm', 'left_leg', 'right_leg' },
    male = 'mp_m_freemode_01', female = 'mp_f_freemode_01',
}

-- What the two bodies wear where they wear nothing. It never costs anything.
local BARE = {
    male = { ['1'] = 0, ['4'] = 61, ['5'] = 0, ['6'] = 34, ['7'] = 0, ['8'] = 15, ['9'] = 0, ['10'] = 0, ['11'] = 15, ['3'] = 15 },
    female = { ['1'] = 0, ['4'] = 15, ['5'] = 0, ['6'] = 35, ['7'] = 0, ['8'] = 14, ['9'] = 0, ['10'] = 0, ['11'] = 15, ['3'] = 15 },
}

local names = { clothes = {}, props = {}, overlays = {} }
for group, list in pairs(names) do
    for name, id in pairs(Pieces[group]) do list[tostring(id)] = name end
end

--- The name of number `id` (text) of `group`: clothes, props or overlays.
function Pieces.name(group, id)
    return names[group] and names[group][tostring(id)] or nil
end

--- The group and the number (text) of a piece of clothing by its name.
function Pieces.find(name)
    for _, group in ipairs({ 'clothes', 'props' }) do
        local id = Pieces[group][name]
        if id then return group, tostring(id) end
    end
end

--- `male` or `female` for the two bodies with a face, else nil.
function Pieces.body(model)
    return model == Pieces.male and 'male' or model == Pieces.female and 'female' or nil
end

--- What `body` has at a place where it wears nothing, or nil.
function Pieces.bare(body, group, id)
    if group == 'props' then return -1 end
    return BARE[body] and BARE[body][id] or nil
end

-- The arms of the first tops of the game, which it does not name itself.
local SLEEVES = {
    male = { [0] = 0, 0, 2, 1, 4, 5, 14, 14, 8, 0, 14, 15, 12, 11, 12, 15 },
    female = { [0] = 0, 5, 2, 3, 4, 4, 5, 5, 5, 0, 5, 4, 12, 15, 14, 15 },
}

--- The arms that belong to one of those tops, or nil.
function Pieces.sleeves(body, top) return SLEEVES[body] and SLEEVES[body][top] or nil end
