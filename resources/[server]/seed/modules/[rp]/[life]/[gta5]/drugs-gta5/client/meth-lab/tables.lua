--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('drugs-gta5')
local CFG = m:CFG()

local target = Modules.Get('target')
local properties = Modules.Get('properties-gta5')
local ui = Modules.Get('ui')

local TABLE_TRAY_MODEL <const> = `BKR_PROP_METH_TRAY_02A`
local TABLE_SMASHED_TRAY_MODEL <const> = `bkr_Prop_Meth_SmashedTray_01_frag_`

local BAG_MODEL <const> = `bkr_prop_meth_bigbag_02a`
local FULL_BAG_MODEL <const> = `bkr_prop_meth_bigbag_03a`

local DEFAULT_HAMMER_ROLL <const> = -30.0

local isInSmashingMinigame = false
local isSmashing = false
local smashingCam = nil
local smashingHammer = nil

local tableTrayObjects = {}
local tableBagObjects = {}

local function deleteTableObject(objects, tableIndex)
    local object = objects[tableIndex]

    if object then
        GAME.DeleteEntity(object)
        objects[tableIndex] = nil
    end
end

local function putTrayOnTable(tableIndex)
    m:TriggerServerCallback('meth:putTrayOnTable', function(errorCode)
        if errorCode then
            GAME.Notification(m.GetErrorMessage(errorCode))
            return
        end
    end, tableIndex)
end

local function createTableTray(tableIndex, tableCfg, model)
    local coords <const> = tableCfg.trayCoords
    local object <const> = GAME.SpawnObject(model or TABLE_TRAY_MODEL, coords.xyz)

    SetEntityHeading(object, coords.w)
    FreezeEntityPosition(object, true)

    tableTrayObjects[tableIndex] = object
end

local function createSmashingCam(trayObject)
    local cam = GAME.CreateCam('DEFAULT_SCRIPTED_CAMERA', false)
    local camCoords = GetOffsetFromEntityInWorldCoords(trayObject, 0.0, 0.4, 0.7)

    SetCamCoord(cam, camCoords.x, camCoords.y, camCoords.z)
    SetCamRot(cam, -60.0, 0.0, 0.0)
    SetCamActive(cam, true)
    RenderScriptCams(true, false, 0, true, false)

    return cam
end

local function createSmashingHammer(coords)
    local object = GAME.SpawnObject(`prop_tool_hammer`, coords)

    SetEntityRotation(object, 0.0, DEFAULT_HAMMER_ROLL, -90.0, rageE.EulerRotOrder.XYZ)
    FreezeEntityPosition(object, true)
    SetEntityCollision(object, false)

    return object
end

local function startHammerAnimation(hammerObject, cb)
    if isSmashing then
        return
    end

    isSmashing = true

    m:ThreadNow(function()
        local _GetEntityRotation = GetEntityRotation
        local _SetEntityRotation = SetEntityRotation

        local finalRollAxis <const> = -90.0
        local lerp <const> = Utils.Math.Lerp
        local lerpSpeed <const> = 0.6
        local downDone = false
        local currentRollY = DEFAULT_HAMMER_ROLL

        while isSmashing do
            Wait(0)

            local hammerRot = _GetEntityRotation(hammerObject, rageE.EulerRotOrder.XYZ)

            if not downDone then
                currentRollY = lerp(currentRollY, finalRollAxis, lerpSpeed)
                _SetEntityRotation(hammerObject, hammerRot.x, currentRollY, hammerRot.z, rageE.EulerRotOrder.XYZ)

                if math.abs(currentRollY - finalRollAxis) <= 0.1 then
                    local ptfxCoords <const> = GetOffsetFromEntityInWorldCoords(hammerObject, 0.2, 0.0, 0.0)
                    GAME.StartParticleFx('core', 'glass_smash', false, ptfxCoords, nil, nil, 1.0)

                    ShakeCam(smashingCam, 'SMALL_EXPLOSION_SHAKE', 0.05)

                    downDone = true

                    if cb then
                        cb()
                    end
                end
            else
                currentRollY = lerp(currentRollY, DEFAULT_HAMMER_ROLL, 0.1)
                _SetEntityRotation(hammerObject, hammerRot.x, currentRollY, hammerRot.z, rageE.EulerRotOrder.XYZ)

                if math.abs(hammerRot.y - DEFAULT_HAMMER_ROLL) <= 0.1 then
                    isSmashing = false
                end
            end
        end
    end)
end

