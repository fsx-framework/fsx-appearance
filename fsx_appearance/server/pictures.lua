-- SPDX-License-Identifier: Apache-2.0
-- Writes the pictures of the clothes that an owner makes in the game
-- (client/pictures.lua) into pictures/, with an index of what there is. The
-- players' games get them when this package starts again.

if Config.commands.pictures == '' then return end

local RES = GetCurrentResourceName()
local EVENT = RES .. ':'
local ACE = 'command.' .. Config.commands.pictures
local INDEX = 'pictures/index.json'
local GROUPS = { clothes = true, props = true, hair = true }
local MOST = 200000 -- characters of one picture
local EVERY = 50 -- pictures between two writes of the index

local maker -- { source, bucket, new }
local index

local function load_()
    local ok, all = pcall(json.decode, LoadResourceFile(RES, INDEX) or '{}')
    index = ok and type(all) == 'table' and all or {}
end

local function save()
    local text = json.encode(index)
    SaveResourceFile(RES, INDEX, text, #text)
end

local CODE = {}
for i = 0, 63 do CODE[('ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'):byte(i + 1)] = i end

--- The bytes of a base64 text, or nil.
local function decode(text)
    if #text % 4 ~= 0 or text:match('[^%w%+/=]') then return nil end
    local out = {}
    for i = 1, #text, 4 do
        local a, b, c, d = text:byte(i, i + 3)
        local n = (CODE[a] or 0) << 18 | (CODE[b] or 0) << 12 | (CODE[c] or 0) << 6 | (CODE[d] or 0)
        local bytes = string.char(n >> 16 & 255, n >> 8 & 255, n & 255)
        out[#out + 1] = c == 61 and bytes:sub(1, 1) or d == 61 and bytes:sub(1, 2) or bytes
    end
    return table.concat(out)
end

--- Whether the bytes are a webp picture.
local function isPicture(bytes)
    return #bytes > 20 and bytes:sub(1, 4) == 'RIFF' and bytes:sub(9, 12) == 'WEBP'
end

local function whole(v, most)
    return math.type(v) == 'integer' and v >= 0 and v <= most and v or nil
end

--- Put `drawable` in one list of the index and out of the other: those with
--- a picture, and with `_none` those that show nothing.
local function note(body, key, drawable, nothing)
    local all = index[body] or {}
    index[body] = all
    local to, from = nothing and key .. '_none' or key, nothing and key or key .. '_none'
    for i = #(all[from] or {}), 1, -1 do
        if all[from][i] == drawable then table.remove(all[from], i) end
    end
    if all[from] and #all[from] == 0 then all[from] = nil end
    all[to] = all[to] or {}
    for _, n in ipairs(all[to]) do
        if n == drawable then return end
    end
    all[to][#all[to] + 1] = drawable
end

local function finish()
    if not maker then return end
    if maker.new > 0 or maker.changed then save() end
    if maker.new > 0 then
        FSXBase.tell(maker.source, 'pictures_done', { n = maker.new }, 'success')
    end
    maker = nil
end

RegisterNetEvent(EVENT .. 'picture', function(d)
    local src = math.tointeger(tonumber(source))
    if not maker or maker.source ~= src or not IsPlayerAceAllowed(tostring(src), ACE) or type(d) ~= 'table' then return end
    local id, drawable = whole(d.id, 11), whole(d.drawable, 5000)
    if (d.body ~= 'male' and d.body ~= 'female') or not GROUPS[d.group] or not id or not drawable then return end
    local key = ('%s_%d'):format(d.group, id)
    if d.picture == '' then
        maker.changed = true
        return note(d.body, key, drawable, true)
    end
    local bytes = type(d.picture) == 'string' and #d.picture <= MOST and decode(d.picture)
    if not bytes or not isPicture(bytes) then return end
    local file = ('pictures/%s_%s_%d_%d.webp'):format(d.body, d.group, id, drawable)
    if not SaveResourceFile(RES, file, bytes, #bytes) then return print('[fsx_appearance] cannot write ' .. file) end
    note(d.body, key, drawable)
    maker.new = maker.new + 1
    if maker.new % EVERY == 0 then save() end
end)

RegisterNetEvent(EVENT .. 'picturesDone', function()
    local src = math.tointeger(tonumber(source))
    if not maker or maker.source ~= src or maker.done then return end
    maker.done = true
    SetPlayerRoutingBucket(src, maker.bucket)
    local rec, wear = Store.peek(src), Visit.required(src)
    if rec and rec.look then FSXBase.send(src, 'wear', { look = wear and Look.dressed(rec.look, wear) or rec.look }) end
    -- The last pictures may still be on their way.
    SetTimeout(5000, finish)
end)

AddEventHandler('playerDropped', function()
    if maker and maker.source == math.tointeger(tonumber(source)) then
        save()
        maker = nil
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= RES or not maker then return end
    save()
    if not maker.done then SetPlayerRoutingBucket(maker.source, maker.bucket) end
end)

local BODIES = { male = { 'male' }, female = { 'female' }, both = { 'male', 'female' } }

FSX.command(Config.commands.pictures, function(ctx)
    local src = ctx.source
    if maker then
        if maker.source == src and not maker.done then TriggerClientEvent(EVENT .. 'pictures', src, { stop = true }) end
        return
    end
    if ctx.args.body == 'stop' then return end
    local piece = ctx.args.piece
    local missing = piece == 'missing'
    if missing then piece = nil end
    if piece and piece ~= 'hair' and not Pieces.find(piece) then return FSXBase.tell(src, 'NOT_FOUND') end
    load_()
    maker = { source = src, bucket = GetPlayerRoutingBucket(src), new = 0 }
    SetPlayerRoutingBucket(src, 50000 + src)
    TriggerClientEvent(EVENT .. 'pictures', src, { bodies = BODIES[ctx.args.body or 'both'], piece = piece, have = missing and index or nil })
end, {
    ace = true, help = FSXBase.text('command.pictures'),
    args = { { name = 'body', type = 'choice', values = { 'both', 'male', 'female', 'stop' }, optional = true }, { name = 'piece', type = 'word', optional = true } },
})
