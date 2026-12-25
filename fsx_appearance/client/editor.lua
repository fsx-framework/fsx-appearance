-- SPDX-License-Identifier: Apache-2.0
-- The editor: it opens for a visit the server allowed, puts every change of
-- the page on the player's ped, and sends the finished look to the server.

Editor = {}

local EVENT = GetCurrentResourceName() .. ':'
local PORTRAITS = 'char_creator_portraits' -- the game's pictures of the parents
local E -- { visit, look, before, shown, worn, options }
local opening -- the visit that waits for its body to load
local closing = false

--- Whether the editor is open.
function Editor.isOpen() return E ~= nil end

--- Whether it is open, about to open, or has the screen and the camera
--- still.
function Editor.busy() return E ~= nil or opening ~= nil or closing end

local function show()
    local shown = Stand.shown(E.look)
    Dress.put(PlayerPedId(), shown, E.shown)
    E.shown = Look.copy(shown)
end

--- The look without the packs: they are named again when it is saved.
local function plain(look)
    for _, group in ipairs({ 'clothes', 'props' }) do
        for id, piece in pairs(look[group] or {}) do look[group][id] = { piece[1], piece[2] } end
    end
    if look.hair then look.hair.pack, look.hair.number = nil, nil end
    return look
end

local function named(look)
    return Packs.name(PlayerPedId(), Look.copy(look))
end

--- `look` with only the parts this visit can change, as the server takes it.
local function limited(look)
    if E.visit.kind == 'creation' or not E.before then return look end
    local tabs = {}
    for _, tab in ipairs(E.visit.tabs) do tabs[tab] = true end
    -- An outfit is clothes, and can bring its hair and make-up along.
    if tabs.outfits or tabs.uniforms then tabs.clothes = true end
    if tabs.outfits and look.hair and not tabs.hair then
        for _, o in ipairs(E.owned) do
            if o.makeup and Look.hair(o.hair, look.hair) then tabs.hair, tabs.makeup = true, true end
        end
    end
    local out = Look.merge(E.before, look, tabs)
    return out and plain(Packs.resolve(PlayerPedId(), out)) or look
end

--- What the look costs now, and how many parts of it cost.
local function bill()
    if not E.visit.prices or not E.before then return 0, 0 end
    local look = Rules.kept(E.visit.rules or {}, E.before, named(E.look), E.owned, E.visit.shop, E.visit.prices)
    return Bill.total(E.visit.prices, E.before, look, E.owned, E.visit.shop)
end

--- What the page needs to know about the body.
local function bodyData()
    local ped = PlayerPedId()
    local body = Pieces.body(E.look.model)
    return {
        look = E.look, body = body or false, overlays = Catalog.overlays(), colours = Catalog.colours(), fades = Marks.fades(),
        pictures = Catalog.pictures(body), hairs = GetNumberOfPedDrawableVariations(ped, 2),
        counts = Catalog.counts(ped), bare = Catalog.bare(body), ids = { clothes = Pieces.clothes, props = Pieces.props },
    }
end

