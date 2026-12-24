-- SPDX-License-Identifier: Apache-2.0
-- Saved outfits: { name, body, clothes, props, hair?, makeup? }. An outfit
-- is always taken from the saved look, so nothing gets in that was not paid.

Outfits = {}

local MAKEUP = { '4', '5', '8' }
local ASK = 30000 -- ms to answer the offer of an outfit

--- A name a player typed: 1 to 32 characters, trimmed, or nil.
function Outfits.name(s)
    if type(s) ~= 'string' or #s > 200 then return nil end
    s = s:match('^%s*(.-)%s*$')
    local n = utf8.len(s)
    if not n or n < 1 or n > 32 or s:match('%c') then return nil end
    return s
end

--- `{ clothes, props }` from the names config.lua uses.
function Outfits.wear(map)
    local out = { clothes = {}, props = {} }
    for name, piece in pairs(type(map) == 'table' and map or {}) do
        local group, id = Pieces.find(name)
        if group then out[group][id] = { piece[1], piece[2] or 0 } end
    end
    return out
end

--- The outfit in `look`, called `name`.
function Outfits.of(look, name)
    local out = Look.outfit(look)
    out.name, out.body = name, Pieces.body(look.model) or look.model
    if Config.outfits.hair and look.hair then
        out.hair, out.makeup = Look.copy(look.hair), {}
        for _, id in ipairs(MAKEUP) do out.makeup[id] = Look.copy(look.overlays and look.overlays[id]) end
    end
    return out
end

--- Whether `outfit` was made for the body of `look`.
function Outfits.fits(outfit, look)
    return outfit.body == (Pieces.body(look.model) or look.model)
end

--- `look` in `outfit`.
function Outfits.put(look, outfit)
    local out = Look.dressed(look, outfit)
    if Config.outfits.hair and outfit.hair and out.hair then
        out.hair = Look.copy(outfit.hair)
        for id, o in pairs(outfit.makeup or {}) do out.overlays[id] = Look.copy(o) end
    end
    return Look.clean(out, Marks.known)
end

--- The outfits of `rec` as the page shows them, by name.
function Outfits.list(rec)
    local out = {}
    for n, o in pairs(rec.outfits) do
        out[#out + 1] = {
            n = n, name = o.name, body = o.body, clothes = o.clothes, props = o.props, hair = o.hair, makeup = o.makeup,
            fits = rec.look ~= nil and Outfits.fits(o, rec.look),
        }
    end
    table.sort(out, function(a, b) return tostring(a.name):lower() < tostring(b.name):lower() end)
    return out
end

