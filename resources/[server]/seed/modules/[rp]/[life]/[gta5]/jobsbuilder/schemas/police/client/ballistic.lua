--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('police')
local CFG = s:Get('cfg')

local weaponsMod = Modules.Get('weapons')

local target = Modules.Get('target')

local entityStreamer = Modules.Get('entity-streamer')

local NEXT_GUNSHOT_DELAY <const> = 200

local casings = {}
local lastShotTimer = 0

local evidenceAnalysisMenu
local evidencesBagsListMenu
local confirmationMenu

m.weaponWarrantsMenu = nil

local function getRandomBulletCoordsOffset()
    local min, max = CFG.CasingDispersion.min, CFG.CasingDispersion.max
    local x, y = min + math.random() * (max - min), min + math.random() * (max - min)
    return vec2(x, y)
end

local function sanitizeString(str)
    if type(str) ~= "string" then return str end
    return str:gsub("[%z&<>'\"/`]", "")
end

local function selectCasingEvidenceBag(markEmptyEvidencesBags)
    local p = promise.new()
    local selectedEvidenceBagItemUid = nil

    local characterEvidencesBags = CPlayer.GetCharacterInventory():GetItems(s.EvidenceBagItemName)
    evidencesBagsListMenu:Reset()
    for i = 1, #characterEvidencesBags do
        local item = characterEvidencesBags[i]
        if item and item.uniqueId then
            local bagButton = evidencesBagsListMenu:AddButton(item.label):SetIcon('package')
            if markEmptyEvidencesBags and Utils.Table.Length(item.extra.content) == 0 then
                bagButton:SetRightText(i18n('empty'))
            end

            bagButton:on('buttonPress', function()
                p:resolve({ nil, item })
                evidencesBagsListMenu:Show(false)
            end)
        end
    end

    evidencesBagsListMenu:once('close', function()
        if not selectedEvidenceBagItemUid then
            p:resolve({ 0xA })
        end
    end)

    evidencesBagsListMenu:Refresh()
    evidencesBagsListMenu:Show(true)

    selectedEvidenceBagItemUid = Citizen.Await(p)
    return selectedEvidenceBagItemUid
end

local destroyCasing

local function takeCasing(casingData)
    if not casingData or not casingData.coords or not casingData.entity then
        return
    end

    local characterEvidencesBags = CPlayer.GetCharacterInventory():GetItems(s.EvidenceBagItemName)
    if Utils.Table.Length(characterEvidencesBags) == 0 then
        GAME.Notification(i18n("police_evidence_bag_required"))
        return
    end

    local bagEvidenceSelectionResponse = selectCasingEvidenceBag()
    local errCode = bagEvidenceSelectionResponse[1]
    local bagEvidenceItem = bagEvidenceSelectionResponse[2]
    if errCode then
        GAME.Notification(i18n(s.Errors[errCode] or 'generic_error'))
        return
    end

    m:EmitServerCb("pickupCasing", function(err)
        if err then
            GAME.Notification(i18n(s.Errors[err] or 'generic_error'))
            return
        end

        destroyCasing(casingData.id)

        local animDict = 'random@domestic'
        local freeAnimDict = GAME.RequestAnimDict(animDict)

        TaskPlayAnim(CPlayer().Ped, animDict, 'pickup_low', 8.0, -8.0, -1, 48)
        freeAnimDict()

        GAME.Notification(i18n('police_casing_picked_up'))
    end, bagEvidenceItem.uniqueId, casingData.id)
end

local function makeEvidencesTable(evidenceBagContent)
    local evidences = {}
    for i = 1, #evidenceBagContent do
        local ammoShellData = evidenceBagContent[i]
        if not evidences[ammoShellData.serialNumber] then
            local weapon = weaponsMod.GetWeapon(ammoShellData.weapon)
            evidences[ammoShellData.serialNumber] = {
                weaponLabel = weapon:GetName(true),
                ammoShells = 1,
                serialNumber = ammoShellData.serialNumber
            }
        else
            evidences[ammoShellData.serialNumber].ammoShells += 1
        end
    end

    return Utils.Table.Values(evidences)
end

