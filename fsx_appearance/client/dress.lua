-- SPDX-License-Identifier: Apache-2.0
-- Puts a look on a ped and reads it back, as shared/look.lua describes it.

Dress = {}

local HAIR = 2 -- the component of the hair
local TINTS = { [1] = 1, [2] = 1, [10] = 1, [4] = 2, [5] = 2, [8] = 2 } -- overlays with a colour: 1 hair, 2 make-up
local CLOTHES = { 1, 3, 4, 5, 6, 7, 8, 9, 10, 11 }
local ALL = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 }
local PROPS = { 0, 1, 2, 6, 7 }
local EXTRAS = { 1, 5, 7, 9, 10 } -- clothes a body can go without: mask, bag, neck, vest, decals

--- The name of the ped's model when it is one of the two bodies, else nil.
local function bodyOf(ped)
    local hash = GetEntityModel(ped)
    if hash == GetHashKey(Pieces.male) then return Pieces.male end
    if hash == GetHashKey(Pieces.female) then return Pieces.female end
end
Dress.body = bodyOf

local names -- [hash] = name of data/peds.json

local function nameOf(hash)
    if not names then
        names = {}
        for _, name in ipairs(Dress.peds()) do names[GetHashKey(name)] = name end
    end
    return names[hash]
end

--- The names of the other bodies.
function Dress.peds()
    local ok, all = pcall(json.decode, LoadResourceFile(GetCurrentResourceName(), 'data/peds.json') or '[]')
    return ok and type(all) == 'table' and all or {}
end

local function wear(ped, look)
    -- What a look does not name comes off, or it would stay from the last one.
    for _, id in ipairs(Pieces.body(look.model) and EXTRAS or {}) do
        if not look.clothes[tostring(id)] then SetPedComponentVariation(ped, id, 0, 0, 0) end
    end
    for id, piece in pairs(look.clothes) do
        SetPedComponentVariation(ped, tonumber(id), math.max(0, piece[1]), piece[2], 0)
    end
    for _, id in ipairs(PROPS) do
        local piece = look.props[tostring(id)]
        if piece and piece[1] >= 0 then
            SetPedPropIndex(ped, id, piece[1], piece[2], true)
        else
            ClearPedProp(ped, id)
        end
    end
end

--- Tattoos and the fade of the hair: they are painted on the skin together.
function Dress.marks(ped, look)
    local body = Pieces.body(look.model)
    if not body then return end
    ClearPedDecorations(ped)
    local pack, name = Marks.fade(body, look.hair.style, look.hair.fade)
    if pack then AddPedDecorationFromHashes(ped, GetHashKey(pack), GetHashKey(name)) end
    for _, mine in ipairs(look.tattoos or {}) do
        local t = Marks.tattoo(mine[1])
        if t and t[body] ~= '' then
            local pack_, name_ = GetHashKey(t.pack), GetHashKey(t[body])
            -- Painted over itself it gets darker.
            for _ = 1, mine[2] do AddPedDecorationFromHashes(ped, pack_, name_) end
        end
    end
end

local function head(ped, look)
    local p = look.parents
    local mother, father, third = p.skinMother or p.mother, p.skinFather or p.father, p.third or 0
    SetPedHeadBlendData(ped, p.mother, p.father, third, mother, father, third,
        p.shape / 100, p.skin / 100, (p.thirdMix or 0) / 100, false)
    for i, v in ipairs(look.face) do SetPedFaceFeature(ped, i - 1, v / 100) end
    SetPedComponentVariation(ped, HAIR, look.hair.style, look.hair.texture, 0)
    SetPedHairColor(ped, look.hair.colour, look.hair.highlight)
    SetPedEyeColor(ped, look.eyes)
    for id = 0, 11 do
        local o = look.overlays[tostring(id)]
        if o then
            SetPedHeadOverlay(ped, id, o[1] < 0 and 255 or o[1], o[2] / 100)
            if TINTS[id] then SetPedHeadOverlayColor(ped, id, TINTS[id], o[3], o[4]) end
        end
    end
end

--- Put a clean look on `ped`, which has its model. `old` is what it wears
--- already: only what changed is set.
function Dress.put(ped, look, old)
    if Pieces.body(look.model) then
        local same = old and old.model == look.model
        if not (same and Look.same(old.parents, look.parents) and Look.same(old.face, look.face) and Look.same(old.hair, look.hair)
            and Look.same(old.overlays, look.overlays) and old.eyes == look.eyes) then
            head(ped, look)
        end
        if not (same and Look.same(old.tattoos, look.tattoos) and Look.same(old.hair, look.hair)) then Dress.marks(ped, look) end
    end
    if not (old and Look.same(old.clothes, look.clothes) and Look.same(old.props, look.props)) then wear(ped, look) end
    if ped == PlayerPedId() then
        Layer.forget(look)
        Wheel.hats(ped)
    end
end

