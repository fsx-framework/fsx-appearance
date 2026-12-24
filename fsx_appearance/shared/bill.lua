-- SPDX-License-Identifier: Apache-2.0
-- What a changed look costs. A price in config.lua is one of:
--   visit    paid once when anything was changed
--   piece    paid for each changed part without a price of its own
--   <name>   the price of that part: top, hat, hair, beard, tattoo, ...
--   total    the price of everything together, instead of the others
-- Config.prices.items has prices of single clothes, which go first.
-- What a character already has and what it takes off are free. The page
-- shows this bill, and the server makes it again before it charges.

Bill = {}

--- Whether `owned` (a list of looks and outfits) has this piece.
local function has(owned, group, id, piece)
    for _, o in ipairs(owned or {}) do
        if Look.piece(o[group] and o[group][id], piece) then return true end
    end
    return false
end

--- Whether `piece` is nothing at all on `body`. One that names another pack
--- than the game's own is not, whatever its number.
function Bill.bare(body, group, id, piece)
    if piece[1] < 0 then return true end
    return piece[1] == Pieces.bare(body, group, id) and (not piece[3] or (piece[3] == '' and piece[4] == piece[1]))
end

local function wear(before, after, owned, add)
    local body = Pieces.body(after.model)
    for _, group in ipairs({ 'clothes', 'props' }) do
        for id, piece in pairs(after[group] or {}) do
            local old = before[group] and before[group][id]
            if not Bill.bare(body, group, id, piece) and not Look.piece(old, piece) and not has(owned, group, id, piece) then
                add(Pieces.name(group, id) or 'piece', piece)
            end
        end
    end
end

local function marks(before, after, add)
    local old, new = {}, {}
    for _, t in ipairs(before.tattoos or {}) do old[t[1]] = true end
    for _, t in ipairs(after.tattoos or {}) do
        new[t[1]] = true
        if not old[t[1]] then add('tattoo') end
    end
    for name in pairs(old) do
        if not new[name] then add('untattoo') end
    end
end

--- Whether an outfit in `owned` has this hair, or this overlay.
local function groomed(owned, id, value)
    for _, o in ipairs(owned or {}) do
        if id == nil and o.makeup and Look.hair(o.hair, value) then return true end
        if id and o.makeup and Look.same(o.makeup[id], value) then return true end
    end
    return false
end

local function face(before, after, owned, add)
    for _, part in ipairs({ 'parents', 'face', 'eyes' }) do
        if after[part] ~= nil and not Look.same(before[part], after[part]) then add(part) end
    end
    if after.hair and not Look.hair(before.hair, after.hair) and not groomed(owned, nil, after.hair) then add('hair', { after.hair.style, after.hair.texture }) end
    for id, o in pairs(after.overlays or {}) do
        local old = before.overlays and before.overlays[id]
        if o[1] >= 0 and not Look.same(old, o) and not groomed(owned, id, o) then add(Pieces.name('overlays', id)) end
    end
end

--- What is new in `after`, by name: a list of { name, piece? }. Arms follow
--- the top, so they are never on it.
local function list(before, after, owned)
    local out = {}
    local function add(name, piece) if name ~= 'arms' then out[#out + 1] = { name, piece } end end
    local same = before.model == after.model
    if not same then add('body') end
    -- Numbers of another body are other clothes.
    wear(same and before or {}, after, same and owned or nil, add)
    if same and Pieces.body(after.model) then
        face(before, after, owned, add)
        marks(before, after, add)
    end
    return out
end

--- The names of what is new in `after`.
function Bill.changes(before, after, owned)
    local out = {}
    for i, new in ipairs(list(before, after, owned)) do out[i] = new[1] end
    table.sort(out)
    return out
end

--- The price of a single piece from Config.prices.items, or nil. The first
--- entry that fits counts.
local function single(body, name, piece, shop)
    for _, item in ipairs(piece and Config.prices.items or {}) do
        if type(item.price) == 'number' and Rules.about(item, body, name, shop) and Rules.matches(item, piece) then return item.price end
    end
end

--- What the part `name` costs where nothing else is said, or 0.
local function usual(prices, name)
    local price = prices[name]
    if price == nil and name ~= 'untattoo' then price = prices.piece end
    return type(price) == 'number' and math.max(0, price) or 0
end

--- The total of `prices` for a changed look at the kind of shop `shop`, and
--- how many parts cost.
function Bill.total(prices, before, after, owned, shop)
    local new = list(before, after, owned)
    if #new == 0 then return 0, 0 end
    if type(prices.total) == 'number' then
        local all = math.floor(math.max(0, prices.total) + 0.5)
        return all, all > 0 and #new or 0
    end
    local sum, parts, body = 0, 0, Pieces.body(after.model)
    for _, one in ipairs(new) do
        local price = single(body, one[1], one[2], shop) or usual(prices, one[1])
        if price > 0 then sum, parts = sum + price, parts + 1 end
    end
    if type(prices.visit) == 'number' then sum = sum + prices.visit end
    return math.floor(sum + 0.5), parts
end

--- The price tags of piece `name`, for drawables below `count`: the usual
--- one, and those that differ by their drawable (text). Nil when there is
--- nothing to say. `mine` is a set of drawables that cost nothing, `first`
--- the colour that counts where it is not 0.
function Bill.tags(prices, body, name, shop, count, mine, first)
    if not prices or type(prices.total) == 'number' or name == 'arms' then return nil end
    local price, other, some = usual(prices, name), {}, false
    for n = 0, count - 1 do
        local own = single(body, name, { n, first[tostring(n)] or 0 }, shop)
        if own and own ~= price then other[tostring(n)], some = own, true end
        if mine[n] then other[tostring(n)] = -1 end
    end
    if price == 0 and not some then return nil end
    return { price = price, other = other }
end
