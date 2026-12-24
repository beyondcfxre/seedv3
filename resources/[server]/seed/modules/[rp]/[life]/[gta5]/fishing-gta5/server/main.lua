--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('fishing-gta5')
local CFG = m:CFG()

local ROD_ITEM <const> = 'fishingrod'
local BAIT_ITEM <const> = 'fishingbait'
local NOTEBOOK_ITEM <const> = 'field_notebook'
local ROD_SLOT <const> = 'netAttachedEntity:10'
local ROD_ID_BASE <const> = 0x46530000
local ROD_GROUP <const> = GetHashKey('fishing_fishing_rod')
local REGISTER <const> = 'fishing_register'
local BITE_TIMEOUT <const> = 90 * 1000
local SELL_DISTANCE <const> = 6.0

local sessions = {}
local rods = {}
local registers = {}

local function now()
    return GetGameTimer()
end

local function registerOf(charId)
    if not registers[charId] then
        registers[charId] = DB.Get(REGISTER, charId) or { species = {} }
        registers[charId].species = registers[charId].species or {}
    end

    return registers[charId]
end

local function zoneLabel(coords)
    for zoneName in pairs(m.GetZonesAtCoords(coords)) do
        local zone = m.GetZone(zoneName)

        if zone and zone.label then
            return zone.label
        end
    end

    return 'Eaux libres'
end

local function setRod(playerId, out)
    if not GetPlayerName(playerId) then
        return
    end

    if not out then
        rods[playerId] = nil
        Player(playerId).state:set(ROD_SLOT, nil, true)
        return
    end

    rods[playerId] = true
    Player(playerId).state:set(ROD_SLOT, SEED.PackNetAttachedEntity({
        id = ROD_ID_BASE + playerId,
        type = 3,
        group = ROD_GROUP,
        model = CFG.RodModel,
        state = 0,
        attach = {
            boneTag = 60309,
            offset = vector3(0.0, 0.0, 0.0),
            rotation = vector3(0.0, 0.0, 0.0),
            rotOrder = 0,
            detachWhenDead = true
        }
    }), true)
end

m:OnNet('spawnFishingRod', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player or (player:GetItemCount(ROD_ITEM) or 0) < 1 then
        return
    end

    SetTimeout(math.floor((CFG.RodAnimDuration or 1500) / 2), function()
        local p = SEED.GetPlayer(playerId)

        if p and (p:GetItemCount(ROD_ITEM) or 0) > 0 then
            setRod(playerId, true)
        end
    end)
end)

m:OnNet('deleteFishingRod', function(playerId)
    sessions[playerId] = nil
    SetTimeout(math.floor((CFG.RodAnimDuration or 1500) / 2), function()
        setRod(playerId, false)
    end)
end)

local function drawFish(coords)
    local candidates, total = m.GetFishPoolAtCoords(coords, nil)

    if total <= 0 then
        return nil
    end

    local roll = math.random() * total

    for _, candidate in ipairs(candidates) do
        roll = roll - candidate.dropWeight

        if roll <= 0 then
            return candidate.name
        end
    end

    return candidates[#candidates].name
end

m:OnNetCb('castLine', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)

    if not player or not rods[playerId] then
        return reply("Sortez d'abord votre canne \195\160 p\195\170che.")
    end

    if sessions[playerId] and sessions[playerId].state ~= 'idle' then
        return reply('Votre ligne est d\195\169j\195\160 \195\160 l\'eau.')
    end

    if (player:GetItemCount(BAIT_ITEM) or 0) < 1 or not player:RemoveItem(BAIT_ITEM, 1) then
        return reply("Vous n'avez pas d'app\195\162t.")
    end

    local session = { state = 'waiting', generation = (sessions[playerId] and sessions[playerId].generation or 0) + 1 }
    sessions[playerId] = session
    reply(nil)

    local wait = CFG.CatchFishWaitDuration or { min = 10000, max = 20000 }

    SetTimeout(math.random(wait.min, math.max(wait.min, wait.max)), function()
        if sessions[playerId] ~= session or session.state ~= 'waiting' or not GetPlayerName(playerId) then
            return
        end

        local coords = GetEntityCoords(GetPlayerPed(playerId))
        local fish = drawFish(coords)

        if not fish then
            sessions[playerId] = nil
            return
        end

        session.state = 'bite'
        session.fish = fish
        session.biteAt = now()
        session.location = zoneLabel(coords)

        local p = SEED.GetPlayer(playerId)
        local charId = p and p:GetCharacterId()
        local showTutorial = charId and not registerOf(charId).tutorialDone or false

        m:EmitClient('fishBite', playerId, m.GetFishDifficulty(fish), showTutorial)

        SetTimeout(BITE_TIMEOUT, function()
            if sessions[playerId] == session and session.state == 'bite' then
                sessions[playerId] = nil
            end
        end)
    end)
end)

