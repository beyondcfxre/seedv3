--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('little-birds')

if not m then
    return
end

local COLLECTION <const> = TEBEX and TEBEX.Collection or 'tebex_purchases'

local packageTokens = nil

local function getPackageTokens()
    if packageTokens then
        return packageTokens
    end

    packageTokens = {}

    local raw = GetConvar('seed_tebexPackages', '')

    if raw ~= '' then
        local ok, decoded = pcall(json.decode, raw)

        if ok and type(decoded) == 'table' then
            for packageId, tokens in pairs(decoded) do
                local value = math.floor(tonumber(tokens) or 0)

                if value > 0 then
                    packageTokens[tostring(packageId)] = value
                end
            end
        else
            IO.Warn('little-birds: seed_tebexPackages is not valid JSON')
        end
    end

    return packageTokens
end

local function tokensFor(purchase)
    local mapping = getPackageTokens()
    local total = 0

    for _, package in ipairs(purchase.packages or {}) do
        local perUnit = mapping[package.id or '']

        if perUnit then
            total = total + perUnit * (package.quantity or 1)
        end
    end

    return total
end

local function belongsTo(purchase, player)
    local account = player:GetAccount()

    if not account then
        return false
    end

    if purchase.username and account.username == purchase.username:lower() then
        return true
    end

    if purchase.email and account.mail and account.mail == purchase.email:lower() then
        return true
    end

    if purchase.uuid then
        for _, identifier in ipairs(player:GetIdentifiers()) do
            if identifier == purchase.uuid or identifier:gsub('^license:', '') == purchase.uuid then
                return true
            end
        end
    end

    return false
end

function m.GrantPurchase(purchase, player, method)
    if purchase.processed then
        return false
    end

    purchase.processed = true

    local tokens = tokensFor(purchase)

    if LITTLE_BIRDS_MODE then
        IO.Info(('little-birds: dry run, would grant %d token(s) to %s'):format(tokens, player:GetName()))
    elseif tokens > 0 then
        player:SetShopTokens((player:GetAccount() and player:GetAccount().shopTokens or 0) + tokens)
    end

    purchase.processed = true
    purchase.processedAt = os.time()
    purchase.processedFor = player:GetAccountId()
    purchase.processedMethod = method
    purchase.grantedTokens = LITTLE_BIRDS_MODE and 0 or tokens

    DB.Set(COLLECTION, purchase.id, purchase)

    if tokens > 0 and not LITTLE_BIRDS_MODE then
        player:Notify(('Merci pour votre achat : %s tokens ajoutés.'):format(tokens))
    else
        player:Notify('Merci pour votre achat, il vient d\'être traité.')
    end

    local logs = Modules.Get('logs')
    if logs then
        logs.Write('shop.tebex', '${player} — achat Tebex ${id} (${tokens} tokens)', {
            player = player,
            id = purchase.id,
            tokens = tokens,
        })
    end

    SEED.Emit('little-birds:purchase', player, purchase)

    return true
end

function m.ProcessPending(player)
    local granted = 0

    for _, purchase in pairs(DB.All(COLLECTION)) do
        if not purchase.processed and belongsTo(purchase, player) then
            if m.GrantPurchase(purchase, player, 'login') then
                granted = granted + 1
            end
        end
    end

    return granted
end

function m.GetPending()
    local pending = {}

    for _, purchase in pairs(DB.All(COLLECTION)) do
        if not purchase.processed then
            pending[#pending + 1] = purchase
        end
    end

    table.sort(pending, function(a, b)
        return (a.at or 0) < (b.at or 0)
    end)

    return pending
end

SEED.On('player:accountLoaded', function(player)
    m.ProcessPending(player)
end)

SEED.On('player:characterSelected', function(player)
    m.ProcessPending(player)
end)

m:OnStart(function()
    if API and API.Register then
        API.Register('GET', '/api/tebex/purchases', function(_req, res)
            API.SendJson(res, 200, { purchases = m.GetPending() })
        end)

        API.Register('POST', '/api/tebex/grant', function(req, res)
            local body = API.GetBody(req)

            if not body or not body.id then
                return API.SendError(res, 400, 'id required')
            end

            local purchase = DB.Get(COLLECTION, tostring(body.id))

            if not purchase then
                return API.SendError(res, 404, 'purchase not found')
            end

            if purchase.processed then
                return API.SendError(res, 409, 'already processed')
            end

            local player = body.playerId and SEED.GetPlayer(tonumber(body.playerId)) or nil

            if not player then
                return API.SendError(res, 400, 'online playerId required')
            end

            API.SendJson(res, 200, { ok = m.GrantPurchase(purchase, player, 'api') })
        end)
    end

    SEED.AddCommand('littlebirds:pending', function(_playerId, _args, _player, reply)
        local pending = m.GetPending()
        reply(('%d achat(s) en attente'):format(#pending))

        for i = 1, math.min(#pending, 10) do
            local purchase = pending[i]
            reply(('- %s %s (%d paquet(s))'):format(purchase.id, purchase.username or purchase.email or '?', #(purchase.packages or {})))
        end
    end, { help = 'Liste les achats Tebex en attente' }, { permission = 'manage_shop' })

    IO.Debug('little-birds: ready')
end)

exports('processPending', m.ProcessPending)
exports('getPending', m.GetPending)
exports('grantPurchase', m.GrantPurchase)
