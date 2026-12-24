--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local ownedItems = {}

function SEED.Thread(threadFunction)
    CreateThread(threadFunction)
end

function SEED.ThreadNow(threadFunction)
    Citizen.CreateThreadNow(threadFunction)
end

function SEED.WakeThread(body)
    local running = false

    return function()
        if running then
            return
        end

        running = true

        CreateThread(function()
            local ok, err = xpcall(body, debug.traceback)

            running = false

            if not ok then
                IO.Error(('SEED.WakeThread body failed: %s'):format(tostring(err)))
            end
        end)
    end
end

do
    local eventManager = EventBase()

    function SEED.RemoveListener(eventName, fn)
        eventManager:removeListener(eventName, fn)
    end

    function SEED.RemoveListeners(eventName)
        eventManager:removeListeners(eventName)
    end

    function SEED.On(eventName, eventRoutine)
        return eventManager:on(eventName, eventRoutine)
    end

    function SEED.Once(eventName, eventRoutine)
        return eventManager:once(eventName, eventRoutine)
    end

    function SEED.EmitSync(eventName, ...)
        local ok, err = xpcall(eventManager.emitSync, debug.traceback, eventManager, eventName, ...)

        if not ok then
            IO.Error(('SEED.EmitSync %s failed:\n%s'):format(tostring(eventName), tostring(err)))
        end
    end

    function SEED.Emit(eventName, ...)
        local ok, err = xpcall(eventManager.emit, debug.traceback, eventManager, eventName, ...)

        if not ok then
            IO.Error(('SEED.Emit %s failed:\n%s'):format(tostring(eventName), tostring(err)))
        end
    end

end

if IS_GTA5 then

    local LANGUAGES_CODES_PER_LANGUAGE_ID = {
        [0] = 'en-US',
        [1] = 'fr-FR',
        [2] = 'de-DE',
        [3] = 'it-IT',
        [4] = 'es-ES',
        [5] = 'pt-BR',
        [6] = 'pl-PL',
        [7] = 'ru-RU',
        [8] = 'ko-KR',
        [9] = 'zh-TW',
        [10] = 'ja-JP',
        [11] = 'es-MX',
        [12] = 'zh-CN'
    }

    local FALLBACK_LANGUAGE = 'fr-FR'

    function SEED.GetLanguageCode()
        if IS_SERVER then
            return GetConvar('locale', FALLBACK_LANGUAGE)
        end

        return LANGUAGES_CODES_PER_LANGUAGE_ID[GetCurrentLanguage()] or FALLBACK_LANGUAGE
    end

    local languageCode = SEED.GetLanguageCode()

    function SEED.RunResourceLangScript(resourceName)
        local filePath = ('lang/%s.lua'):format(languageCode)
        local code = LoadResourceFile(resourceName, filePath)

        if not code and languageCode ~= FALLBACK_LANGUAGE then
            filePath = ('lang/%s.lua'):format(FALLBACK_LANGUAGE)
            code = LoadResourceFile(resourceName, filePath)
        end

        if not code or #code == 0 then
            return
        end

        local env = {
            pairs = pairs,
            ipairs = ipairs,
            next = next,
            type = type,
            tonumber = tonumber,
            tostring = tostring,
            AddTextEntry = IS_SERVER and SEED.AddTextEntry or AddTextEntry,
            AddTextEntryByHash = IS_SERVER and SEED.AddTextEntryByHash or AddTextEntryByHash,
        }

        local chunk, chunkError = load(code, ('@%s/%s'):format(resourceName, filePath), 't', env)
        if not chunk then
            IO.Warn(('labels: failed to compile %s from resource %s: %s'):format(filePath, resourceName, chunkError))
            return
        end

        local ok, runError = pcall(chunk)
        if not ok then
            IO.Warn(('labels: error running %s from resource %s: %s'):format(filePath, resourceName, runError))
            return
        end
    end
end

function SEED.GetResourcesStartOrder()
    return SEED.ResourcesStartOrder or {}
end

