--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('bar')

local SETTINGS_COLLECTION <const> = 'bar_dance_settings'

local ERR <const> = {
    GENERIC = 0x1,
    WAIT_RUNNING = 0x2,
    NOT_ENOUGH_MONEY = 0x3,
    NOT_ENOUGH_PERMS = 0x4,
    TOO_FAR = 0x5,
    DANCER_OFF = 0x6,
    NOT_RUNNING = 0x7,
    NO_CASH = 0x8,
    TIP_WAIT = 0x9,
}

local function cfg()
    return s:Get('cfg') or {}
end

local function dancersCfg()
    return cfg().dancers or {}
end

local function privateCfg()
    return cfg().privateDance or {}
end

local function societyMod()
    return Modules.Get('society')
end

local function toVec3(v)
    local vt = type(v)

    if vt == 'vector3' or vt == 'vector4' then
        return vector3(v.x, v.y, v.z)
    end

    if vt == 'table' and tonumber(v.x) and tonumber(v.y) and tonumber(v.z) then
        return vector3(v.x + 0.0, v.y + 0.0, v.z + 0.0)
    end

    return nil
end

local function nonEmpty(value)
    return type(value) == 'string' and value ~= '' and value or nil
end

local function contains(list, value)
    for _, v in ipairs(list or {}) do
        if v == value then
            return true
        end
    end

    return false
end

local poles = {}
local booths = {}
local lastScan = 0

local function scanNodes(force)
    local now = GetGameTimer()

    if not force and now - lastScan < 10000 then
        return
    end

    lastScan = now

    local editor = Modules.Get('world-editor')

    if not editor or not editor.GetNodesOfType then
        return
    end

    local newPoles, newBooths = {}, {}

    for _, node in ipairs(editor.GetNodesOfType('poledance-poles') or {}) do
        local coords = toVec3(node.coords)

        if node.nodeId and coords and not node.nodeDisabled then
            newPoles[node.nodeId] = {
                id = node.nodeId,
                coords = coords,
                dancer = node.dancer == true,
                bar = nonEmpty(node.bar),
                promptDistance = tonumber(node.dancerPromptDistance),
            }
        end
    end

    for _, node in ipairs(editor.GetNodesOfType('bar') or {}) do
        local barId = nonEmpty(node.societyId)

        if barId and not node.nodeDisabled then
            for _, booth in ipairs(node.privateBooths or {}) do
                local coords = type(booth) == 'table' and toVec3(booth.coords)

                if coords and booth.nodeId then
                    newBooths[booth.nodeId] = { id = booth.nodeId, coords = coords, bar = barId }
                end
            end

            for _, pole in ipairs(node.privatePoles or {}) do
                local coords = type(pole) == 'table' and toVec3(pole.coords)

                if coords and pole.nodeId then
                    newPoles[pole.nodeId] = { id = pole.nodeId, coords = coords, dancer = false, privateBar = barId }
                end
            end
        end
    end

    poles, booths = newPoles, newBooths
end

local function getPole(poleId)
    if type(poleId) ~= 'string' then
        return nil
    end

    if not poles[poleId] then
        scanNodes(false)
    end

    return poles[poleId]
end

local function getBooth(boothId)
    if type(boothId) ~= 'string' then
        return nil
    end

    if not booths[boothId] then
        scanNodes(false)
    end

    return booths[boothId]
end

local settingsCache = {}

local function settingsOf(barId)
    local settings = settingsCache[barId]

    if not settings then
        settings = DB.Get(SETTINGS_COLLECTION, barId) or {}
        settings.active = type(settings.active) == 'table' and settings.active or {}
        settingsCache[barId] = settings
    end

    return settings
end

local function saveSettings(barId)
    local settings = settingsOf(barId)

    DB.Set(SETTINGS_COLLECTION, barId, {
        price = settings.price,
        privateDancePrice = settings.privateDancePrice,
        privateDanceSeconds = settings.privateDanceSeconds,
        active = settings.active,
    })
