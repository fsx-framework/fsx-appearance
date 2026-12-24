-- SPDX-License-Identifier: Apache-2.0
-- What the editor can offer on a ped: how many of everything, which clothes
-- the player's rules allow, colours, and pictures.

Catalog = {}

local HAIR = 2

local function hex(r, g, b)
    return ('#%02x%02x%02x'):format(r or 0, g or 0, b or 0)
end

local colours

--- The colours of hair and make-up.
function Catalog.colours()
    if colours then return colours end
    colours = { hair = {}, makeup = {} }
    for i = 0, GetNumHairColors() - 1 do colours.hair[i + 1] = hex(GetPedHairRgbColor(i)) end
    for i = 0, GetNumMakeupColors() - 1 do colours.makeup[i + 1] = hex(GetPedMakeupRgbColor(i)) end
    return colours
end

--- How many styles each overlay has.
function Catalog.overlays()
    local out = {}
    for id = 0, 11 do out[tostring(id)] = GetPedHeadOverlayNum(id) end
    return out
end

local function count(ped, group, id)
    if group == 'hair' then return GetNumberOfPedDrawableVariations(ped, HAIR) end
    if group == 'props' then return GetNumberOfPedPropDrawableVariations(ped, id) end
    return GetNumberOfPedDrawableVariations(ped, id)
end

--- How many colours a piece has.
local function textures(ped, group, id, drawable)
    if drawable < 0 then return 0 end
    if group == 'hair' then return GetNumberOfPedTextureVariations(ped, HAIR, drawable) end
    if group == 'props' then return GetNumberOfPedPropTextureVariations(ped, id, drawable) end
    return GetNumberOfPedTextureVariations(ped, id, drawable)
end

--- How many drawables each piece has, by its name.
function Catalog.counts(ped)
    local out = {}
    for name, id in pairs(Pieces.clothes) do out[name] = count(ped, 'clothes', id) end
    for name, id in pairs(Pieces.props) do out[name] = count(ped, 'props', id) end
    return out
end

--- What a piece is where nothing is worn, by its name. Arms are left out:
--- they follow the top.
function Catalog.bare(body)
    local out = {}
    for name, id in pairs(Pieces.clothes) do
        if name ~= 'arms' then out[name] = Pieces.bare(body, 'clothes', tostring(id)) end
    end
    return out
end

local gaps

--- Whether colour `t` of a drawable has no texture in the game, so that it
--- shows black and white squares (data/gaps.json).
local function gap(body, group, id, drawable, t)
    if not gaps then
        local ok, all = pcall(json.decode, LoadResourceFile(GetCurrentResourceName(), 'data/gaps.json') or '{}')
        gaps = ok and type(all) == 'table' and all or {}
        for _, pieces in pairs(gaps) do
            for _, drawables in pairs(pieces) do
                for n, list in pairs(drawables) do
                    local set = {}
                    for _, colour in ipairs(list) do set[colour] = true end
                    drawables[n] = set
                end
            end
        end
    end
    local piece = body and gaps[body] and gaps[body][('%s_%d'):format(group, id)]
    local set = piece and piece[tostring(drawable)]
    return set ~= nil and set[t] == true
end

--- The first colour of a drawable to offer, or nil when none has a texture.
--- `allowed(t)`, if given, says whether the player may wear it.
local function firstOf(ped, body, group, id, drawable, allowed)
    local function good(t)
        return (Config.colours.all or not gap(body, group, id, drawable, t)) and (not allowed or allowed(t))
    end
    if good(0) then return 0 end
    for t = 1, textures(ped, group, id, drawable) - 1 do
        if good(t) then return t end
    end
end

local refused = {}

--- The drawables the game does not put on, as a set: those of the newer
--- version of the game, which this one lists all the same.
local function never(ped, group, id, total)
    local key = ('%s:%s:%s:%s'):format(GetEntityModel(ped), group, id, total)
    if refused[key] then return refused[key] end
    local out = {}
    if group ~= 'props' then
        for n = 0, total - 1 do
            local newer = IsPedComponentVariationGen9Exclusive(ped, id, n)
            if newer and newer ~= 0 then out[n] = true end
        end
    else
        -- There is no such question for these: put each one on and look. All
        -- of it is within one frame, so nobody sees it.
        local on, colour = GetPedPropIndex(ped, id), GetPedPropTextureIndex(ped, id)
        for n = 0, total - 1 do
            ClearPedProp(ped, id)
            SetPedPropIndex(ped, id, n, 0, true)
            if GetPedPropIndex(ped, id) ~= n then out[n] = true end
        end
        ClearPedProp(ped, id)
        if on >= 0 then SetPedPropIndex(ped, id, on, colour, true) end
    end
    refused[key] = out
    return out