if IS_SERVER then
    local function listDir(resourceName, relativeDir)
        local dirPath
        if relativeDir == "" then
            dirPath = ("@%s/"):format(resourceName)
        else
            dirPath = ("@%s/%s"):format(resourceName, relativeDir)
        end

        ---@diagnostic disable-next-line: undefined-field
        local ok, entries = pcall(io.readdir, dirPath)
        if not ok or entries == nil then
            return nil
        end

        if type(entries) == "table" then
            return entries
        end

        local names = {}
        local okLines, iter = pcall(entries.lines, entries)
        if okLines and iter then
            for name in iter do
                names[#names + 1] = name
            end
        end

        if entries.close then
            pcall(entries.close, entries)
        end

        return names
    end

    local function isDirListing(subEntries)
        return subEntries ~= nil and #subEntries > 0
    end

    local DIR_LISTINGS = {}

    AddEventHandler('onResourceStop', function(resourceName)
        DIR_LISTINGS[resourceName] = nil
    end)

    local function listDirCached(listings, resourceName, relativeDir)
        local cached = listings[relativeDir]
        if cached ~= nil then
            return cached or nil, false
        end

        local entries = listDir(resourceName, relativeDir)
        listings[relativeDir] = entries or false
        return entries, true
    end

    local function walkPattern(resourceName, relativeDir, patternParts, pi, results, seen, walkState, preEntries)
        local entries = preEntries or listDirCached(walkState.listings, resourceName, relativeDir)
        if not entries then
            return
        end

        local seg = patternParts[pi]
        local isLast = pi == #patternParts

        if seg == "**" and not isLast then
            walkPattern(resourceName, relativeDir, patternParts, pi + 1, results, seen, walkState, entries)
        end

        for i = 1, #entries do
            local entry = entries[i]
            local entryPath = relativeDir == "" and entry or (relativeDir .. "/" .. entry)
            local subEntries, fromDisk = listDirCached(walkState.listings, resourceName, entryPath)
            local isDir = isDirListing(subEntries)

            if fromDisk then
                walkState.reads = walkState.reads + 1
                if walkState.yields and walkState.reads % 128 == 0 then
                    Wait(0)
                end
            end

            if seg == "**" then
                if isDir then
                    walkPattern(resourceName, entryPath, patternParts, pi, results, seen, walkState, subEntries)
                elseif isLast and not seen[entryPath] then
                    seen[entryPath] = true
                    results[#results + 1] = entryPath
                end
            elseif isDir then
                if not isLast and Files.SegmentMatch(seg, entry) then
                    walkPattern(resourceName, entryPath, patternParts, pi + 1, results, seen, walkState, subEntries)
                end
            elseif isLast and Files.SegmentMatch(seg, entry) then
                if not seen[entryPath] then
                    seen[entryPath] = true
                    results[#results + 1] = entryPath
                end
            end
        end
    end

    local function resolveGlob(resourceName, pattern, allowYield)
        local listings = DIR_LISTINGS[resourceName]
        if not listings then
            listings = {}
            DIR_LISTINGS[resourceName] = listings
        end

        local results = {}
        walkPattern(resourceName, "", Files.Split(pattern), 1, results, {}, { reads = 0, yields = allowYield == true, listings = listings })
        table.sort(results)
        return results
    end

    local pendingResolvedUpdates = nil

    local function queueResolvedFilesUpdate(resourceName)
        local pending = pendingResolvedUpdates
        if not pending then
            pending = {}
            pendingResolvedUpdates = pending
        end

        local delta = pending[resourceName]
        if not delta then
            delta = {}
            pending[resourceName] = delta
        end

        return delta
    end

    function SEED.FlushResolvedFilesUpdates()
        local updates = pendingResolvedUpdates
        if not updates then
            return
        end

        pendingResolvedUpdates = nil

        if GetNumPlayerIndices() > 0 then
            SEED.EmitClient('resolvedFilesUpdate', -1, updates)
        end
    end

    function SEED.ResolveFilePath(resourceName, filePath, replicated, allowYield)
        filePath = Files.Normalize(filePath)

        local filePaths = SEED.ResolvedFilePaths[resourceName]
        if not filePaths then
            filePaths = {}
            SEED.ResolvedFilePaths[resourceName] = filePaths
        end

        local files = filePaths[filePath]
        if files then
            return files
        end

        if not Files.HasGlob(filePath) then
            files = { filePath }
            filePaths[filePath] = files
            return files
        end

        files = resolveGlob(resourceName, filePath, allowYield)
        filePaths[filePath] = files

        if replicated then
            local tree = SEED.ReplicatedResolvedFilePaths[resourceName]
            local createdTree = false
            if not tree then
                tree = {}
                createdTree = true
                SEED.ReplicatedResolvedFilePaths[resourceName] = tree
            end

            local deltaTree = nil
            for i = 1, #files do
                if Files.TreeInsert(tree, files[i]) then
                    deltaTree = deltaTree or queueResolvedFilesUpdate(resourceName)
                    Files.TreeInsert(deltaTree, files[i])
                end
            end

            if createdTree and not deltaTree then
                queueResolvedFilesUpdate(resourceName)
            end
        end

        return files
    end
else
    ---@diagnostic disable-next-line: unused-local
    function SEED.ResolveFilePath(resourceName, filePath, replicated)
        filePath = Files.Normalize(filePath)

        if not Files.HasGlob(filePath) then
            return { filePath }
        end

        local filePaths = SEED.ResolvedFilePaths[resourceName]
        if not filePaths then
            filePaths = {}
            SEED.ResolvedFilePaths[resourceName] = filePaths
        end

        local files = filePaths[filePath]
        if files then
            return files
        end

        local tree = SEED.ReplicatedResolvedFilePaths[resourceName]
        files = tree and Files.TreeMatch(tree, filePath) or {}
        filePaths[filePath] = files

        return files
    end
end

function SEED.GetResourceMetadata(resourceName, metadataKey)
    local resourceMetadatas = RESOURCES_METADATAS[resourceName]
    if not resourceMetadatas then
        return {}
    end

    local resourceMetadata = resourceMetadatas[metadataKey]
    if not resourceMetadata then
        return {}
    end

    return resourceMetadata
end

function SEED.RegisterMetadataLoader(resourceFilter, keyFilter, valueFilter, fn)
    if resourceFilter == '' then
        resourceFilter = nil
    end

    if keyFilter == '' then
        keyFilter = nil
    end

    if valueFilter == '' then
        valueFilter = nil
    end

    RESOURCES_METADATAS_LOADERS[#RESOURCES_METADATAS_LOADERS + 1] = {
        resourceFilter = resourceFilter,
        keyFilter = keyFilter,
        valueFilter = valueFilter,
        fn = fn
    }

    SEED.ThreadNow(function()
        local function continueMetadata(resourceName, metadataKey, resourceMetadata)
            for i = 1, #resourceMetadata do
                local metadataValues = resourceMetadata[i]

                if not valueFilter or valueFilter == metadataValues.value then
                    fn(resourceName, metadataKey, metadataValues.value, metadataValues.extra, false)
                end
            end
        end

        local function continueResource(resourceName)
            local resourceMetadatas = RESOURCES_METADATAS[resourceName]
            if not resourceMetadatas then
                return
            end

            if keyFilter then
                local resourceMetadata = resourceMetadatas[keyFilter]
                if resourceMetadata then
                    continueMetadata(resourceName, keyFilter, resourceMetadata)
                end
            else
                for key, resourceMetadata in pairs(resourceMetadatas) do
                    continueMetadata(resourceName, key, resourceMetadata)
                end
            end
        end

        if resourceFilter then
            continueResource(resourceFilter)
        else
            for i = 1, #SEED.ResourcesStartOrder do
                continueResource(SEED.ResourcesStartOrder[i])
            end
        end

        if IS_SERVER then
            SEED.FlushResolvedFilesUpdates()
        end
    end)
end

do
    local pendingByResource = {}

    local function processEntry(entry)
        local files = SEED.ResolveFilePath(entry.resourceName, entry.filePath, entry.replicate, true)

        if #files == 0 and not IS_SERVER and Files.HasGlob(entry.filePath)
            and SEED.ReplicatedResolvedFilePaths[entry.resourceName] == nil then
            local bucket = pendingByResource[entry.resourceName]
            if not bucket then
                bucket = {}
                pendingByResource[entry.resourceName] = bucket
            end
            bucket[#bucket + 1] = entry
        end

        for i = 1, #files do
            local ok, loaderError = pcall(entry.fn, entry.resourceName, entry.fileType, files[i])
            if not ok then
                IO.Warn(('data file loader failed on %s from resource %s: %s'):format(files[i], entry.resourceName, tostring(loaderError)))
            end
        end
    end

    if not IS_SERVER then
        SEED.On('resolvedFilesUpdated', function(resourceName)
            if resourceName then
                local bucket = pendingByResource[resourceName]
                if bucket then
                    pendingByResource[resourceName] = nil
                    for i = 1, #bucket do
                        processEntry(bucket[i])
                    end
                end
            else
                local buckets = pendingByResource
                pendingByResource = {}

                for _, bucket in pairs(buckets) do
                    for i = 1, #bucket do
                        processEntry(bucket[i])
                    end
                end
            end
        end)
    end

    function SEED.RegisterDataFileLoader(fileTypes, onFile, options)
        local replicate = not options or options.replicate ~= false
        local metadataKey = options and options.key or 'data_file'

        for i = 1, #fileTypes do
            local fileType = fileTypes[i]

            SEED.RegisterMetadataLoader(nil, metadataKey, fileType, function(resourceName, _, _, metadataExtra)
                if type(metadataExtra) ~= 'string' or metadataExtra == '' then
                    return
                end

                processEntry({
                    resourceName = resourceName,
                    fileType = fileType,
                    filePath = metadataExtra,
                    replicate = replicate,
                    fn = onFile
                })
            end)
        end
    end

    function SEED.LoadDataFile(resourceName, fileType, filePath, onFile)
        SEED.ThreadNow(function()
            processEntry({
                resourceName = resourceName,
                fileType = fileType,
                filePath = filePath,
                replicate = true,
                fn = onFile
            })

            if IS_SERVER then
                SEED.FlushResolvedFilesUpdates()
            end
        end)
    end
end

function SEED.RegisterItem(name, label, options)
    local item = SEED.Classes.Item(name, label, options)
    SEED.Items[name] = item
    SEED.EmitSync('itemRegistered', item)
    return item
end

function SEED.BackupItem(item)
    if SEED.ItemsBackup[item.name] then
        return
    end

    SEED.ItemsBackup[item.name] = {
        category = item.category,
        name = item.name,
        icon = item.icon,
        label = item.label,
        description = item.description,
        weight = item.weight,
        isUnique = item.isUnique,
        limit = item.limit,
        objectModel = item.objectModel,
        objectModelKey = item.objectModelKey,
        handPlacement = item.handPlacement,
        consumableAnim = item.consumableAnim,
        canRemove = item.canRemove,
        isIllegal = item.isIllegal,
        preset = item.preset
    }
end

function SEED.RemoveItemBackup(name)
    SEED.ItemsBackup[name] = nil
end

function SEED.RestoreItem(name)
    local itemData = SEED.ItemsBackup[name]
    if not itemData then
        return nil
    end

    local item = SEED.Items[name]
    if not item then
        return nil
    end

    item:Update({
        category = itemData.category,
        name = itemData.name,
        icon = itemData.icon,
        label = itemData.label,
        description = itemData.description,
        weight = itemData.weight,
        isUnique = itemData.isUnique,
        limit = itemData.limit,
        objectModel = itemData.objectModel,
        objectModelKey = itemData.objectModelKey,
        canRemove = itemData.canRemove,
        isIllegal = itemData.isIllegal,
        preset = itemData.preset
    })
    item.handPlacement = itemData.handPlacement
    item.consumableAnim = itemData.consumableAnim

    SEED.RemoveItemBackup(name)
    return itemData
end

function SEED.GetItem(itemName)
    assert(type(itemName) == "string", ("SEED.GetItem expects 'itemName' as a 'string'"):format(itemName))
    return SEED.Items[itemName]
end

function SEED.GetStorageSlotsBonusForRank(rank)
    for _, entry in ipairs(GlobalCFG.StorageSlotsBonusPerRank or {}) do
        if rank and entry.rank == rank and tonumber(entry.slots) then
            return math.max(0, math.tointeger(tonumber(entry.slots) // 1) or 0)
        end
    end

    return 0
end

function SEED.AddStorageSlotsBonus(slots, rank)
    if not slots or slots <= 0 then
        return slots
    end

    return slots + SEED.GetStorageSlotsBonusForRank(rank)
end

function SEED.DoesItemExist(itemName)
    return not not SEED.GetItem(itemName)
end

function SEED.RemoveItem(itemName)
    local item = SEED.Items[itemName]
    if not item then
        return
    end

    SEED.Items[itemName] = nil
    SEED.EmitSync('itemUnregistered', item)
end

function SEED.SyncOwnedItems(owner, wanted)
    local owned = ownedItems[owner]

    if not owned then
        owned = {}
        ownedItems[owner] = owned
    end

    wanted = wanted or {}

    for itemName in pairs(owned) do
        if not wanted[itemName] then
            owned[itemName] = nil
            SEED.RemoveItem(itemName)
            IO.Debug(('%s no longer declares "%s"; it has been removed from the registry.'):format(owner, itemName))
        end
    end

    for itemName, properties in pairs(wanted) do
        local item = SEED.GetItem(itemName)

        properties.label = properties.label or itemName

        if not item then
            SEED.RegisterItem(itemName, properties.label, properties)
            owned[itemName] = true
        elseif owned[itemName] then
            item:Update(properties)
        end
    end
end

function SEED.GetCurrency(currencyName)
    assert(type(currencyName) == "string", ("SEED.GetCurrency expects 'currencyName' as a 'string'"):format(currencyName))
    return GlobalCFG.Currencies[currencyName]
end

function SEED.DoesCurrencyExist(currencyName)
    return not not SEED.GetCurrency(currencyName)
end

function SEED.GetLocalizedShopTokenName()
    local shopMod = Modules.Get('shop')
    if shopMod and shopMod.TokenName then
        return shopMod.TokenName
    end
    return "Token"
end

function SEED.LocalizeSocietyGradePermission(permission, permissionsGroupId)
    local labelKeys = nil

    if permissionsGroupId then
        if permissionsGroupId == 'POLICE' then
            labelKeys = {
                [E.SGPG.POLICE.CHANGE_RADIO_ENCRYPTION] = "perms_change_radio_encryption",
                [E.SGPG.POLICE.PLACE_BRACELET] = "perms_place_bracelet",
                [E.SGPG.POLICE.UNSEAL_SEIZURE] = "perms_unseal_seizure",
                [E.SGPG.POLICE.USE_VOICE_RECORDER] = "perm_use_voice_recorder",
                [E.SGPG.POLICE.REMOVE_BRACELET] = "perms_remove_bracelet",
                [E.SGPG.POLICE.VIEW_LOCKERS] = "perms_view_lockers",
                [E.SGPG.POLICE.MANAGE_LOCKERS] = "perms_manage_lockers",
                [E.SGPG.POLICE.SEND_ALERT] = "perms_send_police_alert",
                [E.SGPG.POLICE.MANAGE_BODYCAMS] = "perms_manage_bodycams",
                [E.SGPG.POLICE.JAIL] = "perms_jail",
            }
        elseif permissionsGroupId == 'AMBULANCE' then
            labelKeys = {
                [E.SGPG.AMBULANCE.ASSIGN_WEAPON_LICENSE] = 'perms_assign_weapon_license',
                [E.SGPG.AMBULANCE.CHANGE_RADIO_ENCRYPTION] = "perms_change_radio_encryption",
                [E.SGPG.AMBULANCE.VIEW_LOCKERS] = "perms_view_lockers",
                [E.SGPG.AMBULANCE.MANAGE_LOCKERS] = "perms_manage_lockers",
            }
        elseif permissionsGroupId == 'FIREFIGHTER' then
            labelKeys = {
                [E.SGPG.FIREFIGHTER.VIEW_LOCKERS] = "perms_view_lockers",
                [E.SGPG.FIREFIGHTER.MANAGE_LOCKERS] = "perms_manage_lockers",
            }
        elseif permissionsGroupId == 'SECURITY' then
            labelKeys = {
                [E.SGPG.SECURITY.VIEW_LOCKERS] = "perms_view_lockers",
                [E.SGPG.SECURITY.MANAGE_LOCKERS] = "perms_manage_lockers",
            }
        elseif permissionsGroupId == 'REALESTATE' then
            labelKeys = {
                [E.SGPG.REALESTATE.BUILD_PROPERTY] = 'perms_build_property',
                [E.SGPG.REALESTATE.SELL_PROPERTY] = 'perms_sell_property',
                [E.SGPG.REALESTATE.MANAGE_RENTAL] = 'perms_manage_property_rental',
                [E.SGPG.REALESTATE.KICK_HOLDER] = 'perms_kick_property_holder',
                [E.SGPG.REALESTATE.DESTROY_PROPERTY] = 'perms_destroy_property',
                [E.SGPG.REALESTATE.VIEW_LOCKERS] = "perms_view_lockers",
                [E.SGPG.REALESTATE.MANAGE_LOCKERS] = "perms_manage_lockers",
            }
        elseif permissionsGroupId == 'LABEL' then
            labelKeys = {
                [E.SGPG.LABEL.PUBLISH_MUSIC] = 'perms_publish_music',
                [E.SGPG.LABEL.VIEW_LOCKERS] = "perms_view_lockers",
                [E.SGPG.LABEL.MANAGE_LOCKERS] = "perms_manage_lockers",
            }
        elseif permissionsGroupId == 'BAR' then
            labelKeys = {
                [E.SGPG.BAR.MANAGE_SERVICES] = 'perms_manage_bar_services',
                [E.SGPG.BAR.VIEW_LOCKERS] = "perms_view_lockers",
                [E.SGPG.BAR.MANAGE_LOCKERS] = "perms_manage_lockers",
            }
        elseif permissionsGroupId == 'VEHICLE_DEALER' then
            labelKeys = {
                [E.SGPG.VEHICLE_DEALER.SET_SALE_PERCENTAGE] = 'perms_set_sale_percentage',
            }
        elseif permissionsGroupId == 'GOVERNMENT' then
            labelKeys = {
                [E.SGPG.GOVERNMENT.SEND_ALERT] = 'perms_send_police_alert',
                [E.SGPG.GOVERNMENT.VIEW_LOCKERS] = "perms_view_lockers",
                [E.SGPG.GOVERNMENT.MANAGE_LOCKERS] = "perms_manage_lockers",
            }
        elseif permissionsGroupId == 'COMPANY' then
            labelKeys = {
                [E.SGPG.COMPANY.VIEW_LOCKERS] = "perms_view_lockers",
                [E.SGPG.COMPANY.MANAGE_LOCKERS] = "perms_manage_lockers",
            }
        elseif permissionsGroupId == 'VILLAGE' then
            labelKeys = {
                [E.SGPG.VILLAGE.USE_BELL] = 'perms_use_bell',
                [E.SGPG.VILLAGE.RETREAT] = 'perms_retreat'
            }
        elseif permissionsGroupId == 'MISSION_OFFICE' then
            labelKeys = {
                [E.SGPG.MISSION_OFFICE.CREATE_MISSION] = 'perms_create_mission',
                [E.SGPG.MISSION_OFFICE.ASSIGN_MISSION] = 'perms_assign_mission',
                [E.SGPG.MISSION_OFFICE.MANAGE_MISSION] = 'perms_manage_mission',
                [E.SGPG.MISSION_OFFICE.SHOW_ALL_MISSION] = 'perms_show_all_mission',
            }
        end
    else
        labelKeys = {
            [E.SGPermissions.MANAGE_GRADES] = 'perms_manage_grades',
            [E.SGPermissions.MANAGE_MEMBERS] = 'perms_manage_members',
            [E.SGPermissions.MANAGE_TREASURY] = 'perms_manage_treasury',
            [E.SGPermissions.ACCESS_GARAGE] = 'perms_access_garage',
            [E.SGPermissions.ACCESS_WEAPONS] = 'perms_access_weapons',
            [E.SGPermissions.ACCESS_ITEMS] = 'perms_access_items',
            [E.SGPermissions.MANAGE_VEHICLES] = 'perms_manage_vehicles',
            [E.SGPermissions.MANAGE_PROPERTIES] = 'perms_manage_properties',
            [E.SGPermissions.MANAGE_BILLBOARDS] = 'perms_manage_billboards',
            [E.SGPermissions.RESET_SERVICES] = 'perms_reset_services',
            [E.SGPermissions.MANAGE_OUTFITS] = 'perms_manage_outfits',
            [E.SGPermissions.MANAGE_BILL_PRESETS] = 'perms_manage_bill_presets',
        }
    end

    return i18nU(labelKeys[permission])
end

function SEED.GetSkillStageByPoints(points)
    local lastStagePoints = 0

    for minPoints in pairs(GlobalCFG.SkillsStages) do
        if points >= minPoints and minPoints > lastStagePoints then
            lastStagePoints = minPoints
        end
    end

    return GlobalCFG.SkillsStages[lastStagePoints], lastStagePoints
end

function SEED.LocalizeCurrency(amount, currencyName, symbol)
    currencyName = currencyName or 'cash'

    local currency = SEED.GetCurrency(currencyName)
    if not currency then
        return ('Currency %s not found'):format(currencyName)
    end

    if currency.localeDivisor then
        amount = amount / currency.localeDivisor
    end

    local localizedAmount = Utils.Math.GroupDigits(amount)

    if symbol then
        localizedAmount = ('%s %s'):format(localizedAmount, currency.symbol)
    end

    return localizedAmount
end

function SEED.LocalizeShopToken(amount)
    return Utils.Math.GroupDigits(amount)
end

if IS_SERVER then
    function SEED.SendChatMessage(playerId, msg, author, color)
        TriggerClientEvent('chat:addMessage', playerId, { color = color or { 0, 0, 0 }, args = { author or 'SYSTEME', msg or '' } })
    end
else
    function SEED.AddChatMessage(msg, author, color)
        TriggerEvent('chat:addMessage', { color = color or { 0, 0, 0 }, args = { author or 'SYSTEME', msg or '' } })
    end
end

local makeRegisterCommandFn = nil

if IS_SERVER then
    makeRegisterCommandFn = function(command)
        return function(playerId, args, rawCommand)
            local cmdSuggestion = command.suggestion
            if cmdSuggestion and cmdSuggestion.rawArgs then
                args = rawCommand:sub(command.name:len() + 1)
            end

            if playerId > 0 then
                local player = SEED.GetPlayer(playerId)
                if not player then
                    return
                end

                if not command:CanAPlayerRun() then
                    return
                end

                if not command:CanPlayerRun(player) then
                    SEED.SendChatMessage(playerId, i18n('not_enough_permissions'))
                    return
                end

                if type(args) == 'table' and not command:CheckArguments(args) then
                    return
                end

                if command.permissions.permission then
                    local staffMode = player:GetSession('staffMode')
                    if not staffMode and not player:HasPermission('bypass_staff_mode') and not command.permissions.noStaffMode then
                        player:RPC('Notification', i18n('core_staff_mode_required'))
                        return
                    end

                    local logs = Modules.Get("logs")

                    if logs then
                        logs.Write('staff.command', '${actor} a utilisé la commande ${command}', {
                            actor = player,
                            command = ('/%s %s'):format(command.name, type(args) == 'table' and table.concat(args, ' ') or tostring(args or ''))
                        })
                    end
                end

                command:Run(playerId, args, player, function(msg)
                    SEED.SendChatMessage(playerId, msg)
                end)
            else
                if not command:CanConsoleRun() then
                    return
                end

                if type(args) == 'table' and not command:CheckArguments(args) then
                    SEED.Emit("command:incorrectArguments", playerId, args, #args)
                    return
                end

                command:Run(playerId, args, nil, function(msg)
                    IO.Warn(msg)
                end)
            end
        end
    end
else
    makeRegisterCommandFn = function(command)
        return function(playerId, args, rawCommand)
            local cmdSuggestion = command.suggestion
            if cmdSuggestion and cmdSuggestion.rawArgs then
                args = rawCommand:sub(command.name:len() + 1)
            end

            local player = CPlayer
            if not player then
                return
            end

            if not command:CanAPlayerRun() then
                return
            end

            if not command:CanPlayerRun(player) then
                SEED.AddChatMessage(i18n('not_enough_permissions'))
                return
            end

            if type(args) == 'table' and not command:CheckArguments(args) then
                return
            end

            if command.permissions.permission then
                local adminMod = Modules.Get('admin')
                if not command.permissions.noStaffMode and not adminMod.IsInStaffMode() then
                    player:RPC('Notification', i18n('core_staff_mode_required'))
                    return
                end
            end

            command:Run(playerId, args, player, function(msg)
                SEED.AddChatMessage(msg)
            end)
        end
    end
end

function SEED.AddCommand(name, handler, suggestion, permissions)
    local command = SEED.Classes.Command(name, handler, suggestion, permissions)
    SEED.Commands[name] = command

    local commandSuggestion = command.suggestion
    if commandSuggestion then
        SEED.CommandsSuggestions[#SEED.CommandsSuggestions + 1] = {
            name = ('/%s'):format(name),
            help = commandSuggestion.help,
            params = commandSuggestion.params
        }
    end

    RegisterCommand(name, makeRegisterCommandFn(command), false)

    return command
end

SEED.PositionManager = {}

function SEED.PositionManager.Adding(input, position)
    if table.type(input) ~= 'array' then
        for _key, _value in pairs(input) do
            if _value.position >= position then
                _value.position = _value.position + 1
            end
        end

        return
    end

    for i = 1, #input do
        local _value = input[i]
        if _value.position >= position then
            _value.position = _value.position + 1
        end
    end
end

function SEED.PositionManager.Removed(input, position)
    if table.type(input) ~= 'array' then
        for _key, _value in pairs(input) do
            if _value.position > position then
                _value.position = _value.position - 1
            end
        end

        return
    end

    for i = 1, #input do
        local _value = input[i]
        if _value.position > position then
            _value.position = _value.position - 1
        end
    end
end

function SEED.PositionManager.GetSorted(input)
    local sortedInput = {}

    if table.type(input) == 'array' then
        for i = 1, #input do
            sortedInput[i] = input[i]
        end
    else
        for key, value in pairs(input) do
            sortedInput[#sortedInput + 1] = value
        end
    end

    table.sort(sortedInput, function(a, b)
        if a.position == b.position then
            return a.id < b.id
        end

        return a.position < b.position
    end)

    return sortedInput
end

function SEED.PositionManager.UpdatePosition(input, id, position, isSortedInput)
    local sortedInput = isSortedInput and input or SEED.PositionManager.GetSorted(input)

    for i = 1, #sortedInput do
        local value = sortedInput[i]
        if value.id == id then
            table.insert(sortedInput, position + 1, table.remove(sortedInput, i))
        end
    end

    for i = 1, #sortedInput do
        sortedInput[i].position = i - 1
    end
end

function SEED.PositionManager.UpdatePositions(input, updates, isSortedInput)
    local sortedInput = isSortedInput and input or SEED.PositionManager.GetSorted(input)

    for i = 1, #sortedInput do
        local value = sortedInput[i]
        if updates[value.id] then
            table.insert(sortedInput, updates[value.id] + 1, table.remove(sortedInput, i))
        end
    end

    for i = 1, #sortedInput do
        sortedInput[i].position = i - 1
    end
end

function SEED.PositionManager.UpdateAllPositions(input, updates, isSortedInput)
    if table.type(input) ~= 'array' then
        if table.type(updates) == 'array' then
            for i = 1, #updates do
                local value = updates[i]
                if input[value[1]] then
                    input[value[1]].position = value[2]
                end
            end
        else
            for key, value in pairs(input) do
                if updates[value.id] then
                    value.position = updates[value.id]
                end
            end
        end

        return
    end

    if table.type(updates) == 'array' then
        local updatesById = {}

        for i = 1, #updates do
            updatesById[updates[i][1]] = updates[i][2]
        end

        for i = 1, #input do
            local value = input[i]
            if updatesById[value.id] then
                value.position = updatesById[value.id]
            end
        end
    else
        for i = 1, #input do
            local value = input[i]
            if updates[value.id] then
                value.position = updates[value.id]
            end
        end
    end

    if isSortedInput then
        table.sort(input, function(a, b)
            if a.position == b.position then
                return a.id < b.id
            end

            return a.position < b.position
        end)
    end
end

function SEED.SecondsToLocalizedString(seconds, minUnits, noZeros)
    minUnits = minUnits or 2

    local days = math.floor(seconds / (60 * 60 * 24))
    local hours = math.floor((seconds % (60 * 60 * 24)) / (60 * 60))
    local minutes = math.floor((seconds % (60 * 60)) / 60)
    seconds = math.ceil(seconds % 60)

    local unitsAdded = 0
    local sexyDateStr, sexyDateStrLen = '', 0

    if days > 0 then
        sexyDateStr = sexyDateStr .. i18n(days > 1 and 'core_time_days' or 'core_time_day', days)
        unitsAdded += 1
    end

    sexyDateStrLen = sexyDateStr:len()
    if hours > 0 or (not noZeros and sexyDateStrLen > 0) then
        sexyDateStr = ('%s%s%s'):format(sexyDateStr, sexyDateStrLen > 0 and ' ' or '', i18n(hours > 1 and 'core_time_hours' or 'core_time_hour', hours))
        unitsAdded += 1
    end

    sexyDateStrLen = sexyDateStr:len()
    if (minutes > 0 or (not noZeros and sexyDateStrLen > 0)) and unitsAdded < minUnits then
        sexyDateStr = ('%s%s%s'):format(sexyDateStr, sexyDateStrLen > 0 and ' ' or '', i18n(minutes > 1 and 'core_time_minutes' or 'core_time_minute', minutes))
        unitsAdded += 1
    end

    sexyDateStrLen = sexyDateStr:len()
    if unitsAdded < minUnits then
        sexyDateStr = ('%s%s%s'):format(sexyDateStr, sexyDateStrLen > 0 and ' ' or '', i18n(seconds > 1 and 'core_time_seconds' or 'core_time_second', seconds))
        unitsAdded += 1
    end

    return sexyDateStr
end

local DAYS_IN_MONTHS = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
function SEED.FormatSecondsToDate(seconds, utcOffset)
    utcOffset = utcOffset or 0

    local secondsPerMinute = 60
    local secondsPerHour = 60 * secondsPerMinute
    local secondsPerDay = 24 * secondsPerHour

    local adjustedSeconds = seconds + (utcOffset * secondsPerHour)

    local daySeconds = adjustedSeconds % secondsPerDay
    local hours = math.floor(daySeconds / secondsPerHour)
    local minutes = math.floor((daySeconds % secondsPerHour) / secondsPerMinute)

    local days = math.floor(adjustedSeconds / secondsPerDay)
    local year = 1970

    for i = 1970, 2050 do
        local daysInYear = 365
        if (i % 4 == 0 and i % 100 ~= 0) or (i % 400 == 0) then
            daysInYear = 366
        end

        if days < daysInYear then
            year = i
            break
        end

        days = days - daysInYear
    end

    if (year % 4 == 0 and year % 100 ~= 0) or (year % 400 == 0) then
        DAYS_IN_MONTHS[2] = 29
    end

    local month = 1
    while days >= DAYS_IN_MONTHS[month] do
        days = days - DAYS_IN_MONTHS[month]
        month = month + 1
    end

    local day = days + 1

    return string.format("%02d/%02d %02d:%02d", day, month, hours, minutes)
end

local TimeoutCallbacksIID = IID.NewFactory(1, 0xFFFFFFFF)

function SEED.SetTimeout(msec, cb)
    local id = TimeoutCallbacksIID:NextId()

    Citizen.SetTimeout(msec, function()
        if SEED.CancelledTimeouts[id] then
            SEED.CancelledTimeouts[id] = nil
            return
        end

        cb()
    end)

    return id
end

function SEED.ClearTimeout(id)
    SEED.CancelledTimeouts[id] = true
end

function SEED.GetCurrentMapInfo()
    return GlobalCFG.Maps[MAP]
end

function SEED.DefaultColor()
    return E.Colors["Default"]
end

DefaultColor = SEED.DefaultColor

function SEED.Color(colorName)
    return E.Colors[colorName]
end

Color = SEED.Color

function SEED.RAGE_DefaultColor()
    return rageE.Colors["Default"]
end

RAGE_DefaultColor = SEED.RAGE_DefaultColor

function SEED.RAGE_Color(colorName)
    return rageE.Colors[colorName]
end

RAGE_Color = SEED.RAGE_Color

function SEED.RAGE_NewLine()
    return rageE.Colors["NewLine"]
end

RAGE_NewLine = SEED.RAGE_NewLine

function SEED.RAGE_Bold()
    return rageE.Colors["Bold"]
end

RAGE_Bold = SEED.RAGE_Bold

function SEED.GetTheme()
    return SEED.Theme
end