end

local function stagePrice(barId)
    return settingsOf(barId).price or dancersCfg().stageDancePrice or 2500
end

local function privatePrice(barId)
    return settingsOf(barId).privateDancePrice or privateCfg().price or 5000
end

local function privateSeconds(barId)
    return settingsOf(barId).privateDanceSeconds or privateCfg().seconds or 60
end

local function canManage(player, barId)
    if not player or not barId then
        return false
    end

    if player:IsOwner() then
        return true
    end

    if not m.GetMembership(player, barId) then
        return false
    end

    local groups = E.SocietyGradePermissionsGroups and E.SocietyGradePermissionsGroups.BAR
    return m.HasJobPermission(player, barId, groups and groups.MANAGE_SERVICES or 1, 'BAR')
end

local function payBar(barId, amount, reason)
    local society = societyMod()

    if barId and amount > 0 and society and society.AddTreasury then
        society.AddTreasury(barId, amount, reason)
    end
end

local function charge(player, amount, method)
    if amount <= 0 then
        return true
    end

    local payment = Modules.Get('payment-gateway-gta5')
    local methods = payment and payment.Methods or {}

    method = tonumber(method) or methods.CASH or 1

    if method == methods.SOCIETY_ACCOUNT then
        method = methods.CASH or 1
    end

    if payment and payment.Charge then
        return payment.Charge(player, amount, method, { reason = 'bar', label = 'Bar' }) and true or false
    end

    return player:RemoveCurrency('cash', amount, 'bar') and true or false
end

local function takeCash(player, amount)
    if (player:GetItemCount('cash') or 0) < amount then
        return false
    end

    return player:RemoveCurrency('cash', amount, 'bar_tip') ~= false
end

local function isNear(player, coords, range)
    return player and coords and #(player:GetCoords() - coords) <= range
end

local tipTimes = {}

local function tipCooldownOk(playerId, key, cooldownMs)
    tipTimes[playerId] = tipTimes[playerId] or {}

    local last = tipTimes[playerId][key]

    if last and GetGameTimer() - last < cooldownMs then
        return false
    end

    return true
end

local function markTip(playerId, key)
    tipTimes[playerId] = tipTimes[playerId] or {}
    tipTimes[playerId][key] = GetGameTimer()
end

local function allowedAmount(amount, amounts, devAmounts)
    if contains(amounts, amount) then
        return true
    end

    return DEV == true and contains(devAmounts, amount)
end

local shows = {}
local boothDances = {}
local poleDances = {}

local function remainingOf(endsAt)
    return math.max(0, endsAt - GetGameTimer())
end

local function showOf(poleId)
    local show = shows[poleId]

    if show and GetGameTimer() >= show.endsAt then
        shows[poleId] = nil
        return nil
    end

    return show
end

local function isActive(pole)
    return pole.dancer and pole.bar and settingsOf(pole.bar).active[pole.id] == true or false
end

local function privateDanceState(dance)
    local now = GetGameTimer()

    return {
        remainingMs = remainingOf(dance.endsAt),
        durationMs = dance.durationMs,
        client = dance.client,
        first = dance.first,
        dance = dance.dance,
        danceMs = dance.danceAt and now - dance.danceAt or nil,
        changeMs = dance.changeAt and now - dance.changeAt or nil,
        toplessInMs = dance.toplessAt and dance.toplessAt - now or nil,
        tips = dance.tips,
    }
end