m:OnNet('catchFishFailure', function(playerId)
    local session = sessions[playerId]

    if session and session.state == 'bite' then
        local player = SEED.GetPlayer(playerId)
        local charId = player and player:GetCharacterId()

        if charId then
            local register = registerOf(charId)

            if not register.tutorialDone then
                register.tutorialDone = true
                DB.Set(REGISTER, charId, register)
            end
        end
    end

    sessions[playerId] = nil
end)

m:OnNet('catchFish', function(playerId)
    local session = sessions[playerId]
    local player = SEED.GetPlayer(playerId)

    if not session or session.state ~= 'bite' or not player then
        return m:EmitClient('fishLanded', playerId, false)
    end

    sessions[playerId] = nil

    local reel = CFG.Minigame or {}
    local minDuration = (reel.minReelDuration or 2200) + math.floor((reel.strikeDuration or 1400) / 4)

    if now() - session.biteAt < minDuration then
        return m:EmitClient('fishLanded', playerId, false)
    end

    local fish = session.fish
    local fishCfg = m.GetFish(fish)

    if not fishCfg or not player:AddItem(fish, 1) then
        player:Notify("~r~Vous n'avez plus de place pour ce poisson.")
        return m:EmitClient('fishLanded', playerId, false)
    end

    m:EmitClient('fishLanded', playerId, fish)

    local charId = player:GetCharacterId()

    if not charId then
        return
    end

    local register = registerOf(charId)
    local entry = register.species[fish]
    register.tutorialDone = true

    if not entry then
        entry = { caught = 0, firstCaughtAt = os.time() * 1000, location = session.location }
        register.species[fish] = entry

        local _, rarity = m.GetFishRarity(fish)

        m:EmitClient('speciesDiscovered', playerId, {
            label = fishCfg.name or fish,
            rarityLabel = rarity.label or '',
            rarityColor = rarity.uiColor or '#ffffff'
        })
    end

    entry.caught = (entry.caught or 0) + 1
    DB.Set(REGISTER, charId, register)
end)

local function hintOf(fishCfg)
    if not fishCfg.zones or #fishCfg.zones == 0 then
        return nil
    end

    local zone = m.GetZone(fishCfg.zones[1])
    return zone and ('Du c\195\180t\195\169 de : %s'):format(zone.label) or nil
end

local function openNotebook(player)
    local charId = player:GetCharacterId()

    if not charId then
        return
    end

    local register = registerOf(charId)
    local list = {}

    for _, name in ipairs(m.GetFishItemNames()) do
        local fishCfg = m.GetFish(name)
        local rarityName = m.GetFishRarity(name)
        local entry = register.species[name]

        list[#list + 1] = {
            id = name,
            name = fishCfg.name or name,
            rarity = rarityName,
            discovered = entry ~= nil,
            caught = entry and entry.caught or nil,
            firstCaughtAt = entry and entry.firstCaughtAt or nil,
            location = entry and entry.location or nil,
            hint = not entry and hintOf(fishCfg) or nil,
            _order = (m.GetRarity(rarityName) or {}).order or 0
        }
    end

    table.sort(list, function(a, b)
        if a._order ~= b._order then
            return a._order < b._order
        end

        return a.name < b.name
    end)

    for _, entry in ipairs(list) do
        entry._order = nil
    end

    m:EmitClient('openFieldNotebook', player.source, list)