local function startSmashingMinigame(tableIndex, tableCfg)
    if isInSmashingMinigame then
        return
    end

    isInSmashingMinigame = true

    local canSmashPromise <const> = promise.new()
    m:TriggerServerCallback('meth:startSmashingMinigame', function(errorCode)
        if errorCode then
            GAME.Notification(m.GetErrorMessage(errorCode))
            canSmashPromise:resolve(false)
            return
        end

        canSmashPromise:resolve(true)
    end, tableIndex)

    if not Citizen.Await(canSmashPromise) then
        isInSmashingMinigame = false
        return
    end

    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)
    DisplayRadar(false)

    local trayObject <const> = tableTrayObjects[tableIndex]
    local trayCoords <const> = tableCfg.trayCoords

    smashingCam = createSmashingCam(trayObject)

    local hammerCoords <const> = GetOffsetFromEntityInWorldCoords(trayObject, 0.0, 0.0, 0.2)
    smashingHammer = createSmashingHammer(hammerCoords)

    local min, max <const> = GetModelDimensions(TABLE_TRAY_MODEL)
    local trayHalfWidth <const> = (max.x - min.x) / 2
    local trayHalfHeight <const> = (max.y - min.y) / 2

    local hitTimes = 0
    local smashesInterval <const> = CFG.MethNeededSmashesInterval
    local neededSmashes <const> = math.random(math.floor(smashesInterval.min or smashesInterval[1] or 10), math.floor(smashesInterval.max or smashesInterval[2] or 16))

    local brokeTray = false

    m:Thread(function()
        local canClick = false
        SEED.SetTimeout(250, function()
            canClick = true
        end)

        while isInSmashingMinigame do
            Wait(0)

            DisableAllControlActions(0)
            DisableAllControlActions(1)
            DisableAllControlActions(2)
            EnableControlAction(0, 249 , true)
            GAME.DisableAllAddonControlActions()

            SetEntityLocallyInvisible(CPlayer().Ped)
            GAME.HelpText(i18n('drugs_meth_smash_help'))

            local screenX <const> = GetDisabledControlNormal(0, 239)
            local screenY <const> = GetDisabledControlNormal(0, 240)
            local world, normal <const> = GetWorldCoordFromScreenCoord(screenX, screenY)
            local depth <const> = 1.5
            local targetCoords <const> = world + normal * depth

            local isXValid <const> = targetCoords.x > trayCoords.x - trayHalfWidth and targetCoords.x < trayCoords.x + trayHalfWidth
            local isYValid <const> = targetCoords.y > trayCoords.y - trayHalfHeight and targetCoords.y < trayCoords.y + trayHalfHeight

            if isXValid and isYValid then
                SetEntityCoords(smashingHammer, targetCoords.x, targetCoords.y, hammerCoords.z)
            end

            if not isSmashing and canClick and IsDisabledControlJustReleased(0, 24) then
                startHammerAnimation(smashingHammer, function()
                    hitTimes += 1

                    if hitTimes >= neededSmashes then
                        brokeTray = true
                        isInSmashingMinigame = false
                    end
                end)
            end

            if IsDisabledControlJustReleased(0, 200) then
                isInSmashingMinigame = false
            end
        end

        m:Emit('methSmashingMinigame:stop', brokeTray)
    end)
end

local function pourTrayIntoBag(tableIndex, tableCfg)
    local playerPed <const> = CPlayer().Ped
    local trayObject <const> = tableTrayObjects[tableIndex]
    local animCoords <const> = GetOffsetFromEntityInWorldCoords(trayObject, 0.0, 1.0, 0.0)
    local startedTimer <const> = GetGameTimer()

    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

    TaskGoStraightToCoord(playerPed, animCoords.x, animCoords.y, animCoords.z, 1.0, -1, Utils.Math.GetOppositeHeading(GetEntityHeading(trayObject)))
    while GetScriptTaskStatus(playerPed, `SCRIPT_TASK_GO_STRAIGHT_TO_COORD`) ~= 7 and (GetGameTimer() - startedTimer) < 5000 do
        Wait(100)
    end

    m:TriggerServerCallback('meth:pourTrayIntoBag', function(errorCode)
        if errorCode then
            CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
            GAME.Notification(m.GetErrorMessage(errorCode))
            return
        end

        local animDuration <const> = 5000
        local dict <const> = 'anim@amb@business@meth@meth_smash_weight_check@'
        local freeAnimDict = GAME.RequestAnimDict(dict)
        local playerCoords = CPlayer().Coords
        TaskPlayAnimAdvanced(playerPed, dict, 'break_weigh_v3_char02', playerCoords.x, playerCoords.y, playerCoords.z, 0.0, 0.0, CPlayer().Heading, 8.0, 2.0, animDuration, 0, 0.75, false, false, false, false, false)
        freeAnimDict()

        SEED.SetTimeout(animDuration, function()
            CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
        end)
    end, tableIndex)
end

