-- SPDX-License-Identifier: Apache-2.0
-- Tattoos and hair fades, from data/marks.json. Read when first needed.

Marks = {}

local all, byName

local function load_()
    if all then return end
    local ok, data = pcall(json.decode, LoadResourceFile(GetCurrentResourceName(), 'data/marks.json') or 'null')
    all = ok and type(data) == 'table' and data or { tattoos = {}, fades = {}, hair = {} }
    byName = {}
    for _, t in ipairs(all.tattoos) do
        byName[t[1]] = { name = t[1], label = t[2], zone = t[3], pack = t[4], male = t[5], female = t[6] }
    end
end

--- Tattoo `name` as { name, label, zone, pack, male, female }, or nil.
function Marks.tattoo(name)
    load_()
    return byName[name]
end

function Marks.known(name)
    return Marks.tattoo(name) ~= nil
end

--- Every tattoo of one body as { name, label, zone }.
function Marks.tattoos(body)
    load_()
    local out = {}
    for _, t in ipairs(all.tattoos) do
        if (body == 'female' and t[6] or t[5]) ~= '' then out[#out + 1] = { t[1], t[2], t[3] } end
    end
    return out
end

--- How many hair fades there are.
function Marks.fades()
    load_()
    return #all.fades
end

--- The pack and the name of a fade: number `fade`, or for -1 the one that
--- belongs to hair `style`. Nil for none.
function Marks.fade(body, style, fade)
    load_()
    if fade > 0 then
        local f = all.fades[fade]
        return f and f[2], f and (body == 'female' and f[4] or f[3])
    end
    local own = fade == -1 and all.hair[body] and all.hair[body][tostring(style)]
    if own then return own[1], own[2] end
end