local function playerState(player)
    scanNodes(false)

    local now = GetGameTimer()
    local state = { bars = {}, poles = {}, booths = {}, privatePoles = {} }

    local function addBar(barId)
        if barId and not state.bars[barId] then
            state.bars[barId] = {
                price = stagePrice(barId),
                privateDancePrice = privatePrice(barId),
                privateDanceSeconds = privateSeconds(barId),
                canManage = canManage(player, barId),
            }
        end
    end

    for poleId, pole in pairs(poles) do
        if pole.privateBar then
            addBar(pole.privateBar)

            local dance = poleDances[poleId]

            if dance and dance.endsAt > now then
                state.privatePoles[poleId] = privateDanceState(dance)
            end
        elseif pole.dancer and pole.bar then
            addBar(pole.bar)

            local show = showOf(poleId)

            state.poles[poleId] = {
                active = isActive(pole),
                remainingMs = show and remainingOf(show.endsAt) or 0,
                tips = show and show.tips or nil,
                level = show and show.level or nil,
                levelMs = show and now - show.levelAt or nil,
            }
        end
    end

    for boothId, booth in pairs(booths) do
        addBar(booth.bar)

        local dance = boothDances[boothId]

        if dance and dance.endsAt > now then
            state.booths[boothId] = {
                remainingMs = remainingOf(dance.endsAt),
                durationMs = dance.durationMs,
                client = dance.client,
                first = dance.first,
            }
        end
    end

    return state
end

m:OnNetCb('getDancers', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return reply(nil)
    end

    reply(playerState(player))
end)