local function getScoreColor(score)
    local scoreTextColor = nil

    if score >= 0 and score < 30 then
        scoreTextColor = '~r~'
    elseif score >= 30 and score < 60 then
        scoreTextColor = '~o~'
    elseif score >= 60 and score <= 100 then
        scoreTextColor = '~g~'
    else
        scoreTextColor = '~r~'
    end

    return scoreTextColor
end

local function getPouchesFromBag(tableIndex, tableCfg)
    local playerPed <const> = CPlayer().Ped
    local animCoords <const> = tableCfg.bagAnimCoords
    local startedTimer <const> = GetGameTimer()

    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

    TaskGoStraightToCoord(playerPed, animCoords.x, animCoords.y, animCoords.z, 1.0, -1, animCoords.w)
    while GetScriptTaskStatus(playerPed, `SCRIPT_TASK_GO_STRAIGHT_TO_COORD`) ~= 7 and (GetGameTimer() - startedTimer) < 5000 do
        Wait(100)
    end

    m:TriggerServerCallback('meth:getPouchesFromBag', function(errorCode, score, receivedPouches)
        if errorCode then
            CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
            GAME.Notification(m.GetErrorMessage(errorCode))
            return
        end

        local animDuration <const> = 1500
        local dict <const> = 'anim@amb@business@meth@meth_smash_weight_check@'
        local freeAnimDict = GAME.RequestAnimDict(dict)
        local playerCoords = CPlayer().Coords
        TaskPlayAnimAdvanced(playerPed, dict, 'break_weigh_v3_char01', playerCoords.x, playerCoords.y, playerCoords.z, 0.0, 0.0, CPlayer().Heading, 8.0, 2.0, animDuration, 0, 0.25, false, false, false, false, false)
        freeAnimDict()

        SEED.SetTimeout(animDuration, function()
            GAME.Notification(i18n('drugs_meth_pouches_received', receivedPouches))
            GAME.Notification(i18n('drugs_meth_recipe_score', getScoreColor(score), score))
            CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
        end)
    end, tableIndex)
end

local function createTableZones(property, cfgMethSpots)
    local tablesCfg <const> = cfgMethSpots['tables']

    for i = 1, #tablesCfg do
        local tableCfg <const> = tablesCfg[i]
        local coords <const> = tableCfg.coords

        local tableTarget = target.Box({
            coords = coords.xyz,
            width = 2.2,
            length = 1.0,
            z = { -1.0, 0.5 }
        }, { distance = 1.0 })

        tableTarget:AddOption(i18n('drugs_meth_drop_tray'), 'inbox')
            :on('select', function()
                putTrayOnTable(i)
            end)
            :ShowWhen(function()
                return tableTrayObjects[i] == nil
            end)
            :UnlockWhen(function()
                return m.IsCarryingMethTray, i18n('drugs_tray_required')
            end)

        tableTarget:AddOption(i18n('drugs_meth_get_crystals'), 'hammer')
            :on('select', function()
                startSmashingMinigame(i, tableCfg)
            end)
            :ShowWhen(function()
                if m.IsCarryingMethTray or tableTrayObjects[i] == nil or isInSmashingMinigame then
                    return false
                end

                local table = property.data.tables[tostring(i)]
                if not table or not table.tray or table.tray.smashed then
                    return false
                end

                return true
            end)

        tableTarget:AddOption(i18n('drugs_meth_pour_tray'), 'archive')
            :on('select', function()
                pourTrayIntoBag(i, tableCfg)
            end)
            :ShowWhen(function()
                if m.IsCarryingMethTray or tableTrayObjects[i] == nil then
                    return false
                end

                local table = property.data.tables[tostring(i)]
                if (table.tray and not table.tray.smashed) or table.bag then
                    return false
                end

                return true
            end)

        tableTarget:AddOption(i18n('drugs_make_pouches'), 'shopping-bag')
            :on('select', function()
                getPouchesFromBag(i, tableCfg)
            end)
            :ShowWhen(function()
                if m.IsCarryingMethTray then
                    return false
                end

                local table = property.data.tables[tostring(i)]
                if not table or not table.bag then
                    return false
                end

                return true
            end)

        m.StoreMethCreatedTarget(tableTarget)
    end
end

local function createTableBag(tableIndex, tableCfg, model)
    local coords <const> = tableCfg.bagCoords
    local object <const> = GAME.SpawnObject(model, coords.xyz)

    SetEntityHeading(object, coords.w)
    FreezeEntityPosition(object, true)

    tableBagObjects[tableIndex] = object
end

m:OnNet('meth:addTableTray', function(tableIndex)
    local currentProperty <const> = properties.currentProperty
    if not currentProperty then return end

    local cfgSpots <const> = m.GetMethLabSpots(currentProperty.interiorCfg.interiorId)
    if not cfgSpots then return end

    local tableCfg <const> = cfgSpots['tables'][tableIndex]
    if not tableCfg then return end

    currentProperty.data.tables[tostring(tableIndex)] = { tray = { smashed = false } }
    createTableTray(tableIndex, tableCfg)
end)