end

local function resellerCoords(nodeId)
    local editor = Modules.Get('world-editor')
    local node = editor and type(nodeId) == 'string' and editor.GetNode(nodeId)

    if not node or node.nodeType ~= 'fishing-resellers' or node.nodeDisabled then
        return nil, false
    end

    local npc = node.npc

    if type(npc) == 'string' then
        npc = editor.GetNode(npc)
    end

    local c = type(npc) == 'table' and (npc.coords or npc.position)

    if c and tonumber(c.x) then
        return vector3(c.x + 0.0, c.y + 0.0, c.z + 0.0), true
    end

    return nil, true
end

m:OnNetCb('sellFish', function(playerId, reply, nodeId, itemName, amount)
    local player = SEED.GetPlayer(playerId)
    local fishCfg = type(itemName) == 'string' and m.GetFish(itemName)
    amount = math.floor(tonumber(amount) or 0)

    if not player or not fishCfg or amount < 1 then
        return reply('Vente impossible.')
    end

    local coords, exists = resellerCoords(nodeId)

    if not exists then
        return reply('Poissonnier introuvable.')
    end

    if coords and #(GetEntityCoords(GetPlayerPed(playerId)) - coords) > SELL_DISTANCE then
        return reply('Vous \195\170tes trop loin du poissonnier.')
    end

    amount = math.min(amount, player:GetItemCount(itemName) or 0)

    if amount < 1 or not player:RemoveItem(itemName, amount) then
        return reply("Vous n'avez pas ce poisson.")
    end

    local eco = Modules.Get('economy')
    local unit = eco and eco.SA and eco.SA(fishCfg.price or 0, eco.AT.LEGAL_EARNINGS) or (fishCfg.price or 0)

    player:AddCurrency('cash', math.floor(unit * amount), 'fishing_sell')
    reply(nil)
end)

local function ensureItem(name, label, options)
    local item = SEED.GetItem(name)

    if not item and SEED.RegisterItem then
        item = SEED.RegisterItem(name, label, options)
    end

    return item
end

m:OnStart(function()
    for _, name in ipairs(m.GetFishItemNames()) do
        local fishCfg = m.GetFish(name)

        ensureItem(name, fishCfg.name or name, {
            category = 'food',
            icon = fishCfg.icon or 'fish',
            weight = fishCfg.weight or 0.5,
            description = fishCfg.description
        })
    end

    ensureItem(BAIT_ITEM, 'App\195\162t', { category = 'tool', icon = 'fishingbait', weight = 0.05 })

    local rod = ensureItem(ROD_ITEM, 'Canne \195\160 p\195\170che', { category = 'tool', icon = 'fishingrod', weight = 1.5 })

    if rod and rod.Action then
        rod:Action('use', i18n('use'), nil, function(player)
            if player and player.source then
                m:EmitClient('takeFishingRod', player.source)
            end
        end)
    end

    local notebook = ensureItem(NOTEBOOK_ITEM, 'Carnet de p\195\170che', { category = 'tool', icon = 'field_notebook', weight = 0.2 })

    if notebook and notebook.Action then
        notebook:Action('use', i18n('use'), nil, function(player)
            if player and player.source then
                openNotebook(player)
            end
        end)
    end
end)

SEED.On('player:itemRemoved', function(player, name)
    if name == ROD_ITEM and player and rods[player.source] and (player:GetItemCount(ROD_ITEM) or 0) < 1 then
        sessions[player.source] = nil
        setRod(player.source, false)
    end
end)

SEED.On('player:characterUnloaded', function(player)
    if player then
        sessions[player.source] = nil
        setRod(player.source, false)
    end
end)

AddEventHandler('playerDropped', function()
    sessions[source] = nil
    rods[source] = nil
end)
