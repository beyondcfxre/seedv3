local m = Modules.Get('heists-handler-gta5')

if not m then
    return
end

local CFG = m:CFG()

local active = {}
local regenTimers = {}

function m.IsOnDutyPolice(player)
    local character = player and player:GetCharacter()
    if not character then
        return false
    end

    for _, society in ipairs(character.societies or {}) do
        if (society.isPolice or society.schemaName == 'police') and society.inService then
            return true
        end
    end

    return false
end

function m.GetOnDutyPolice()
    local list = {}

    for _, playerId in ipairs(GetPlayers()) do
        local id = tonumber(playerId)
        local player = SEED.GetPlayer(id)

        if player and m.IsOnDutyPolice(player) then
            list[#list + 1] = id
        end
    end

    return list
end

function m.CountOnDutyPolice()
    return #m.GetOnDutyPolice()
end

function m.RequiredCops(base)
    local override = GetConvarInt('seed_heists_min_cops', -1)

    if override >= 0 then
        return override
    end

    return tonumber(base) or 0
end

SEED.AddCommand('heistcops', function(playerId, args, player, reply)
    local value = args[1]

    if value == 'off' then
        SetConvar('seed_heists_min_cops', '-1')
        return reply('Braquages : le nombre de policiers requis revient aux configs.')
    end

    local amount = math.floor(tonumber(value) or -1)
    if amount < 0 then
        return reply(('Usage : /heistcops <nombre|off> (actuel : %s)'):format(GetConvar('seed_heists_min_cops', '-1')))
    end

    SetConvar('seed_heists_min_cops', tostring(amount))
    reply(('Braquages : %d policier(s) requis pour tous les braquages.'):format(amount))
end, { help = 'Policiers requis pour tous les braquages (off = configs)', params = { { name = 'nombre', help = 'nombre ou off' } } }, { permission = 'access_admin_menu' })

function m.RewardActivityInfluence(player, coords, points)
    points = tonumber(points) or 0
    if points <= 0 or not player or not coords then
        return
    end

    local illegal = Modules.Get('illegal-core-gta5')
    local territories = Modules.Get('illegal-territories-gta5')
    local orgId = illegal and illegal.GetPlayerOrgId and illegal.GetPlayerOrgId(player)

    if not orgId or not territories or not territories.GetTerritoryAtCoords or not territories.AddActivityInfluence then
        return
    end

    local territory = territories.GetTerritoryAtCoords(coords)
    if territory then
        pcall(territories.AddActivityInfluence, territory.id, orgId, math.floor(points), true)
    end
end

function m.PayReward(player, amount, reason)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 or not player then
        return false
    end

    return player:AddCurrency(CFG.RewardedCurrency or 'black_cash', amount, reason or 'heist') ~= false
end

function m.AlertPolice(module, eventName, ...)
    local officers = m.GetOnDutyPolice()

    if #officers > 0 then
        module:EmitClients(eventName, officers, ...)
    end

    return officers
end

function m.PlainCoords(v)
    if not v then
        return nil
    end

    return { x = v.x + 0.0, y = v.y + 0.0, z = v.z + 0.0, w = v.w and (v.w + 0.0) or nil }
end

function m.ToVec3(v)
    if not v or not v.x then
        return nil
    end

    return vector3(v.x + 0.0, v.y + 0.0, v.z + 0.0)
end

function m.ToVec4(v)
    if not v or not v.x then
        return nil
    end

    return vector4(v.x + 0.0, v.y + 0.0, v.z + 0.0, (v.w or 0.0) + 0.0)
end

function m.SeedEditorNodes(flagId, folderLabel, nodeType, build)
    CreateThread(function()
        local deadline = GetGameTimer() + 90000

        while GetGameTimer() < deadline do
            local editor = Modules.Get('world-editor')
            local store = editor and editor.Store

            if store and store.ready and DB and DB.IsReady and DB.IsReady() then
                if DB.Get('heists_seed', flagId) then
                    return
                end

                if #(store.GetNodesOfType(nodeType) or {}) > 0 then
                    DB.Set('heists_seed', flagId, { id = flagId, at = os.time(), added = 0 })
                    return
                end

                local ok, list = pcall(build)
                if not ok then
                    IO.Warn(('heists: default %s not added: %s'):format(nodeType, tostring(list)))
                    return
                end

                local folderId = nil
                for id, folder in pairs(store.GetFolders() or {}) do
                    if folder.name == folderLabel then
                        folderId = folder.id or id
                    end
                end

                if not folderId and #list > 0 then
                    folderId = DB.GenerateId()
                    store.SaveFolderRecord({
                        id = folderId, name = folderLabel, parentId = nil, permissions = {}, version = 1,
                        createdAt = os.time(), updatedAt = os.time(), createdBy = 'system',
                    })
                end

                for _, entry in ipairs(list) do
                    store.SaveNode({
                        id = DB.GenerateId(), nodeType = nodeType, folderId = folderId, label = entry.label,
                        disabled = false, version = 1, values = entry.values,
                        createdAt = os.time(), updatedAt = os.time(), createdBy = 'system', lastActor = 'system',
                    })
                end

                DB.Set('heists_seed', flagId, { id = flagId, at = os.time(), added = #list })

                if #list > 0 then
                    if editor.Init and editor.Init.Invalidate then
                        editor.Init.Invalidate(nodeType)
                    end

                    IO.Info(('heists: %d default %s node(s) added to the world editor'):format(#list, nodeType))
                end

                return
            end

            Wait(1000)
        end
    end)
end

function m.WatchEditorNodes(nodeType, onAdded, onRemoved)
    local known = {}

    local function refresh()
        local editor = Modules.Get('world-editor')
        if not editor or not editor.GetNodesOfType then
            return
        end

        local seen = {}

        for _, node in ipairs(editor.GetNodesOfType(nodeType) or {}) do
            local id = node.nodeId or node.id

            if id and not node.nodeDisabled then
                seen[id] = true

                local encoded, signature = pcall(json.encode, node)
                if not encoded then
                    signature = id
                end
                if known[id] ~= signature then
                    if known[id] then
                        pcall(onRemoved, id)
                    end

                    known[id] = signature

                    local ok, err = pcall(onAdded, node)
                    if not ok then
                        IO.Warn(('heists: %s node %s: %s'):format(nodeType, id, tostring(err)))
                    end
                end
            end
        end

        for id in pairs(known) do
            if not seen[id] then
                known[id] = nil
                pcall(onRemoved, id)
            end
        end
    end

    CreateThread(function()
        Wait(5000)

        while true do
            refresh()
            Wait(30000)
        end
    end)
end

local function syncGlobalState()
    local value = {}

    for name in pairs(active) do
        value[name] = true
    end

    GlobalState.ActiveHeists = value
end

function m.IsHeistActive(name)
    return active[name] ~= nil
end

local function notifyPolice(heist)
    local officers = m.GetOnDutyPolice()
    heist.notifiedPoliceOfficers = officers

    if #officers > 0 then
        m:EmitClients('startHeistNotify', officers, heist.name)
    end
end

function m.ResetHeist(name)
    local heist = m.heists[name]

    regenTimers[name] = nil

    if not active[name] then
        return false
    end

    active[name] = nil
    syncGlobalState()

    if heist then
        heist.nextLaunchTimer = -1
        heist:emit('shouldRegenerate')
    end

    return true
end

local function missingItem(heist, player)
    for _, item in ipairs(heist.itemsNeeded or {}) do
        local name = item[1] or item.name
        local amount = tonumber(item[2] or item.amount) or 1

        if name and player:GetItemCount(name) < amount then
            local itemDef = SEED.GetItem(name)
            return itemDef and itemDef.label or name
        end
    end

    return nil
end

function m.StartHeist(player, name)
    local heist = m.heists[name]
    if not heist then
        return false, nil
    end

    if active[name] then
        return false, 'Ce braquage est déjà en cours.'
    end

    local now = GetGameTimer()
    if heist.nextLaunchTimer and heist.nextLaunchTimer > now then
        local minutes = math.ceil((heist.nextLaunchTimer - now) / 60000)
        return false, ('Revenez plus tard (%d min).'):format(minutes)
    end

    if m.IsOnDutyPolice(player) then
        return false, 'Vous ne pouvez pas braquer en service.'
    end

    local cops = m.CountOnDutyPolice()
    local required = m.RequiredCops(heist.minCopsToStart)
    if cops < required then
        return false, ('Il faut au moins %d policier(s) en service.'):format(required)
    end

    local missing = missingItem(heist, player)
    if missing then
        return false, ('Il vous manque : %s'):format(missing)
    end

    local delay = CFG.RegenerationDelay or 30 * 60 * 1000

    active[name] = { startedAt = now, startedBy = player.source, regenerateAt = now + delay }
    heist.nextLaunchTimer = now + math.max(delay, tonumber(heist.nextLaunchDelay) or 0)
    syncGlobalState()

    heist:emit('serverStarted', player)
    notifyPolice(heist)

    local logs = Modules.Get('logs')
    if logs and logs.Write then
        pcall(logs.Write, 'heists.start', '${actor} - ${heist}', { actor = player:GetName(), heist = name })
    end

    local token = (regenTimers[name] or 0) + 1
    regenTimers[name] = token

    SEED.SetTimeout(delay, function()
        if regenTimers[name] == token then
            m.ResetHeist(name)
        end
    end)

    return true, ('Braquage lancé : %s'):format(heist.label or name)
end

m:OnNetCb('startHeist', function(playerId, reply, name)
    local player = SEED.GetPlayer(playerId)
    if not player or not player:GetCharacter() then
        return reply(false)
    end

    local heist = m.heists[name]
    if not heist then
        return reply(false)
    end

    local ped = GetPlayerPed(playerId)
    local startPed = heist.interactions and heist.interactions['start'] and heist.interactions['start'].ped
    if ped and ped ~= 0 and startPed and startPed.coords then
        local c = startPed.coords
        if #(GetEntityCoords(ped) - vector3(c.x, c.y, c.z)) > 15.0 then
            return reply(false)
        end
    end

    local ok, message = m.StartHeist(player, name)
    reply(ok, message)
end)

m:OnNet('cancelHeist', function(playerId, name)
    local player = SEED.GetPlayer(playerId)
    if not player or not (m.IsOnDutyPolice(player) or player:HasPermission('access_admin_menu')) then
        return
    end

    local heist = m.heists[name]
    if heist and m.ResetHeist(name) then
        player:Notify(('Braquage terminé : %s'):format(heist.label or name))
    end
end)

m:OnNet('acceptHeistNotify', function(playerId, name)
    local player = SEED.GetPlayer(playerId)
    local heist = m.heists[name]
    if not player or not heist or not heist.notifiedPoliceOfficers then
        return
    end

    for _, officerId in ipairs(heist.notifiedPoliceOfficers) do
        if officerId ~= playerId then
            local officer = SEED.GetPlayer(officerId)
            if officer then
                officer:Notify(('%s se rend sur le braquage : %s'):format(player:GetName(), heist.label or name))
            end
        end
    end
end)

local function sendActiveTo(player)
    if not m.IsOnDutyPolice(player) then
        return
    end

    local names = {}
    for name in pairs(active) do
        local heist = m.heists[name]
        names[#names + 1] = name

        if heist then
            heist.notifiedPoliceOfficers = heist.notifiedPoliceOfficers or {}
            table.insert(heist.notifiedPoliceOfficers, player.source)
        end
    end

    if #names > 0 then
        m:EmitClient('addHeistsNotifications', player.source, names)
    end
end

SEED.On('player:characterSelected', function(player)
    SEED.SetTimeout(5000, function()
        if SEED.GetPlayer(player.source) then
            sendActiveTo(player)
        end
    end)
end)

m:OnStart(function()
    GlobalState.ActiveHeists = {}
end)

SEED.AddCommand('resetheist', function(playerId, args, player, reply)
    local name = args[1]
    if not name or not m.heists[name] then
        local names = {}
        for heistName in pairs(m.heists) do
            names[#names + 1] = heistName
        end

        return reply(('Braquages : %s'):format(table.concat(names, ', ')))
    end

    m.ResetHeist(name)
    m.heists[name].nextLaunchTimer = -1
    reply(('Braquage %s réinitialisé.'):format(name))
end, { help = 'Réinitialise un braquage', params = { { name = 'nom', help = 'nom du braquage' } } }, { permission = 'access_admin_menu' })
