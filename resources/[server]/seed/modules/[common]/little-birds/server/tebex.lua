--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

TEBEX = TEBEX or {}

TEBEX.Collection = 'tebex_purchases'
TEBEX.MAX_PACKAGES = 50

function TEBEX.GetSecret()
    return GetConvar('seed_tebexWebhookSecret', GetConvar('tebex_webhookSecret', ''))
end

local function equals(a, b)
    if #a ~= #b then
        return false
    end

    local difference = 0

    for i = 1, #a do
        difference = difference | (a:byte(i) ~ b:byte(i))
    end

    return difference == 0
end

function TEBEX.Verify(body, signature)
    local secret = TEBEX.GetSecret()

    if secret == '' then
        return GetConvarBool('seed_tebexAllowUnsigned', false)
    end

    if type(signature) ~= 'string' or signature == '' then
        return false
    end

    local digest = Crypto.hashMacSha256(secret, Crypto.sha256(body or ''))

    return equals(digest, signature:lower())
end

local function cleanString(value, maxLength)
    if type(value) ~= 'string' then
        return nil
    end

    value = value:gsub('^%s+', ''):gsub('%s+$', '')

    if value == '' then
        return nil
    end

    return value:sub(1, maxLength or 120)
end

function TEBEX.Parse(payload)
    if type(payload) ~= 'table' then
        return nil
    end

    local packages = {}

    for i = 1, type(payload.packages) == 'table' and math.min(#payload.packages, TEBEX.MAX_PACKAGES) or 0 do
        local package = payload.packages[i]

        if type(package) == 'table' then
            packages[#packages + 1] = {
                id = cleanString(tostring(package.id or ''), 64),
                name = cleanString(package.name, 120),
                quantity = math.max(1, math.floor(tonumber(package.quantity) or 1)),
            }
        end
    end

    if #packages == 0 then
        return nil
    end

    local player = type(payload.player) == 'table' and payload.player or {}

    return {
        id = cleanString(payload.id, 64) or DB.GenerateId(),
        event = cleanString(payload.type, 64) or 'unknown',
        transactionId = cleanString(payload.subject and payload.subject.transaction_id, 64),
        orderId = cleanString(payload.subject and payload.subject.order_id, 64),
        username = cleanString(player.username, 64),
        email = cleanString(player.email, 120),
        uuid = cleanString(player.uuid, 64),
        packages = packages,
        at = os.time(),
        processed = false,
    }
end

function TEBEX.Store(purchase)
    if DB.Get(TEBEX.Collection, purchase.id) then
        return false
    end

    DB.Set(TEBEX.Collection, purchase.id, purchase)
    return true
end

function TEBEX.Handle(payload)
    local purchase = TEBEX.Parse(payload)

    if not purchase then
        return nil
    end

    if not TEBEX.Store(purchase) then
        IO.Debug(('little-birds: webhook %s already stored'):format(purchase.id))
        return purchase
    end

    IO.Info(('little-birds: %s package(s) for %s'):format(#purchase.packages, purchase.username or purchase.email or purchase.uuid or 'unknown'))

    SEED.Emit('little-birds:purchaseReceived', purchase)
    return purchase
end

if API and API.Register then
    API.Register('POST', '/api/tebex', function(req, res)
        local body = req.body or req.data or ''

        if type(body) ~= 'string' or body == '' then
            return API.SendError(res, 400, 'empty body')
        end

        if not TEBEX.Verify(body, API.GetHeader(req, 'x-signature') or API.GetHeader(req, 'x-tebex-signature')) then
            IO.Warn('little-birds: rejected an unsigned or badly signed Tebex webhook')
            return API.SendError(res, 401, 'invalid signature')
        end

        local ok, payload = pcall(json.decode, body)

        if not ok or type(payload) ~= 'table' then
            return API.SendError(res, 400, 'invalid json')
        end

        local purchase = TEBEX.Handle(payload)

        if not purchase then
            return API.SendError(res, 422, 'no package in payload')
        end

        API.SendJson(res, 200, { ok = true, id = purchase.id })
    end, { auth = false, description = 'Tebex purchase webhook' })
else
    IO.Warn('little-birds: api module unavailable, the Tebex webhook has no route')
end
