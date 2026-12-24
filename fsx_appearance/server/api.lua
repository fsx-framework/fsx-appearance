-- SPDX-License-Identifier: Apache-2.0
-- Commands, and what other scripts can use (docs/scripting.md). Exports that
-- read or save wait for the core: call them from a thread.

local function need(src)
    local rec, code = Store.open(src)
    if not rec then error('the character of this player is not ready: ' .. tostring(code), 0) end
    return rec
end

--- The creation, as config.lua sets it up.
function Visit.creation(again)
    local tabs = {}
    for _, tab in ipairs(Config.creation.tabs) do
        if tab ~= 'clothes' or Config.creation.clothes then tabs[#tabs + 1] = tab else tabs[#tabs + 1] = 'starters' end
    end
    return { kind = 'creation', tabs = tabs, again = again }
end

--- Open the editor of player `src` for visit `v`.
local function show(src, v)
    local data, code = Visit.begin(src, v)
    if not data then
        FSXBase.tell(src, code)
        return false, code
    end
    FSXBase.send(src, 'open', data)
    return true
end

--- The saved look of player `src`, or nil when the character has none.
exports('getPlayerAppearance', function(src)
    return Look.copy(need(src).look)
end)

--- The saved look of player `src` in the clothes of `worn`, which came from
--- its game: only clothes the character has or was given are taken. With
--- `kept`, `worn` is what this export returned when the character was
--- played last, and all of it is. Nil without a saved look.
exports('getWornAppearance', function(src, worn, kept)
    local rec = need(src)
    local look = rec.look
    if not look or type(worn) ~= 'table' or worn.model ~= look.model then return Look.copy(look) end
    if kept ~= true then return Outfits.worn(rec, worn, Visit.handed(src)) end
    Visit.hand(src, Look.wear(worn, look.model))
    return Look.dressed(look, worn)
end)

--- Save and put on a look. True, or false and a code.
exports('setPlayerAppearance', function(src, look)
    local rec, clean = need(src), Look.clean(look, Marks.known)
    if not clean then return false, 'BAD_LOOK' end
    local ok, code = Ops.alone(rec, function() return Store.look(rec, clean) end)
    if not ok then return false, code end
    if not Visit.required(src) then FSXBase.send(src, 'wear', { look = clean }) end
    return true
end)

--- Let player `src` make a look: for a new character, or with `again` for
--- one that has a look already.
exports('openCreation', function(src, again)
    return show(src, Visit.creation(again == true))
end)

--- Which bodies a new character of player `src` may have, until it is closed:
--- 'all', a list of ped names, or nil for what config.lua says.
exports('limitBodies', function(src, models)
    Gate.limit(src, models)
    return true
end)

--- Open the editor anywhere: `options = { tabs, prices?, label?, shop? }`.
exports('openEditor', function(src, options)
    options = type(options) == 'table' and options or {}
    local tabs = {}
    for _, tab in ipairs(type(options.tabs) == 'table' and options.tabs or {}) do
        for _, known in ipairs(Visit.ALL) do
            if tab == known then tabs[#tabs + 1] = tab end
        end
    end
    if #tabs == 0 then return false, 'INVALID_ARGUMENT' end
    local prices = type(options.prices) == 'table' and options.prices or nil
    return show(src, {
        kind = 'shop', tabs = tabs, prices = Config.prices.enabled and prices or nil,
        shop = type(options.shop) == 'string' and options.shop or nil, label = type(options.label) == 'string' and options.label or nil,
    })
end)

--- Open the saved outfits, as in a wardrobe.
exports('openWardrobe', function(src, label)
    return show(src, { kind = 'wardrobe', tabs = { 'outfits' }, label = type(label) == 'string' and label or nil })
end)

--- Open the work outfits of `group`; from grade `boss` on they can be
--- changed.
exports('openUniforms', function(src, group, boss)
    local data, code = Visit.locker(src, tostring(group), math.tointeger(tonumber(boss)))
    if not data then
        FSXBase.tell(src, code)
        return false, code
    end
    FSXBase.send(src, 'open', data)
    return true
end)

--- Make player `src` wear `clothes` ({ top = { drawable, texture }, ... } or
--- the clothes and props of a look) until it is called with nil. Nothing is
--- saved, and shops stay closed meanwhile.
exports('setRequiredClothes', function(src, clothes)
    local rec = need(src)
    if clothes == nil then
        Visit.require(src, nil)
        FSXBase.send(src, 'wear', { look = rec.look })
        return true
    end
    if type(clothes) ~= 'table' or not rec.look then return false, 'INVALID_ARGUMENT' end
    local wear = (clothes.clothes or clothes.props) and Look.wear(clothes, rec.look.model) or Outfits.wear(clothes)
    Visit.require(src, wear)
    Visit.close(src)
    FSXBase.send(src, 'wear', { look = Look.dressed(rec.look, wear), close = true })
    return true
end)

--- The saved outfits of player `src`: { n, name, clothes, props }.
exports('getOutfits', function(src) return Outfits.list(need(src)) end)

--- Give player `src` an outfit: `clothes` as in setRequiredClothes.
exports('addOutfit', function(src, name, clothes)
    local rec = need(src)
    local label = Outfits.name(name)
    if not label or type(clothes) ~= 'table' or not rec.look then return false, 'INVALID_ARGUMENT' end
    local wear = (clothes.clothes or clothes.props) and Look.wear(clothes, rec.look.model) or Outfits.wear(clothes)
    wear.name, wear.body = label, Pieces.body(rec.look.model) or rec.look.model
    local ok, code = Ops.alone(rec, function() return Outfits.add(rec, wear) end)
    return ok == true, code
end)

-- ------------------------------------------------------------ commands

if Config.commands.staff ~= '' then
    local aliases = {}
    for _, name in ipairs(Config.commands.staffAliases or {}) do
        if name ~= Config.commands.staff then aliases[#aliases + 1] = name end
    end
    FSX.command(Config.commands.staff, function(ctx)
        local to = ctx.args and ctx.args.player and ctx.args.player.source or ctx.source
        local ok, code = show(to, { kind = 'staff', tabs = Visit.ALL, boss = to == ctx.source })
        if not ok and to ~= ctx.source then FSXBase.tell(ctx.source, code) end
    end, { ace = true, aliases = aliases, help = FSXBase.text('command.staff'), args = { { name = 'player', type = 'player', optional = true } } })
end

local cooldown = FSXKit.cooldowns(GetGameTimer)

if Config.commands.reload ~= '' then
    FSX.command(Config.commands.reload, function(ctx)
        local src = ctx.source
        if cooldown.left(src) > 0 then return FSXBase.tell(src, 'WAIT') end
        local rec = Store.open(src)
        if not rec or not rec.look then return FSXBase.tell(src, 'NO_LOOK') end
        if Visit.open[src] then return end
        cooldown.start(src, Config.reload.wait * 1000)
        local wear = Visit.required(src)
        FSXBase.send(src, 'wear', { look = wear and Look.dressed(rec.look, wear) or rec.look, reload = true })
    end, { help = FSXBase.text('command.reload') })
end

AddEventHandler('playerDropped', function() cooldown.clear(source) end)
