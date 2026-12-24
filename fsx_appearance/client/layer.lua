-- SPDX-License-Identifier: Apache-2.0
-- What the player took off, or wears another way, on top of the clothes the
-- character has. The clothes themselves stay as they are: shops, outfits and
-- the saved look never see a piece as gone. A piece another script changes
-- meanwhile is left alone from then on.

Layer = {}

local HAIR = 2
local FALLS = { 'hat', 'glasses' } -- what a hit can knock off
local PLACES = { 'hair' } -- every place on a body: a piece by its name

for _, group in ipairs({ 'clothes', 'props' }) do
    for name in pairs(Pieces[group]) do PLACES[#PLACES + 1] = name end
end

local model
local base = {} -- [place] = what the character wears there
local now = {} -- [place] = what this file put there instead
local off = {} -- [piece] = true. Gloves are a piece too, in the place of the arms
local style = {} -- [place] = the other way to wear it
local last = {} -- [place] = the last hat and glasses on the head

local function same(a, b) return a[1] == b[1] and (a[1] < 0 or a[2] == b[2]) end

local function where(place)
    if place == 'hair' then return 'clothes', HAIR end
    local group, id = Pieces.find(place)
    return group, tonumber(id)
end

local function read(ped, place)
    local group, id = where(place)
    if group == 'clothes' then return { GetPedDrawableVariation(ped, id), GetPedTextureVariation(ped, id) } end
    return { GetPedPropIndex(ped, id), math.max(0, GetPedPropTextureIndex(ped, id)) }
end

local function put(ped, place, piece)
    local group, id = where(place)
    if group == 'clothes' then return SetPedComponentVariation(ped, id, piece[1], piece[2], 0) end
    if piece[1] < 0 then return ClearPedProp(ped, id) end
    SetPedPropIndex(ped, id, piece[1], piece[2], true)
end

local function body(ped) return Pieces.body(Dress.body(ped)) end

--- What a place looks like with nothing worn there, or nil when this body
--- has no such thing.
local function none(ped, place)
    local group, id = Pieces.find(place)
    if group == 'props' then return { -1, 0 } end
    local own = Config.wheel.bare[body(ped) or '']
    local number = own and own[place] or Pieces.bare(body(ped), group, id)
    return number and { number, 0 } or nil
end

--- Forget all of it: the player was dressed anew, in `look`.
function Layer.forget(look)
    base, now, off, style, last = {}, {}, {}, {}, {}
    model = nil
    for _, place in ipairs(FALLS) do
        local piece = look and look.props[tostring(Pieces.props[place])]
        if piece and piece[1] >= 0 then last[place] = { piece[1], piece[2] } end
    end
end

local function drop(place)
    now[place], style[place], off[place] = nil, nil, nil
    if place == 'arms' then off.gloves = nil end
end

--- Look at what `ped` wears now.
function Layer.sync(ped)
    if model and GetEntityModel(ped) ~= model then Layer.forget() end
    model = GetEntityModel(ped)
    for _, place in ipairs(PLACES) do
        local worn = read(ped, place)
        if not now[place] or not same(worn, now[place]) then
            drop(place)
            base[place] = worn
        end
    end
    for _, place in ipairs(FALLS) do
        if base[place][1] >= 0 then
            last[place] = base[place]
        elseif last[place] then
            -- It was knocked off: it can be put on again.
            base[place], now[place], off[place] = last[place], { -1, 0 }, true
        end
    end
end

--- The arms of `top`, or nil when the game knows none.
local function sleeves(ped, top) return Dress.sleeves(ped, top[1], top[2]) end

local function arms(ped)
    if off.top then return none(ped, 'arms') end
    local top = style.top or base.top
    if off.gloves then return sleeves(ped, top) or base.arms end
    if style.top then
        local fit = sleeves(ped, base.top)
        if fit and same(fit, base.arms) then return sleeves(ped, top) or base.arms end
    end
    return base.arms
end

--- What should be at a place.
local function wanted(ped, place)
    if place == 'arms' then return arms(ped) end
    if place == 'hair' then return off.hair and { Config.wheel.tied[body(ped)], 0 } or base.hair end
    if off[place] or off.top and (place == 'undershirt' or place == 'decals') then return none(ped, place) end
    return style[place] or base[place]
end

--- Put on `ped` what the layer says. After Layer.sync.
function Layer.apply(ped)
    for _, place in ipairs(PLACES) do
        local piece = wanted(ped, place) or base[place]
        if not same(read(ped, place), piece) then put(ped, place, piece) end
        now[place] = not same(piece, base[place]) and piece or nil
    end
end

local function long(ped)
    local styles = Config.wheel.long[body(ped) or '']
    for _, n in ipairs(styles or {}) do
        if n == base.hair[1] then return true end
    end
    return false
end

--- `on`, `off`, or `none` when there is nothing to take off.
function Layer.state(ped, piece)
    if off[piece] then return 'off' end
    if piece == 'hair' then return long(ped) and Config.wheel.tied[body(ped)] and 'on' or 'none' end
    if piece == 'gloves' then
        local top = style.top or base.top
        local ok = body(ped) and not off.top and Styles.gloved(ped, base.arms[1]) and sleeves(ped, top)
        return ok and 'on' or 'none'
    end
    if off.top and piece == 'undershirt' then return 'none' end
    local empty, group, id = none(ped, piece), Pieces.find(piece)
    if not empty or base[piece][1] == empty[1] or Catalog.empty(body(ped), group, id, base[piece][1]) then return 'none' end
    return 'on'
end

--- Take a piece off, or put it on again.
function Layer.take(piece, away) off[piece] = away or nil end

--- The ways to wear a piece, the one the character has first.
local function ways(ped, piece)
    local group, id = where(piece)
    local out = { base[piece] }
    for _, other in ipairs(Styles.of(ped, group, id, base[piece])) do out[#out + 1] = other end
    return out
end

--- Whether a piece that is on can be worn another way.
function Layer.styled(ped, piece)
    return Pieces.find(piece) ~= nil and body(ped) ~= nil and Layer.state(ped, piece) == 'on' and #ways(ped, piece) > 1
end

--- Wear a piece the next way.
function Layer.next(ped, piece)
    local all, at = ways(ped, piece), 1
    for i, way in ipairs(all) do
        if style[piece] and same(way, style[piece]) then at = i end
    end
    at = at % #all + 1
    style[piece] = at > 1 and all[at] or nil
end

--- Whether a piece is worn another way than the character has it.
function Layer.turned(piece) return style[piece] ~= nil end

--- Whether anything is off or worn another way.
function Layer.any() return next(off) ~= nil or next(style) ~= nil end

--- Put everything on again, as the character has it.
function Layer.dress() off, style = {}, {} end

--- `look`, read from the player's ped, with everything on.
function Layer.whole(look)
    for _, group in ipairs({ 'clothes', 'props' }) do
        for id, piece in pairs(look[group]) do
            local place = Pieces.name(group, id)
            if place and now[place] and same(piece, now[place]) then look[group][id] = { base[place][1], base[place][2] } end
        end
    end
    return look
end