--- Put a saved or foreign look on any ped with the right model. One that
--- says nothing of the head, as from Dress.read, leaves the head as it is.
--- False when it is none.
function Dress.apply(ped, look)
    local clean = Look.clean(look, Marks.known)
    if not clean then return false end
    clean = Packs.resolve(ped, clean)
    local old
    if look.parents == nil and clean.parents then
        old = { model = clean.model }
        for _, part in ipairs({ 'parents', 'face', 'hair', 'eyes', 'overlays', 'tattoos' }) do old[part] = clean[part] end
    end
    Dress.put(ped, clean, old)
    return true
end

--- Give the player the body of `model`. The new ped, or nil. `still()` says
--- after the wait whether it is wanted yet.
function Dress.become(model, still)
    if GetEntityModel(PlayerPedId()) == GetHashKey(model) then return PlayerPedId() end
    local hash = Load.model(model)
    if not hash or still and not still() then return nil end
    local ped = PlayerPedId()
    local health, armour = GetEntityHealth(ped), GetPedArmour(ped)
    SetPlayerModel(PlayerId(), hash)
    SetModelAsNoLongerNeeded(hash)
    ped = PlayerPedId()
    SetPedDefaultComponentVariation(ped)
    SetEntityHealth(ped, math.min(GetEntityMaxHealth(ped), health))
    SetPedArmour(ped, armour)
    return ped
end

--- Put a look on the player, with its body. Whether it worked.
function Dress.player(look)
    local clean, before = Look.clean(look, Marks.known), GetEntityModel(PlayerPedId())
    local ped = clean and Dress.become(clean.model)
    if not ped then return false end
    -- A new body has no head of its own yet.
    return Dress.apply(ped, GetEntityModel(ped) == before and look or clean)
end

--- What `ped` wears now: { model, clothes, props }, or nil for a body this
--- package does not know. What the player took off for a while counts as worn.
function Dress.read(ped)
    local model = bodyOf(ped)
    local ids = model and CLOTHES or ALL
    model = model or nameOf(GetEntityModel(ped))
    if not model then return nil end
    local out = { model = model, clothes = {}, props = {} }
    for _, id in ipairs(ids) do
        out.clothes[tostring(id)] = { GetPedDrawableVariation(ped, id), GetPedTextureVariation(ped, id) }
    end
    for _, id in ipairs(PROPS) do
        local drawable = GetPedPropIndex(ped, id)
        out.props[tostring(id)] = { drawable, math.max(0, GetPedPropTextureIndex(ped, id)) }
    end
    return Packs.name(ped, ped == PlayerPedId() and Layer.whole(out) or out)
end

--- The look a new character starts with.
function Dress.first(model, clothes)
    local female = model == Pieces.female
    return Look.clean({
        model = model, parents = { mother = 21, father = 0, shape = female and 30 or 70, skin = 50 },
        hair = { style = female and 4 or 2, colour = 3, highlight = 3 }, overlays = { ['2'] = { 0, 100, 3 } },
        clothes = clothes and clothes.clothes or {}, props = clothes and clothes.props or {},
    })
end

-- ------------------------------------------------------------ arms

local fits = {} -- [model] = { [hash] = { drawable, texture } } of the arms
local NONE = GetHashKey('0')

local function armsBy(ped, wanted)
    local model = GetEntityModel(ped)
    if not fits[model] then
        fits[model] = {}
        for drawable = 0, GetNumberOfPedDrawableVariations(ped, 3) - 1 do
            for texture = 0, GetNumberOfPedTextureVariations(ped, 3, drawable) - 1 do
                local hash = GetHashNameForComponent(ped, 3, drawable, texture) & 0xffffffff
                if hash ~= 0 and not fits[model][hash] then fits[model][hash] = { drawable, texture } end
            end
        end
    end
    return fits[model][wanted & 0xffffffff]
end

--- The arms that belong to a top, from config.lua or from the game, or nil
--- when neither knows any.
function Dress.sleeves(ped, drawable, texture)
    local body = Pieces.body(bodyOf(ped))
    local own = body and Config.fit.arms[body] and Config.fit.arms[body][drawable]
    if own then return type(own) == 'table' and { own[1], own[2] or 0 } or { own, 0 } end
    local top = GetHashNameForComponent(ped, 11, drawable, texture)
    if top == 0 then
        local first = Pieces.sleeves(body, drawable)
        return first and { first, 0 }
    end
    for i = 0, GetShopPedApparelForcedComponentCount(top) - 1 do
        local name, number, kind = GetForcedComponent(top, i)
        if kind == 3 then
            -- The game's own arms by number, those of an update by name.
            if name == 0 or name & 0xffffffff == NONE & 0xffffffff then return { number, 0 } end
            return armsBy(ped, name)
        end
    end
end

--- The same for the editor, where the owner can turn it off.
function Dress.arms(ped, drawable, texture)
    return Config.fit.enabled and Dress.sleeves(ped, drawable, texture) or nil
end
