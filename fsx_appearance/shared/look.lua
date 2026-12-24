-- SPDX-License-Identifier: Apache-2.0
-- A look, as plain whole numbers. Every key of the inner tables is text:
--   model      the name of a ped model
--   parents    { mother, father, shape, skin, skinMother?, skinFather?,
--              third?, thirdMix? }: mixes in percent, the rest faces
--   face       20 numbers from -100 to 100, in the game's order
--   hair       { style, colour, highlight, texture, fade }: fade is -1 for
--              the one of the style, 0 for none, or a number of data/marks.json
--   eyes       a number
--   overlays   { ['1'] = { style, strength, colour, colour2 } }: beard, ...
--   clothes    { ['11'] = { drawable, texture } }: the game's components
--   props      { ['0'] = { drawable, texture } }: hats, glasses, ...
--   tattoos    { { name, strength } }, in the order they were made
-- A saved piece can also name its clothing pack and its number inside it:
-- { drawable, texture, pack, number }. Peds other than the two bodies have
-- model, clothes and props only. Look.clean copies what fits and leaves out
-- the rest; both sides use it.

Look = { FACE = 20, TATTOOS = 60 }

local OVERLAYS = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 }
local CLOTHES = { 1, 3, 4, 5, 6, 7, 8, 9, 10, 11 }
local ALL = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 } -- of a ped without a face
local PROPS = { 0, 1, 2, 6, 7 }

-- What each tab of the editor may change. Overlays by their number.
local SECTIONS = {
    body = { model = true },
    parents = { parents = true },
    face = { face = true, eyes = true },
    hair = { hair = true, overlays = { 1, 2, 10 } },
    makeup = { overlays = { 4, 5, 8 } },
    skin = { overlays = { 0, 3, 6, 7, 9, 11 } },
    clothes = { clothes = true, props = true },
    tattoos = { tattoos = true },
}
Look.SECTIONS = SECTIONS

local function int(v, lo, hi, default)
    if type(v) ~= 'number' or v ~= v or v < lo or v > hi then return default end
    return math.tointeger(math.floor(v + 0.5)) or default
end

local function table_(v) return type(v) == 'table' and v or {} end

--- The pack of a saved piece and the number in it, or nil.
local function pack(name, number)
    if type(name) ~= 'string' or #name > 64 or name:match('[^%w_]') then return nil end
    number = int(number, 0, 5000)
    if number then return name, number end
end

--- `{ [id] = { drawable, texture, ... } }` for the game's `ids`.
local function pieces(raw, ids)
    local out = {}
    raw = table_(raw)
    for _, id in ipairs(ids) do
        local piece = raw[tostring(id)] or raw[id]
        if type(piece) == 'table' then
            local drawable = int(piece[1], -1, 5000)
            if drawable then
                local one = { drawable, int(piece[2], 0, 200, 0) }
                if drawable >= 0 then one[3], one[4] = pack(piece[3], piece[4]) end
                out[tostring(id)] = one
            end
        end
    end
    return out
end

--- What a character wears: `{ clothes, props }`.
function Look.wear(raw, model)
    raw = table_(raw)
    local ids = Pieces.body(model or raw.model or Pieces.male) and CLOTHES or ALL
    return { clothes = pieces(raw.clothes, ids), props = pieces(raw.props, PROPS) }
end

--- The whole outfit in `look`: props it does not have are taken off with it.
function Look.outfit(look)
    local out = Look.wear(look)
    for _, id in ipairs(PROPS) do
        id = tostring(id)
        out.props[id] = out.props[id] or { -1, 0 }
    end
    return out
end

--- Whether `model` can be the name of a ped model.
function Look.named(model)
    return type(model) == 'string' and #model <= 64 and model:match('^[a-z0-9_]+$') ~= nil
end

local function parentsOf(p)
    p = table_(p)
    local out = {
        mother = int(p.mother, 0, 45, 21), father = int(p.father, 0, 45, 0),
        shape = int(p.shape, 0, 100, 50), skin = int(p.skin, 0, 100, 50),
        skinMother = int(p.skinMother, 0, 45), skinFather = int(p.skinFather, 0, 45),
    }
    local mix = int(p.thirdMix, 1, 100)
    if mix then out.third, out.thirdMix = int(p.third, 0, 45, 0), mix end
    return out
