-- SPDX-License-Identifier: Apache-2.0
-- Clothes that only some players can wear (Config.rules). The server picks
-- the rules that bind a player and checks every save with them. The client
-- gets the same list, so the editor does not offer those clothes.
--
-- A rule hides its drawables (all without a list), or with `textures`
-- only those colours of them. With `only` it is the other way round:
-- nothing else of that piece is offered.

Rules = {}

--- Whether `n` is in `list`: numbers and { first, last } ranges.
local function has(list, n)
    for _, v in ipairs(list or {}) do
        if v == n then return true end
        if type(v) == 'table' and n >= v[1] and n <= v[2] then return true end
    end
    return false
end
Rules.has = has

--- Whether an entry of config.lua is about this piece on this body at this
--- shop.
local function about(rule, body, name, shop)
    if rule.body and rule.body ~= body then return false end
    if rule.shop and rule.shop ~= shop then return false end
    if type(rule.piece) == 'table' then
        for _, p in ipairs(rule.piece) do
            if p == name then return true end
        end
        return false
    end
    return rule.piece == name
end
Rules.about = about

local function matches(rule, piece)
    return (not rule.drawables or has(rule.drawables, piece[1])) and (not rule.textures or has(rule.textures, piece[2] or 0))
end
Rules.matches = matches

--- Whether a player bound by `rules` may wear `piece` ({ drawable,
--- texture }) as `name` on `body`, at the kind of shop
--- `shop`.
function Rules.allows(rules, body, name, piece, shop)
    if piece[1] < 0 then return true end
    local limited, listed = false, false
    for _, rule in ipairs(rules) do
        if about(rule, body, name, shop) then
            if rule.only then
                limited = true
                listed = listed or matches(rule, piece)
            elseif matches(rule, piece) then
                return false
            end
        end
    end
    return not limited or listed
end

local function bound(rules, body, name, shop)
    for _, rule in ipairs(rules) do
        if about(rule, body, name, shop) then return true end
    end
    return false
end

--- `after` as it is billed and saved. The game shows a piece by its pack
--- and the number in it, and only the client knows which drawable that is.
--- So a piece the character has stays as it was saved, and one that a rule
--- or, with `prices`, a price of single items is about goes without its
--- pack: then the drawable that is checked is the one that shows. The client
--- makes the same before it shows the price.
function Rules.kept(rules, before, after, owned, shop, prices)
    local body, out = Pieces.body(after.model), Look.copy(after)
    local items = prices and not prices.total and Config.prices.items or {}
    local function named(name) return body and bound(rules, body, name, shop) or bound(items, body, name, shop) end
    if not before or before.model ~= after.model then before, owned = {}, {} end
    for _, group in ipairs({ 'clothes', 'props' }) do
        for id, piece in pairs(out[group] or {}) do
            local old = before[group] and before[group][id]
            if Look.piece(old, piece) then
                out[group][id] = Look.copy(old)
            elseif named(Pieces.name(group, id)) then
                out[group][id] = { piece[1], piece[2] }
            else
                for _, o in ipairs(owned or {}) do
                    local mine = o[group] and o[group][id]
                    if Look.piece(mine, piece) then out[group][id] = Look.copy(mine) end
                end
            end
        end
    end
    if not out.hair then return out end
    if before.hair and Look.hair(before.hair, out.hair) then
        out.hair = Look.copy(before.hair)
    elseif named('hair') then
        out.hair.pack, out.hair.number = nil, nil
    else
        for _, o in ipairs(owned or {}) do
            if o.makeup and Look.hair(o.hair, out.hair) then out.hair = Look.copy(o.hair) end
        end
    end
    return out
end

--- The name of the first changed piece the rules forbid, or nil.
function Rules.broken(rules, before, after, shop)
    local body = Pieces.body(after.model)
    if not body then return nil end
    if before and before.model ~= after.model then before = nil end
    for _, group in ipairs({ 'clothes', 'props' }) do
        for id, piece in pairs(after[group] or {}) do
            local old = before and before[group] and before[group][id]
            local name = Pieces.name(group, id)
            if not Look.piece(old, piece) and not Rules.allows(rules, body, name, piece, shop) then return name end
        end
    end
    local hair, old = after.hair, before and before.hair
    if hair and not Look.hair(old, hair)
        and not Rules.allows(rules, body, 'hair', { hair.style, hair.texture }, shop) then
        return 'hair'
    end
end