m:OnNetCb('setDancersActive', function(playerId, reply, barId, poleId, active)
    local player = SEED.GetPlayer(playerId)

    if not canManage(player, barId) then
        return reply(ERR.NOT_ENOUGH_PERMS)
    end

    scanNodes(true)

    local settings = settingsOf(barId)
    local changed = {}

    for id, pole in pairs(poles) do
        if pole.dancer and pole.bar == barId and (poleId == nil or poleId == id) then
            settings.active[id] = active == true or nil
            changed[#changed + 1] = id

            if active ~= true then
                shows[id] = nil
            end
        end
    end

    if #changed == 0 then
        return reply(ERR.GENERIC)
    end

    saveSettings(barId)

    for _, id in ipairs(changed) do
        m:EmitClient('dancerActive', -1, id, active == true)
    end

    reply(nil)
end)

local function setSetting(playerId, reply, barId, key, value, min, max, event)
    local player = SEED.GetPlayer(playerId)

    if not canManage(player, barId) then
        return reply(ERR.NOT_ENOUGH_PERMS)
    end

    value = math.tointeger(tonumber(value))

    if not value or value < min or value > max then
        return reply(ERR.GENERIC)
    end

    settingsOf(barId)[key] = value
    saveSettings(barId)

    m:EmitClient(event, -1, barId, value)
    reply(nil)
end

m:OnNetCb('setStageDancePrice', function(playerId, reply, barId, price)
    setSetting(playerId, reply, barId, 'price', price, 1, dancersCfg().maxPrice or 1000000, 'stageDancePrice')
end)

m:OnNetCb('setPrivateDancePrice', function(playerId, reply, barId, price)
    setSetting(playerId, reply, barId, 'privateDancePrice', price, 1, dancersCfg().maxPrice or 1000000, 'privateDancePrice')
end)

m:OnNetCb('setPrivateDanceSeconds', function(playerId, reply, barId, seconds)
    local private = privateCfg()
    setSetting(playerId, reply, barId, 'privateDanceSeconds', seconds, private.minSeconds or 10, private.maxSeconds or 600, 'privateDanceSeconds')
end)

local function orderRange(pole)
    return math.max(dancersCfg().orderRange or 6.0, (pole.promptDistance or cfg().dancerPromptDistance or 0) + 1.0)
end

m:OnNetCb('orderStageDance', function(playerId, reply, poleId, paymentMethod)
    local player = SEED.GetPlayer(playerId)
    local pole = getPole(poleId)

    if not player or not pole or not pole.dancer or not pole.bar then
        return reply(ERR.GENERIC)
    end

    if not isActive(pole) then
        return reply(ERR.DANCER_OFF)
    end

    local show = showOf(poleId)

    if show then
        return reply(ERR.WAIT_RUNNING, remainingOf(show.endsAt))
    end

    if not isNear(player, pole.coords, orderRange(pole)) then
        return reply(ERR.TOO_FAR)
    end

    local price = stagePrice(pole.bar)

    if not charge(player, price, paymentMethod) then
        return reply(ERR.NOT_ENOUGH_MONEY)
    end

    payBar(pole.bar, price, 'bar_stage_dance')

    local durationMs = dancersCfg().stageDanceMs or 60000
    local now = GetGameTimer()

    shows[poleId] = { endsAt = now + durationMs, tips = 0, level = 1, levelAt = now }

    m:EmitClient('stageDance', -1, poleId, durationMs)
    reply(nil)
end)

m:OnNetCb('tipDancer', function(playerId, reply, poleId, amount)
    local player = SEED.GetPlayer(playerId)
    local pole = getPole(poleId)
    local dancers = dancersCfg()

    amount = math.tointeger(tonumber(amount))

    if not player or not pole or not pole.bar or not amount then
        return reply(ERR.GENERIC)
    end

    local show = showOf(poleId)

    if not show then
        return reply(ERR.NOT_RUNNING)
    end

    if not allowedAmount(amount, dancers.tipAmounts, dancers.devTipAmounts) then
        return reply(ERR.GENERIC)
    end

    if not isNear(player, pole.coords, orderRange(pole)) then
        return reply(ERR.TOO_FAR)
    end

    if not tipCooldownOk(playerId, poleId, dancers.tipCooldownMs or 5000) then
        return reply(ERR.TIP_WAIT)
    end

    if not takeCash(player, amount) then
        return reply(ERR.NO_CASH)
    end

    markTip(playerId, poleId)
    payBar(pole.bar, amount, 'bar_dancer_tip')

    local now = GetGameTimer()
    local perLevel = dancers.tipsPerLevel or 10000

    show.tips = show.tips + amount

    local level = 1 + show.tips // perLevel

    if level > show.level then
        show.level = level
        show.levelAt = now
    end

    local maxRemaining = dancers.maxRemainingMs or 60000
    local extra = (dancers.tipExtraSeconds or {})[amount]

    if extra == true then
        show.endsAt = now + maxRemaining
    elseif tonumber(extra) then
        show.endsAt = math.min(show.endsAt + tonumber(extra) * 1000, now + maxRemaining)
    end

    m:EmitClient('stageDanceTip', -1, poleId, show.tips, show.level, now - show.levelAt, playerId, remainingOf(show.endsAt))
    reply(nil)
end)

local endTokens = {}

local function scheduleEnd(key, endsAt, onEnd)
    endTokens[key] = (endTokens[key] or 0) + 1

    local token = endTokens[key]

    SetTimeout(math.max(0, endsAt - GetGameTimer()) + 250, function()
        if endTokens[key] == token then
            onEnd()
        end
    end)
end

m:OnNetCb('orderPrivateDance', function(playerId, reply, boothId, paymentMethod)
    local player = SEED.GetPlayer(playerId)
    local booth = getBooth(boothId)

    if not player or not booth then
        return reply(ERR.GENERIC)
    end

    local running = boothDances[boothId]

    if running and running.endsAt > GetGameTimer() then
        return reply(ERR.WAIT_RUNNING)
    end

    if not isNear(player, booth.coords, privateCfg().orderRange or 6.0) then
        return reply(ERR.TOO_FAR)
    end

    local price = privatePrice(booth.bar)

    if not charge(player, price, paymentMethod) then
        return reply(ERR.NOT_ENOUGH_MONEY)
    end

    payBar(booth.bar, price, 'bar_private_dance')

    local durationMs = privateSeconds(booth.bar) * 1000
    local dance = {
        endsAt = GetGameTimer() + durationMs,
        durationMs = durationMs,
        client = playerId,
        first = math.random(1, math.max(1, #(privateCfg().dance or {}))),
    }

    boothDances[boothId] = dance

    m:EmitClient('privateDance', -1, boothId, durationMs, durationMs, playerId, dance.first)

    scheduleEnd('booth:' .. boothId, dance.endsAt, function()
        boothDances[boothId] = nil
        m:EmitClient('privateDanceEnded', -1, boothId)
    end)

    reply(nil)
end)

local function endPoleDance(poleId)
    poleDances[poleId] = nil
    endTokens['pole:' .. poleId] = (endTokens['pole:' .. poleId] or 0) + 1
    m:EmitClient('privatePoleDanceEnded', -1, poleId)
end

m:OnNetCb('orderPrivatePoleDance', function(playerId, reply, poleId, paymentMethod)
    local player = SEED.GetPlayer(playerId)
    local pole = getPole(poleId)

    if not player or not pole or not pole.privateBar then
        return reply(ERR.GENERIC)
    end

    local running = poleDances[poleId]

    if running and running.endsAt > GetGameTimer() then
        return reply(ERR.WAIT_RUNNING)
    end

    if not isNear(player, pole.coords, privateCfg().orderRange or 6.0) then
        return reply(ERR.TOO_FAR)
    end

    local price = privatePrice(pole.privateBar)

    if not charge(player, price, paymentMethod) then
        return reply(ERR.NOT_ENOUGH_MONEY)
    end

    payBar(pole.privateBar, price, 'bar_private_dance')

    local now = GetGameTimer()
    local durationMs = privateSeconds(pole.privateBar) * 1000
    local first = math.random(1, math.max(1, #(dancersCfg().danceDicts or {})))

    local dance = {
        endsAt = now + durationMs,
        durationMs = durationMs,
        client = playerId,
        first = first,
        dance = first,
        danceAt = now,
        tips = 0,
    }

    poleDances[poleId] = dance

    m:EmitClient('privatePoleDance', -1, poleId, durationMs, durationMs, playerId, first)

    scheduleEnd('pole:' .. poleId, dance.endsAt, function()
        poleDances[poleId] = nil
        m:EmitClient('privatePoleDanceEnded', -1, poleId)
    end)

    reply(nil)
end)

m:OnNetCb('tipPrivateDancer', function(playerId, reply, poleId, amount)
    local player = SEED.GetPlayer(playerId)
    local pole = getPole(poleId)
    local tips = dancersCfg().privateTips or {}

    amount = math.tointeger(tonumber(amount))

    if not player or not pole or not pole.privateBar or not amount then
        return reply(ERR.GENERIC)
    end

    local dance = poleDances[poleId]
    local now = GetGameTimer()

    if not dance or dance.endsAt <= now or dance.client ~= playerId then
        return reply(ERR.NOT_RUNNING)
    end

    if not allowedAmount(amount, tips.amounts, tips.devAmounts) then
        return reply(ERR.GENERIC)
    end

    if not isNear(player, pole.coords, privateCfg().orderRange or 6.0) then
        return reply(ERR.TOO_FAR)
    end

    if not tipCooldownOk(playerId, poleId, tips.cooldownMs or 5000) then
        return reply(ERR.TIP_WAIT)
    end

    if not takeCash(player, amount) then
        return reply(ERR.NO_CASH)
    end

    markTip(playerId, poleId)
    payBar(pole.privateBar, amount, 'bar_private_tip')

    local before = dance.tips
    dance.tips = dance.tips + amount
    dance.endsAt = dance.endsAt + (tips.extraSeconds or 10) * 1000

    local changeEvery = tips.changeEvery or 75000
    local gestureMs = tips.gesture and tips.gesture.ms or 0
    local changed = false

    if dance.tips // changeEvery > before // changeEvery then
        changed = true

        local count = #(dancersCfg().danceDicts or {})
        local nextDance = dance.dance

        if count > 1 then
            repeat
                nextDance = math.random(1, count)
            until nextDance ~= dance.dance
        end

        dance.dance = nextDance
        dance.changeAt = now
        dance.danceAt = now + gestureMs
    end

    local toplessAt = tips.toplessAt or 500000

    if before < toplessAt and dance.tips >= toplessAt then
        dance.toplessAt = now + (changed and gestureMs or 0)

        local minEnd = dance.toplessAt + (tips.toplessMs or 10000) + (tips.afterToplessMs or 20000)

        if dance.endsAt < minEnd then
            dance.endsAt = minEnd
        end
    end

    dance.durationMs = math.max(dance.durationMs, dance.endsAt - (dance.danceAt or now))

    scheduleEnd('pole:' .. poleId, dance.endsAt, function()
        poleDances[poleId] = nil
        m:EmitClient('privatePoleDanceEnded', -1, poleId)
    end)

    m:EmitClient('privatePoleTip', -1, poleId, privateDanceState(dance), changed)
    reply(nil)
end)

local function closestPole(coords, range)
    scanNodes(false)

    local best, bestDistance = nil, range

    for _, pole in pairs(poles) do
        local distance = #(pole.coords - coords)

        if distance <= bestDistance then
            best, bestDistance = pole, distance
        end
    end

    return best
end

m:OnNet('permissionToDance', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local pole = closestPole(player:GetCoords(), (cfg().triggerRadius or 1.0) + 2.5)

    if not pole then
        return
    end

    local dance = poleDances[pole.id]

    if dance and dance.endsAt > GetGameTimer() then
        return
    end

    Player(playerId).state:set('poleDancing', pole.id, true)
end)

m:OnNet('stopPoleDance', function(playerId)
    Player(playerId).state:set('poleDancing', nil, true)
end)

m:OnNetCb('tipPoleDancer', function(playerId, reply, dancerId, kind)
    local player = SEED.GetPlayer(playerId)
    local tips = cfg().playerDancerTips or {}

    dancerId = math.tointeger(tonumber(dancerId))

    local dancer = dancerId and SEED.GetPlayer(dancerId)
    local amount = (kind == 'bill' or kind == 'rain') and math.tointeger(tonumber(tips[kind])) or nil

    if not player or not dancer or dancerId == playerId or not amount then
        return reply(ERR.GENERIC)
    end

    if type(Player(dancerId).state.poleDancing) ~= 'string' then
        return reply(ERR.NOT_RUNNING)
    end

    if not isNear(player, dancer:GetCoords(), (tips.range or 3.0) + 1.5) then
        return reply(ERR.TOO_FAR)
    end

    if not tipCooldownOk(playerId, 'player:' .. dancerId, tips.cooldownMs or 3000) then
        return reply(ERR.TIP_WAIT)
    end

    if not takeCash(player, amount) then
        return reply(ERR.NO_CASH)
    end

    markTip(playerId, 'player:' .. dancerId)
    dancer:AddCurrency('cash', amount, 'pole_dance_tip')

    m:EmitClient('poleDancerTip', -1, playerId, dancerId, kind, amount)
    reply(nil)
end)

AddEventHandler('playerDropped', function()
    local playerId = source

    tipTimes[playerId] = nil

    for poleId, dance in pairs(poleDances) do
        if dance.client == playerId then
            endPoleDance(poleId)
        end
    end

    for boothId, dance in pairs(boothDances) do
        if dance.client == playerId then
            boothDances[boothId] = nil
            endTokens['booth:' .. boothId] = (endTokens['booth:' .. boothId] or 0) + 1
            m:EmitClient('privateDanceEnded', -1, boothId)
        end
    end
end)

CreateThread(function()
    while not DB or not DB.IsReady() do
        Wait(1000)
    end

    Wait(3000)

    scanNodes(true)

    local poleCount, boothCount = 0, 0

    for _ in pairs(poles) do poleCount = poleCount + 1 end
    for _ in pairs(booths) do boothCount = boothCount + 1 end

    IO.Debug(('bar: %d pole(s), %d private booth(s)'):format(poleCount, boothCount))

    m:EmitClient('refreshDancers', -1)
end)
