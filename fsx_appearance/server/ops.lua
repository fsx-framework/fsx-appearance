-- SPDX-License-Identifier: Apache-2.0
-- Requests that change something in the core: a payment or a saved look.
-- Each has one operation ID until its outcome is known. When the core does
-- not answer, FSX.operation.resolve asks for that same ID: it gives what
-- happened, or cancels the request for good. So nothing is paid twice.
--
-- A player has one such request at a time (Ops.alone). An outcome that stays unknown is
-- asked for again in the background and at the player's next request.

Ops = {}

-- The core refused before doing anything.
local REFUSED = {
    INVALID_ARGUMENT = true, NOT_YIELDABLE = true, UNSUPPORTED = true, FORBIDDEN = true,
    ID_CONFLICT = true, NOT_READY = true, STALE_SESSION = true, OVERLOADED = true,
    UNAVAILABLE = true, DEADLINE_EXCEEDED = true, POLICY_DENIED = true,
}
-- Asking again cannot help.
local HOPELESS = { FORBIDDEN = true, INVALID_ARGUMENT = true, UNSUPPORTED = true, ID_CONFLICT = true }
local LATER = 15000 -- ms between two questions in the background

--- Wait in a coroutine, as work the resource still has to do.
function Ops.pause(ms)
    local p = promise.new()
    SetTimeout(ms, function() p:resolve(true) end)
    Citizen.Await(p)
end

--- Run `fn` when nothing else reads and changes what is kept of `rec`, and
--- return what it returns. Never one inside the other. In a coroutine.
function Ops.alone(rec, fn)
    while rec.held do Ops.pause(20) end
    if rec.gone then return nil, 'NOT_READY' end
    rec.held = true
    local out = table.pack(pcall(fn))
    rec.held = nil
    if not out[1] then error(out[2], 0) end
    return table.unpack(out, 2, out.n)
end

--- Whether a receipt says it happened, else false and why not.
function Ops.done(receipt)
    if receipt.status == 'committed' then return true end
    return false, receipt.reason or tostring(receipt.status):upper()
end

--- Ask once what became of the open request. True when that is settled,
--- with its receipt.
local function ask(rec, op)
    if op.asking then return false end
    local actor = op.actorOf()
    if not actor then return false end
    op.asking = true
    local receipt, err = FSX.operation.resolve(actor, op.id)
    op.asking = nil
    if rec.op ~= op then return true end
    if receipt then
        rec.op = nil
        if op.late then op.late(receipt) end
        return true, receipt
    end
    if err and HOPELESS[err.code] then
        print(('[fsx_appearance] the outcome of %s %s is unknown (%s)'):format(op.kind, op.id, err.code))
        rec.op = nil
        return true
    end
    return false
end

--- Settle what is still open. False while it stays open. In a coroutine.
function Ops.settle(rec)
    return rec.op == nil or (ask(rec, rec.op))
end

local function watch(rec, op)
    CreateThread(function()
        while rec.op == op and not rec.gone do
            Ops.pause(LATER)
            if rec.op == op and not rec.gone then ask(rec, op) end
        end
    end)
end

--- Run one request for `rec`. `send(actor, id)` makes the call. Returns the
--- receipt, or nil and a code: BUSY while an older request is open,
--- UNSETTLED when the outcome is not known yet; `late(receipt)` then hears
--- it and must not wait. Inside Ops.alone.
function Ops.run(rec, kind, send, late)
    if not Ops.settle(rec) then return nil, 'BUSY' end
    local actor = Store.actor(rec)
    if not actor then return nil, 'STALE_SESSION' end
    local id, problem = FSX.operation.new(actor)
    if not id then return nil, problem and problem.code or 'UNAVAILABLE' end
    local op = { id = id, kind = kind, actorOf = function() return Store.actor(rec) end }
    rec.op = op
    local receipt, err = send(actor, id)
    if receipt then
        rec.op = nil
        return receipt
    end
    local code = err and err.code
    if code and REFUSED[code] then
        rec.op = nil
        return nil, code
    end
    for _, ms in ipairs(Config.settleMs) do
        Ops.pause(ms)
        if rec.op ~= op then return nil, 'GONE' end
        local settled, found = ask(rec, op)
        if settled then
            if found then return found end
            return nil, code or 'UNAVAILABLE'
        end
    end
    op.late = late
    watch(rec, op)
    return nil, 'UNSETTLED'
end

--- The player left: name what stayed open, for the owner.
function Ops.leave(rec)
    if not rec.op then return end
    print(('[fsx_appearance] a player left before the outcome of %s %s was known'):format(rec.op.kind, rec.op.id))
    rec.op = nil
end