m:OnNet('meth:removeTableTray', function(tableIndex)
    local currentProperty <const> = properties.currentProperty
    if not currentProperty then return end

    local cfgSpots <const> = m.GetMethLabSpots(currentProperty.interiorCfg.interiorId)
    if not cfgSpots then return end

    local tableCfg <const> = cfgSpots['tables'][tableIndex]
    if not tableCfg then return end

    local tableIndexStr <const> = tostring(tableIndex)
    local table <const> = currentProperty.data.tables[tableIndexStr]

    table.tray = nil

    deleteTableObject(tableTrayObjects, tableIndex)

    SEED.SetTimeout(2000, function()
        deleteTableObject(tableBagObjects, tableIndex)

        createTableBag(tableIndex, tableCfg, FULL_BAG_MODEL)
        table.bag = {}
    end)
end)

m:On('meth:enteredLab', function(property, cfgMethSpots)
    createTableZones(property, cfgMethSpots)

    local tablesCfg <const> = cfgMethSpots['tables']
    local propertyTables <const> = property.data.tables

    for i = 1, #tablesCfg do
        local tableCfg <const> = tablesCfg[i]
        local table <const> = propertyTables[tostring(i)]

        createTableBag(i, tableCfg, (table == nil or table.bag == nil) and BAG_MODEL or FULL_BAG_MODEL)
    end

    for tableId, table in pairs(propertyTables) do
        local tableIndex = tonumber(tableId)
        local tableCfg = tablesCfg[tableIndex]

        if table.tray then
            createTableTray(tableIndex, tableCfg, table.tray.smashed and TABLE_SMASHED_TRAY_MODEL or TABLE_TRAY_MODEL)
        end
    end
end)

m:On('meth:leftLab', function()
    for tableIndex in pairs(tableTrayObjects) do
        deleteTableObject(tableTrayObjects, tableIndex)
    end

    for tableIndex in pairs(tableBagObjects) do
        deleteTableObject(tableBagObjects, tableIndex)
    end
end)

m:On('methSmashingMinigame:stop', function(brokeTray)
    m:EmitServer('meth:stopSmashingMinigame', brokeTray)

    if brokeTray then
        local waitDuration <const> = 1500
        GAME.HelpText(i18n('drugs_meth_smash_success'), waitDuration)
        Wait(waitDuration)
    end

    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)
    DisplayRadar(true)

    RenderScriptCams(false, false, 0, true, false)
    GAME.DestroyCam(smashingCam)
    smashingCam = nil

    GAME.DeleteEntity(smashingHammer)
    smashingHammer = nil
end)

m:OnNet('meth:markTrayAsSmashed', function(tableIndex)
    local currentProperty <const> = properties.currentProperty
    if not currentProperty then return end

    local cfgSpots <const> = m.GetMethLabSpots(currentProperty.interiorCfg.interiorId)
    if not cfgSpots then return end

    local tableCfg <const> = cfgSpots['tables'][tableIndex]
    if not tableCfg then return end

    local table <const> = currentProperty.data.tables[tostring(tableIndex)]
    if not table or not table.tray then return end

    table.tray.smashed = true

    deleteTableObject(tableTrayObjects, tableIndex)
    createTableTray(tableIndex, tableCfg, TABLE_SMASHED_TRAY_MODEL)
end)

m:OnNet('meth:resetTableBag', function(tableIndex)
    local currentProperty <const> = properties.currentProperty
    if not currentProperty then return end

    local cfgSpots <const> = m.GetMethLabSpots(currentProperty.interiorCfg.interiorId)
    if not cfgSpots then return end

    local tableCfg <const> = cfgSpots['tables'][tableIndex]
    if not tableCfg then return end

    local table <const> = currentProperty.data.tables[tostring(tableIndex)]
    if not table or not table.bag then return end

    table.bag = nil

    deleteTableObject(tableBagObjects, tableIndex)
    createTableBag(tableIndex, tableCfg, BAG_MODEL)
end)

SEED.On('netAttachedEntityCreated', function(netAttachedEntity)
    local dict <const> = 'anim@amb@business@meth@meth_smash_weight_check@'
    local freeAnimDict = GAME.RequestAnimDict(dict)

    if netAttachedEntity.group == `meth_tray_pouches` then
        PlayEntityAnim(netAttachedEntity.handle, 'break_weigh_v3_tray01', dict, 1.0, false, true, false, 0.75)
    elseif netAttachedEntity.group == `meth_bag_pouch` then
        PlayEntityAnim(netAttachedEntity.handle, 'break_weigh_v3_methbag01^3', dict, 1.0, false, true, false, 0.24)
    end

    freeAnimDict()
end)