end

--- Whether a rule or set is about piece `name` on `body`.
local function about(entry, body, name)
    if entry.body and entry.body ~= body then return false end
    if type(entry.piece) ~= 'table' then return entry.piece == name end
    for _, p in ipairs(entry.piece) do
        if p == name then return true end
    end
    return false
end

--- The drawables of `piece` ('top', 'hat', 'hair', ...) the player can
--- pick, and the sets for it: { count, hidden, sets, first }. `first` has the
--- colour to start with where that is not 0, by drawable (text).
function Catalog.piece(ped, rules, shop, piece)
    local group, id = 'hair', HAIR
    if piece ~= 'hair' then
        group, id = Pieces.find(piece)
        id = tonumber(id)
    end
    if not group then return nil end
    local body = Pieces.body(Dress.body(ped))
    local total, hidden, mine, first = count(ped, group, id), {}, {}, {}
    for _, rule in ipairs(rules) do
        if about(rule, body, piece) then mine[#mine + 1] = rule end
    end
    local off = never(ped, group, id, total)
    for drawable = 0, total - 1 do
        local start
        if not off[drawable] then
            start = firstOf(ped, body, group, id, drawable, #mine > 0 and function(t)
                return Rules.allows(mine, body, piece, { drawable, t }, shop)
            end)
        end
        if not start then
            hidden[#hidden + 1] = drawable
        elseif start ~= 0 then
            first[tostring(drawable)] = start
        end
    end
    local sets = {}
    for _, set in ipairs(Config.sets) do
        if about(set, body, piece) then
            local list = {}
            for _, v in ipairs(set.drawables or {}) do
                for n = type(v) == 'table' and v[1] or v, type(v) == 'table' and v[2] or v do list[#list + 1] = n end
            end
            sets[#sets + 1] = { label = FSX.locale(set.label), drawables = list }
        end
    end
    return { count = total, hidden = hidden, sets = sets, first = first }
end

--- The colours of `piece` { drawable, texture } the player can pick.
function Catalog.textures(ped, rules, shop, piece, drawable)
    local group, id = 'hair', HAIR
    if piece ~= 'hair' then
        group, id = Pieces.find(piece)
        id = tonumber(id)
    end
    local out, body = {}, Pieces.body(Dress.body(ped))
    if not group then return out end
    for t = 0, textures(ped, group, id, drawable) - 1 do
        local shows = Config.colours.all or not gap(body, group, id, drawable, t)
        if shows and Rules.allows(rules, body, piece, { drawable, t }, shop) then out[#out + 1] = t end
    end
    return out
end

local pictures

local function indexOf(body)
    if not pictures then
        local ok, all = pcall(json.decode, LoadResourceFile(GetCurrentResourceName(), 'pictures/index.json') or '{}')
        pictures = ok and type(all) == 'table' and all or {}
    end
    return pictures[body] or {}
end

local empty = {}

--- Whether a drawable shows nothing on `body`, as far as its picture says.
function Catalog.empty(body, group, id, drawable)
    if not body then return false end
    local key = ('%s:%s_%s'):format(body, group, id)
    if not empty[key] then
        empty[key] = {}
        for _, n in ipairs(indexOf(body)[('%s_%s_none'):format(group, id)] or {}) do empty[key][n] = true end
    end
    return empty[key][drawable] == true
end

--- Where the pictures are: { address } with {group}, {id}, {drawable} and
--- {texture} to fill in, and `index`, which there are and which pieces show
--- nothing. That one also counts without pictures or with others.
function Catalog.pictures(body)
    if not body then return nil end
    local index, address = indexOf(body), Config.pictures.address
    if not Config.pictures.enabled then return { index = index } end
    if address ~= '' then return { address = address:gsub('{body}', body), any = true, index = index } end
    if not next(index) then return nil end
    return { address = ('../pictures/%s_{group}_{id}_{drawable}.webp'):format(body), index = index }
end