local function openEvidenceBagReportMenu(jobId, content, bagEvidenceUid)
    evidenceAnalysisMenu:Show(true)
    evidenceAnalysisMenu:Reset()

    local evidences = makeEvidencesTable(content)
    for i = 1, #evidences do
        local evidence = evidences[i]
        local evidenceButton = evidenceAnalysisMenu:AddButton(i18n("police_evidence_casings", evidence.weaponLabel, evidence.ammoShells), i18n("police_weapon_serial_number", evidence.serialNumber)):SetIcon('microscope')
        if bagEvidenceUid then
            evidenceButton:SetRightText(i18n("police_issue_warrant"))
            evidenceButton:on('buttonPress', function()
                local inputBox = SEED.Classes.InputBox(i18n("police_warrant_reason"), {type = 'text'})
                inputBox:on('confirmed', function(res)
                    inputBox:Close()
                    m:EmitServer('issueWarrantOnWeapon', jobId, evidence.serialNumber, evidence.weaponLabel, sanitizeString(res))
                end)
            end)
        end
    end

    evidenceAnalysisMenu:Refresh()
end

local function confirmOptionMenu(cb)
    confirmationMenu:Reset()
    confirmationMenu:AddButton(i18nU('no')):SetIcon('x'):on('buttonPress', function()
        confirmationMenu:Show(false)
        cb(false)
    end)

    confirmationMenu:AddButton(i18nU('yes')):SetIcon('check'):on('buttonPress', function()
        confirmationMenu:Show(false)
        cb(true)
    end)

    confirmationMenu:Refresh()
end