end

local function tattoosOf(list, known)
    local out, seen = {}, {}
    for _, t in ipairs(table_(list)) do
        local name = type(t) == 'table' and t[1]
        if type(name) == 'string' and #name <= 40 and not seen[name] and (not known or known(name)) then
            seen[name] = true
            out[#out + 1] = { name, int(t[2], 1, 10, 1) }
        end
        if #out >= Look.TATTOOS then break end
    end
    return out
end

--- A checked copy of a look, or nil when it is none. `known(name)` says
--- whether a tattoo exists.
function Look.clean(raw, known)
    if type(raw) ~= 'table' or not Look.named(raw.model) then return nil end
    local out = Look.wear(raw)
    out.model = raw.model
    if not Pieces.body(raw.model) then return out end
    local hair = table_(raw.hair)
    out.parents = parentsOf(raw.parents)
    out.face = {}
    for i = 1, Look.FACE do out.face[i] = int(table_(raw.face)[i], -100, 100, 0) end
    out.hair = {
        style = int(hair.style, 0, 5000, 0), colour = int(hair.colour, 0, 63, 0), highlight = int(hair.highlight, 0, 63, 0),
        texture = int(hair.texture, 0, 200, 0), fade = int(hair.fade, -1, 1000, -1),
    }
    out.hair.pack, out.hair.number = pack(hair.pack, hair.number)
    out.eyes = int(raw.eyes, 0, 31, 0)
    out.overlays = {}
    for _, id in ipairs(OVERLAYS) do
        local o = table_(raw.overlays)[tostring(id)] or table_(raw.overlays)[id]
        if type(o) == 'table' then
            local colour = int(o[3], 0, 63, 0)
            out.overlays[tostring(id)] = { int(o[1], -1, 254, -1), int(o[2], 0, 100, 100), colour, int(o[4], 0, 63, colour) }
        end
    end
    out.tattoos = tattoosOf(raw.tattoos, known)
    return out
end

--- A deep copy of plain data.
function Look.copy(v)
    if type(v) ~= 'table' then return v end
    local out = {}
    for k, x in pairs(v) do out[k] = Look.copy(x) end
    return out
end

--- Whether two values hold the same.
function Look.same(a, b)
    if type(a) ~= 'table' or type(b) ~= 'table' then return a == b end
    for k, v in pairs(a) do
        if not Look.same(v, b[k]) then return false end
    end
    for k in pairs(b) do
        if a[k] == nil then return false end
    end
    return true
end

--- Whether two pieces are the same: by pack when both name theirs, so also
--- after the numbers moved.
function Look.piece(a, b)
    if not a or not b or (a[2] or 0) ~= (b[2] or 0) then return false end
    if a[3] and b[3] then return a[3] == b[3] and a[4] == b[4] end
    return a[1] == b[1]
end

--- The same for two heads of hair.
function Look.hair(a, b)
    if not a or not b then return a == b end
    for _, k in ipairs({ 'colour', 'highlight', 'fade' }) do
        if a[k] ~= b[k] then return false end
    end
    return Look.piece({ a.style, a.texture, a.pack, a.number }, { b.style, b.texture, b.pack, b.number })
end

--- `saved` with only those parts of `sent` that the `tabs` (a set) may
--- change, or nil when the model does not fit. Both are clean.
function Look.merge(saved, sent, tabs)
    if tabs.body and sent.model ~= saved.model then return Look.copy(sent) end
    if sent.model ~= saved.model then return nil end
    local out = Look.copy(saved)
    for tab in pairs(tabs) do
        for part, what in pairs(SECTIONS[tab] or {}) do
            if what == true then
                out[part] = Look.copy(sent[part])
            else
                out.overlays = out.overlays or {}
                for _, id in ipairs(what) do out.overlays[tostring(id)] = Look.copy(table_(sent.overlays)[tostring(id)]) end
            end
        end
    end
    return out
end

--- `look` in the clothes of `worn`: `{ clothes, props }`.
function Look.dressed(look, worn)
    local out, wear = Look.copy(look), Look.wear(worn, look.model)
    for id, piece in pairs(wear.clothes) do out.clothes[id] = piece end
    for id, piece in pairs(wear.props) do out.props[id] = piece end
    return out
end