--- What the character owns: its look and the outfits that fit.
local function owned(data)
    local out = { data.look }
    for _, o in ipairs(data.outfits or {}) do
        if o.fits then out[#out + 1] = o end
    end
    return out
end

--- Outfits as pieces of this server, for the page.
local function outfits(list)
    local ped, out = PlayerPedId(), {}
    for i, o in ipairs(list or {}) do
        out[i] = o.fits == false and { n = o.n, name = o.name, fits = false } or plain(Packs.resolve(ped, Look.copy(o)))
    end
    return out
end

local function starters(all, model)
    return outfits(all and all[Pieces.body(model) or ''])
end

--- The look a ped of `model` starts with.
local function fresh(ped, model, all)
    local body = Pieces.body(model)
    if not body then return Look.clean(Dress.read(ped) or { model = model }) end
    local start = all and all[body]
    return Dress.first(model, start and start[1])
end

--- The body to begin with: the wanted one, or the first a new character may
--- have.
local function begin(data, wanted)
    if data.kind ~= 'creation' or not data.bodies or data.peds == 'all' then return wanted end
    local all = {}
    for _, list in ipairs({ data.bodies, data.peds or {} }) do
        for _, name in ipairs(list) do all[#all + 1] = name end
    end
    for _, name in ipairs(all) do
        if name == wanted then return wanted end
    end
    return all[1] or wanted
end

--- While it is open: it ends for who dies, by a script for example.
local function alive()
    local mine = E
    while E == mine do
        if IsEntityDead(PlayerPedId()) then return Editor.leave() end
        Wait(500)
    end
end

--- Open the editor for `data` of the server. `options` = { name?, model?,
--- sky?, back?, heading?, scene? } come from the character script. Returns
--- whether it opened. In a thread.
function Editor.open(data, options)
    options = options or {}
    if E then Editor.close() end
    Wheel.close()
    local ped = PlayerPedId()
    if IsEntityDead(ped) or (IsPedInAnyVehicle(ped, false) and not options.scene) then
        TriggerServerEvent(EVENT .. 'close', data.visit)
        FSXBase.toast(FSXKit.text('notice.NOT_NOW'), 'error')
        return false
    end
    local worn = not options.scene and Dress.read(ped) or nil
    local saved = data.look and Look.clean(data.look, Marks.known)
    local model = saved and saved.model or begin(data, options.model or worn and Pieces.body(worn.model) and worn.model or Pieces.male)
    opening = data
    RequestStreamedTextureDict(PORTRAITS, false) -- now: the game reads it while the body loads
    ped = Dress.become(model, function() return opening == data end)
    local mine = opening == data
    if mine then opening = nil end
    local look = mine and ped and (saved or fresh(ped, model, data.starters))
    if not look then
        if not opening then SetStreamedTextureDictAsNoLongerNeeded(PORTRAITS) end
        TriggerServerEvent(EVENT .. 'close', data.visit)
        return false
    end
    E = { visit = data, look = plain(Packs.resolve(ped, look)), worn = worn, options = options, owned = owned(data) }
    -- The bill compares with what is saved, by pack.
    E.before = data.look and Look.clean(data.look, Marks.known) or nil
    local heading = Camera.start(GetEntityCoords(ped), options.heading or GetEntityHeading(ped), options.sky, options.scene == true)
    Stand.hold(heading)
    show()
    local out = bodyData()
    out.kind, out.tabs, out.label, out.boss = data.kind, data.tabs, data.label, data.boss
    out.name, out.back = options.name, options.back == true or data.kind ~= 'creation' or data.look ~= nil
    out.priced = data.prices ~= nil
    out.outfits, out.uniforms, out.starters = outfits(data.outfits), outfits(data.uniforms), starters(data.starters, look.model)
    out.share, out.groomed = Config.outfits.share, Config.outfits.hair
    out.bodies, out.peds = data.bodies, data.peds == 'all' and Dress.peds() or data.peds
    Page.show('open', out)
    Load.bright()
    TriggerEvent(EVENT .. 'opened', data.kind)
    if not options.scene then CreateThread(alive) end
    return true
end

--- End the editor. `keep` is the look that stays on, nil puts back what was
--- worn before. Whether there was one.
function Editor.close(keep)
    if opening then
        opening = nil
        return true
    end
    if not E then return false end
    local old = E
    E, closing = nil, true
    Page.close()
    SetStreamedTextureDictAsNoLongerNeeded(PORTRAITS)
    if old.options.scene then
        -- The character script goes on from here, behind a dark screen.
        Load.dark()
        Camera.stop()
        Stand.free(true)
    else
        Camera.stop()
        if keep then
            Dress.player(keep)
        elseif old.before then
            Dress.player(old.worn and old.worn.model == old.before.model and Look.dressed(old.before, old.worn) or old.before)
        elseif old.worn then
            Dress.player(old.worn)
        end
        Stand.free()
    end
    closing = false
    TriggerEvent(EVENT .. 'closed', old.visit.kind, keep ~= nil)
    if keep then TriggerEvent(EVENT .. 'changed') end
    return true
end

--- End it without saving, and tell the server.
function Editor.leave()
    local visit = E and E.visit or opening
    if not visit then return end
    TriggerServerEvent(EVENT .. 'close', visit.visit)
    Editor.close()
end

--- The character has another look now, which goes on when the editor ends.
function Editor.saved(look)
    if not E then return end
    E.before, E.worn, E.visit.look = Look.clean(look, Marks.known), nil, look
    E.owned = owned(E.visit)
    local total, parts = bill()
    Page.send('bill', { total = total, parts = parts })
end

--- End it at once, without waiting: this package stops, or the character is
--- gone. Returns the look to put back, if any.
function Editor.stop()
    opening = nil
    if not E then return nil end
    local old = E
    E, closing = nil, false
    Camera.stop()
    Stand.free(old.options.scene)
    Page.close()
    SetStreamedTextureDictAsNoLongerNeeded(PORTRAITS)
    TriggerEvent(EVENT .. 'closed', old.visit.kind, false)
    return not old.options.scene and (old.before or old.worn) or nil
end

-- ------------------------------------------------------------ the page

--- Answer request `name` of the page while the editor is open. `fn(data)`
--- runs in a thread and returns the answer.
local function on(name, fn)
    RegisterNUICallback(name, function(data, cb)
        if not E or type(data) ~= 'table' then return cb({ ok = false }) end
        CreateThread(function()
            local mine = E
            local ok, out = pcall(fn, data)
            if not ok then print('[fsx_appearance] ' .. tostring(out)) end
            out = ok and type(out) == 'table' and out or { ok = false }
            if out.ok == nil then out.ok = E == mine or out.done == true end
            cb(out)
        end)
    end)
end

on('dress', function(data)
    local look = Look.clean(data.look, Marks.known)
    if not look or look.model ~= E.look.model then return nil end
    if data.peek then
        Dress.put(PlayerPedId(), Stand.shown(look), E.shown)
        E.shown = Look.copy(Stand.shown(look))
        return {}
    end
    local out = {}
    local top = look.clothes['11']
    if data.fit and top then
        local body = Pieces.body(look.model)
        local none = body and top[1] == Pieces.bare(body, 'clothes', '11')
        local arms = none and { Pieces.bare(body, 'clothes', '3'), 0 } or Dress.arms(PlayerPedId(), top[1], top[2])
        if arms then look.clothes['3'], out.arms = arms, arms end
    end
    E.look = limited(plain(look))
    show()
    out.total, out.parts = bill()
    return out
end)

--- The drawables of piece `name` the character has in the colour they start
--- with, which `first` says where it is not 0.
local function mine(ped, name, first)
    local out, group, id = {}, Pieces.find(name)
    if E.look.model ~= E.before.model then return out end
    for _, o in ipairs(E.owned) do
        local look = Packs.resolve(ped, Look.copy(o))
        local piece = group and look[group] and look[group][id] or name == 'hair' and look.hair and { look.hair.style, look.hair.texture }
        if piece and (piece[2] or 0) == (first[tostring(piece[1])] or 0) then out[piece[1]] = true end
    end
    return out
end

on('piece', function(data)
    local ped, body = PlayerPedId(), Pieces.body(E.look.model)
    local out = Catalog.piece(ped, E.visit.rules or {}, E.visit.shop, data.piece)
    if out and E.visit.prices and E.before then
        out.tags = Bill.tags(E.visit.prices, body, data.piece, E.visit.shop, out.count, mine(ped, data.piece, out.first), out.first)
    end
    return out
end)

on('textures', function(data)
    local drawable = math.tointeger(tonumber(data.drawable))
    return drawable and { textures = Catalog.textures(PlayerPedId(), E.visit.rules or {}, E.visit.shop, data.piece, drawable) }
end)

on('tattoos', function()
    return { tattoos = Marks.tattoos(Pieces.body(E.look.model)) }
end)

-- Another body.
on('body', function(data)
    local model = tostring(data.model)
    if not Look.named(model) then return nil end
    local mine = E
    local ped = Dress.become(model, function() return E == mine end)
    if not ped or E ~= mine then return nil end
    local saved = E.before and E.before.model == model and Look.copy(E.before)
    local look = saved or fresh(ped, model, E.visit.starters)
    E.look, E.shown = plain(Packs.resolve(ped, look)), nil
    Stand.renew()
    show()
    local out = bodyData()
    out.starters = starters(E.visit.starters, model)
    out.total, out.parts = bill()
    return out
end)

local function number(v, most)
    v = tonumber(v)
    return v and v == v and math.max(-most, math.min(most, v)) + 0.0 or 0.0
end

on('view', function(data)
    Camera.view(tostring(data.name))
    if data.back ~= nil then Stand.face(data.back == true) end
    return {}
end)

on('turn', function(data)
    Stand.turn(number(data.degrees, 180))
    Camera.move(number(data.steps, 1), number(data.tilt, 45))
    return {}
end)

on('pose', function(data)
    Stand.pose(tostring(data.name))
    return {}
end)

on('light', function(data)
    Camera.light(data.on == true)
    return {}
end)

on('off', function(data)
    Stand.off(tostring(data.part), data.on == true)
    show()
    return {}
end)

-- Players nearby who could get an outfit.
on('near', function()
    local out = {}
    local at = GetEntityCoords(PlayerPedId())
    for _, player in ipairs(GetActivePlayers()) do
        local ped = GetPlayerPed(player)
        local far = #(GetEntityCoords(ped) - at)
        if player ~= PlayerId() and far <= Config.outfits.distance then out[#out + 1] = { id = GetPlayerServerId(player), far = math.floor(far + 0.5) } end
    end
    return { players = out }
end)

on('copy', function(data)
    local ok, done = pcall(function() return exports.fsx_lib:setClipboard(tostring(data.text)) end)
    return { ok = ok and done ~= false }
end)

local function asked(name, args)
    local mine = E
    args.visit = E.visit.visit
    local answer, err = FSXBase.call(name, args)
    if E ~= mine then return nil end
    if not answer then return nil, { ok = false, code = err and err.code or 'UNAVAILABLE' } end
    return answer
end

on('save', function(data)
    local look = Look.clean(data.look, Marks.known)
    if not look then return { ok = false, code = 'BAD_LOOK' } end
    local answer, problem = asked('save', { look = named(plain(look)), total = tonumber(data.total), outfit = data.outfit, starter = data.starter })
    if not answer then return problem end
    if (tonumber(answer.paid) or 0) > 0 then
        FSXBase.toast(FSXKit.text('notice.paid', { amount = FSXBase.price(answer.paid) }), 'success')
    end
    Editor.close(answer.look)
    return { done = true }
end)

on('uniform', function(data)
    local answer, problem = asked('uniform', { id = data.id })
    if not answer then return problem end
    Editor.close(answer.look)
    return { done = true }
end)

on('outfit', function(data)
    local answer, problem = asked('outfit', { act = data.act, n = data.n, name = data.name, to = data.to })
    if not answer then return problem end
    E.visit.outfits = answer.outfits
    E.owned = owned(E.visit)
    local total, parts = bill()
    return { outfits = outfits(answer.outfits), total = total, parts = parts }
end)

on('manage', function(data)
    local look = data.act == 'save' and Look.clean(data.look, Marks.known)
    local answer, problem = asked('manage', { act = data.act, id = data.id, name = data.name, grade = data.grade, look = look and named(plain(look)) or nil })
    if not answer then return problem end
    if answer.uniforms then return { uniforms = outfits(answer.uniforms) } end
    E.visit.starters = answer.starters
    return { starters = starters(answer.starters, E.look.model) }
end)

on('close', function()
    Editor.leave()
    return { done = true }
end)

--- A price in whole dollars as text.
function FSXBase.price(dollars)
    return FSXKit.money(math.floor(dollars * 10 ^ Config.money.digits + 0.5), Config.money.digits, Config.money.symbol)
end