--- What the character has: pieces it never pays again.
function Outfits.owned(rec)
    local out = { rec.look }
    for _, o in pairs(rec.outfits) do
        if rec.look and Outfits.fits(o, rec.look) then out[#out + 1] = o end
    end
    return out
end

--- The saved look of `rec` in those clothes of `worn` that it has, or that
--- one of `handed` has.
function Outfits.worn(rec, worn, handed)
    local out, mine = Look.copy(rec.look), Outfits.owned(rec)
    local body, wear = Pieces.body(out.model), Look.wear(worn, out.model)
    for _, o in ipairs(handed) do mine[#mine + 1] = o end
    for _, group in ipairs({ 'clothes', 'props' }) do
        for id, piece in pairs(wear[group]) do
            if Pieces.name(group, id) == 'arms' or Bill.bare(body, group, id, piece) then
                out[group][id] = piece
            else
                for _, o in ipairs(mine) do
                    if Look.piece(o[group] and o[group][id], piece) then out[group][id] = Look.copy(o[group][id]) end
                end
            end
        end
    end
    return out
end

local function free(rec)
    local count = 0
    for _ in pairs(rec.outfits) do count = count + 1 end
    if count >= Config.outfits.max then return nil end
    for n = 1, 60 do
        if not rec.outfits[n] then return n end
    end
end

--- Keep `outfit` for `rec`. True, or nil and a code. Inside Ops.alone.
function Outfits.add(rec, outfit)
    local n = free(rec)
    if not n then return nil, 'OUTFITS_FULL' end
    return Store.outfit(rec, n, outfit)
end

local ACT = {}

function ACT.save(rec, args)
    local name = Outfits.name(args.name)
    if not name then return nil, 'BAD_NAME' end
    if not rec.look then return nil, 'NO_LOOK' end
    return Outfits.add(rec, Outfits.of(rec.look, name))
end

local function known(fn)
    return function(rec, args)
        local n = math.type(args.n) == 'integer' and args.n
        local outfit = n and rec.outfits[n]
        if not outfit then return nil, 'NOT_FOUND' end
        return fn(rec, args, n, outfit)
    end
end

ACT.rename = known(function(rec, args, n, outfit)
    local name = Outfits.name(args.name)
    if not name then return nil, 'BAD_NAME' end
    local copy = Look.copy(outfit)
    copy.name = name
    return Store.outfit(rec, n, copy)
end)

ACT.update = known(function(rec, _, n, outfit)
    if not rec.look then return nil, 'NO_LOOK' end
    return Store.outfit(rec, n, Outfits.of(rec.look, outfit.name))
end)

ACT.delete = known(function(rec, _, n) return Store.outfit(rec, n, nil) end)

--- The other player takes the outfit.
local function accept(from, to, outfit)
    local other, code = Store.open(to)
    if not other then return nil, code end
    if not other.look or not Outfits.fits(outfit, other.look) then return nil, 'OTHER_BODY' end
    local rules = Gate.rules(to)
    local worn = Rules.kept(rules, nil, Outfits.put(other.look, outfit))
    if Rules.broken(rules, nil, worn) then return nil, 'NOT_ALLOWED' end
    local copy = Look.copy(outfit)
    for _, group in ipairs({ 'clothes', 'props' }) do
        for id in pairs(copy[group] or {}) do copy[group][id] = worn[group][id] end
    end
    if copy.hair then copy.hair = worn.hair end
    local ok, why = Ops.alone(other, function() return Outfits.add(other, copy) end)
    if not ok then return nil, why end
    FSXBase.tell(to, 'outfit_received', { name = outfit.name }, 'success')
    FSXBase.tell(from, 'outfit_shared', { name = outfit.name }, 'success')
    return true
end

ACT.share = known(function(rec, args, _, outfit)
    if not Config.outfits.share then return nil, 'NOT_ALLOWED' end
    local to = math.type(args.to) == 'integer' and args.to
    local at = to and to ~= rec.source and FSX.actor(to) and FSXBase.position(to)
    if not at or not FSXBase.near(rec.source, at, Config.outfits.distance) or GetPlayerRoutingBucket(to) ~= GetPlayerRoutingBucket(rec.source) then
        return nil, 'TOO_FAR'
    end
    local from, copy = rec.source, Look.copy(outfit)
    local asked = exports.fsx_lib:confirm(to, {
        title = FSXBase.text('share.title'), text = FSXBase.text('share.text', { id = from, name = copy.name }),
        confirmLabel = FSXBase.text('share.yes'), cancelLabel = FSXBase.text('share.no'), tone = 'accent', timeout = ASK,
    }, function(yes)
        if not yes then return FSXBase.tell(from, 'outfit_declined', nil, 'info') end
        CreateThread(function()
            local ok, code = accept(from, to, copy)
            if ok then return end
            FSXBase.tell(from, code)
            FSXBase.tell(to, code)
        end)
    end)
    if not asked then return nil, 'BUSY' end
    return true
end)

--- One change of a player's outfits. True, or nil and a code. Inside
--- Ops.alone.
function Outfits.act(rec, args)
    local fn = type(args.act) == 'string' and ACT[args.act]
    if not fn then return nil, 'INVALID_ARGUMENT' end
    return fn(rec, args)
end