local function formatWarrantReasons(reasons)
    local reasonsHtmlList = "<ul>%s</ul>"
    local reasonsHtmlItems = {}
    for i = 1, #reasons do
        reasonsHtmlItems[#reasonsHtmlItems + 1] = ("<li>%s</li>"):format(sanitizeString(reasons[i]))
    end

    return reasonsHtmlList:format(table.concat(reasonsHtmlItems, ""))
end

destroyCasing = function(id)
    local casing = casings[id]
    if not casing then
        return
    end

    if casing.streamedEntity then
        casing.streamedEntity:Delete()
        casing.streamedEntity = nil
    elseif casing.entity and DoesEntityExist(casing.entity) then
        DeleteObject(casing.entity)
    end

    if casing.zone then
        casing.zone:Destroy()
    end

    casings[id] = nil
end

local function canDiscoverCasing()
    return not s.WeaponToDiscoverCasing or CPlayer().Weapon == s.WeaponToDiscoverCasing
end

local function onCasingStreamedIn(streamedEntity, object)
    local id = streamedEntity.extras and streamedEntity.extras.casingId
    local casing = id and casings[id]
    if not casing then
        return
    end

    local rawCoords = casing.rawCoords or casing.coords
    local z = rawCoords.z - 0.8
    local found, groundZ = GetGroundZAndNormalFor_3dCoord(rawCoords.x, rawCoords.y, rawCoords.z)
    if found then
        z = groundZ
    end

    local snappedCoords = vector3(rawCoords.x, rawCoords.y, z)
    casing.coords = snappedCoords
    SetEntityCoordsNoOffset(object, snappedCoords.x, snappedCoords.y, snappedCoords.z, false, false, false)
    FreezeEntityPosition(object, true)
    SetEntityCollision(object, false, true)

    casing.entity = object
    if casing.zone then
        casing.zone:Destroy()
    end
    casing.zone = target.Box({ coords = snappedCoords, width = 0.25, length = 0.25, z = { 0.0, 0.2 } }, { distance = 2.0, mode = 'prompt' })

    local pickUp = casing.zone:AddOption(i18n("pick_up"), 'pointer')
    pickUp:on('select', function()
        takeCasing(casing)
    end)
    pickUp:ShowWhen(canDiscoverCasing)
end

local function onCasingStreamedOut(streamedEntity)
    local id = streamedEntity.extras and streamedEntity.extras.casingId
    local casing = id and casings[id]
    if casing then
        casing.entity = nil
        if casing.zone then
            casing.zone:Destroy()
            casing.zone = nil
        end
    end
end

local function spawnCasing(id, ammo, coords)
    if casings[id] then
        destroyCasing(id)
    end

    local model = s.AmmosCasing[ammo] or s.DefaultAmmoCasing

    local streamedEntity = entityStreamer.StreamableEntity(
        rageE.EntityType.Object,
        model,
        vec4(coords.x, coords.y, coords.z, math.random(0, 360) + 0.0),
        { casingId = id }
    )
    streamedEntity:SetStreamingDistance(30.0)
    streamedEntity.onStreamedIn = onCasingStreamedIn
    streamedEntity.onStreamedOut = onCasingStreamedOut

    casings[id] = {
        id = id,
        rawCoords = coords,
        coords = coords,
        entity = nil,
        streamedEntity = streamedEntity
    }
end

function s.OpenWeaponWarrantsMenu(parentMenu)
    local function listOptions(warrants)
        m.weaponWarrantsMenu:Reset()
        for warrantId, warrantData in pairs(warrants) do
            local weaponWarrantButton = m.weaponWarrantsMenu:AddButton(warrantData.serialNumber):SetIcon('file-text')
            weaponWarrantButton:SetRightText(i18n('police_remove_warrant'))
            local weaponLabel = sanitizeString(warrantData.weaponLabel)
            local issuerJobMember = sanitizeString(warrantData.issuerJobMember)
            local issuerJob = sanitizeString(warrantData.issuerJob)

            weaponWarrantButton:SetUnsafeDescription(i18n("police_warrant_desc", weaponLabel, issuerJobMember, issuerJob, formatWarrantReasons(warrantData.mandateReason)))
            weaponWarrantButton:on('buttonPress', function()
                confirmOptionMenu(function(confirmed)
                    if confirmed then
                        warrants[warrantId] = nil
                        m:EmitServer('resolveWeaponWarrant', warrantId)
                        listOptions(warrants)
                    end
                end)

                m.weaponWarrantsMenu:SwitchTo(confirmationMenu)
            end)
        end

        m.weaponWarrantsMenu:Refresh()
    end

    m:TriggerServerCallback('getWeaponsWarrants', function(warrants)
        listOptions(warrants)
    end)

    parentMenu:SwitchTo(m.weaponWarrantsMenu)
end

AddEventHandler("CEventGunShot", function(_, entity)
    if not CFG.BallisticEnabled or entity ~= CPlayer().Ped then
        return
    end

    local damageType = GetWeaponDamageType(CPlayer().Weapon)
    if s.ExcludeDamageType[damageType] then
        return
    end

    local currentTime = GetGameTimer()
    if lastShotTimer == currentTime then
        return
    end

    if lastShotTimer == 0 then
        lastShotTimer = currentTime
        m:EmitServer('putCasing', getRandomBulletCoordsOffset())
        return
    end

    local lastShotDelay = currentTime - lastShotTimer
    if lastShotTimer ~= 0 and lastShotDelay >= NEXT_GUNSHOT_DELAY then
        m:EmitServer('putCasing', getRandomBulletCoordsOffset())
        lastShotTimer = currentTime
    end
end)

s:on('promptControlReleasedZone', function(job, zone, zoneId)
    if not CFG.BallisticEnabled then
        return
    end

    if zoneId == "CasingsAnalyzeLab" then
        local bagEvidenceSelectionResponse = selectCasingEvidenceBag(true)
        local errCode = bagEvidenceSelectionResponse[1]
        local bagEvidenceItem = bagEvidenceSelectionResponse[2]
        if errCode then
            GAME.Notification(i18n(s.Errors[errCode] or 'generic_error'))
            return
        end

        local progressBar = SEED.Classes.ProgressBar(i18n('police_analyzing_evidence_bag'), CFG.AnalysisTime, { cancelable = true })
        if not progressBar or not progressBar:Await() then
            return
        end

        openEvidenceBagReportMenu(job.id, bagEvidenceItem.extra.content, bagEvidenceItem.uniqueId)
    end
end)

s.CasingsSync:OnUpsert(function(id, rec)
    spawnCasing(id, rec.ammo, rec.coords)
end)

s.CasingsSync:OnRemove(function(id)
    destroyCasing(id)
end)

m:OnStop(function()
    for id in pairs(casings) do
        destroyCasing(id)
    end
end)

m:OnStart(function()
    evidencesBagsListMenu = SEED.Classes.xMenu("evidences-bags-list", i18n("police_evidence_bags"), i18n("police_evidence_bags_desc"), true, false)
    evidenceAnalysisMenu = SEED.Classes.xMenu("casing-analysis", i18n("police_casing_analysis"), i18n("police_analysis_result"), true, false)
    m.weaponWarrantsMenu = SEED.Classes.xMenu('weapon-warrants', i18n("police_weapon_warrants"), i18n("police_weapon_warrants_desc"), true, false)
    m.weaponWarrantsMenu:SetSearchable(true, i18n('police_search_serial_number'))
    confirmationMenu = SEED.Classes.xMenu("confirmation-menu", i18n("confirmation"), i18n("police_confirm_remove_warrant"), true, true)
end)
