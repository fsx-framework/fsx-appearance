-- SPDX-License-Identifier: Apache-2.0
-- What the game knows about its clothes: which pieces are the same one worn
-- another way (a jacket open, a visor up, a cap turned round, trousers over
-- the boots), and which arms belong to a top.

Styles = {}

local ARMS = 3
local FIRST_GLOVES = 16 -- the arms before this one are bare
local PROP_COUNT, PROP_VARIANT = 0xD40AAC51E8E4C663, 0xD81B7F27BC773E66 -- natives without a name in Lua

local function whole(hash) return hash and math.tointeger(hash) and hash & 0xffffffff or 0 end

--- The questions to the game for clothes and for props.
local ASK = {
    clothes = {
        count = GetNumberOfPedDrawableVariations, colours = GetNumberOfPedTextureVariations, hash = GetHashNameForComponent,
        others = GetShopPedApparelVariantComponentCount, other = GetVariantComponent,
    },
    props = {
        count = GetNumberOfPedPropDrawableVariations, colours = GetNumberOfPedPropTextureVariations, hash = GetHashNameForProp,
        others = function(hash) return Citizen.InvokeNative(PROP_COUNT, hash, Citizen.ResultAsInteger()) end,
        other = function(hash, i)
            return Citizen.InvokeNative(PROP_VARIANT, hash, i, Citizen.PointerValueInt(), Citizen.PointerValueInt(), Citizen.PointerValueInt())
        end,
    },
}

--- The piece with the name `wanted`. Its other ways to be worn mostly have
--- the same colour number and stand beside it, so those are looked at first.
local function find(ped, ask, id, wanted, piece)
    local total = ask.count(ped, id)
    for away = 1, total do
        for _, n in ipairs({ piece[1] + away, piece[1] - away }) do
            if n >= 0 and n < total and whole(ask.hash(ped, id, n, piece[2])) == wanted then return { n, piece[2] } end
        end
    end
    for n = 0, total - 1 do
        for t = 0, ask.colours(ped, id, n) - 1 do
            if whole(ask.hash(ped, id, n, t)) == wanted then return { n, t } end
        end
    end
end

local known = {} -- [model:group:id:drawable:texture] = pieces

--- The other ways to wear `piece` { drawable, texture }: a list of pieces.
function Styles.of(ped, group, id, piece)
    if piece[1] < 0 then return {} end
    local key = ('%s:%s:%s:%s:%s'):format(GetEntityModel(ped), group, id, piece[1], piece[2])
    if known[key] then return known[key] end
    local ask, out = ASK[group], {}
    local hash = ask.hash(ped, id, piece[1], piece[2])
    if whole(hash) ~= 0 then
        for i = 0, (ask.others(hash) or 0) - 1 do
            local name, _, kind = ask.other(hash, i)
            local other = kind == id and whole(name) ~= 0 and find(ped, ask, id, whole(name), piece)
            if other and other[1] ~= piece[1] then out[#out + 1] = other end
        end
    end
    known[key] = out
    return out
end

local bare = {} -- [model] = the arms without gloves, as a set

--- Whether arms number `drawable` wear gloves: no top of the game comes
--- with them.
function Styles.gloved(ped, drawable)
    if drawable < FIRST_GLOVES then return false end
    local model = GetEntityModel(ped)
    if not bare[model] then
        local set = {}
        for top = 0, GetNumberOfPedDrawableVariations(ped, 11) - 1 do
            local arms = Dress.sleeves(ped, top, 0)
            if arms then set[arms[1]] = true end
        end
        bare[model] = set
    end
    return not bare[model][drawable]
end

--- The number of the arms.
Styles.ARMS = ARMS
