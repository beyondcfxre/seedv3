--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('weapons')
local CFG = m:CFG()

local target = Modules.Get('target')

local worldEditorMod = Modules.Get('world-editor')

local entityStreamer = Modules.Get('entity-streamer')

local rageMenu = Modules.Get('rage-menu')

local spawnedBrickZones = {}
local brickTargets = {}

local isBrickThreadRunning = false

local bricksInfos = {
    { hash = `WEAPON_BRICK`, instrText = i18nU("melee_mode") },
    { hash = `WEAPON_BRICK_MELEE`, instrText = i18nU("distance_mode") }
}

local function startBrickThread(playerPed)
    if isBrickThreadRunning then
        return
    end

    isBrickThreadRunning = true

    local instructionalButtonsMgr <const> = rageMenu.InstructionalButton.New()

    instructionalButtonsMgr:Add(i18nU("melee_mode"), 'context_primary')

    instructionalButtonsMgr:Refresh()
    instructionalButtonsMgr:Visible(true)

    local switchControl <const> = GAME.GetControl('context_primary')

    m:Thread(function()
        local lastSwitchTime = GetGameTimer()

        while CPlayer().Weapon == `WEAPON_BRICK` or CPlayer().Weapon == `WEAPON_BRICK_MELEE` do
            DisableControlAction(0, 46, true)

            local switchPressed <const> = switchControl:JustPressed()

            if switchPressed and GetGameTimer() - lastSwitchTime > 500 then
                local brickInfo = CPlayer().Weapon == `WEAPON_BRICK` and bricksInfos[2] or bricksInfos[1]
                instructionalButtonsMgr.items[1].name = brickInfo.instrText
                instructionalButtonsMgr:Refresh()

                RemoveAllPedWeapons(playerPed)
                GiveWeaponToPed(playerPed, brickInfo.hash, 1, false, false)
                SetCurrentPedWeapon(playerPed, brickInfo.hash, true)
                lastSwitchTime = GetGameTimer()
            end

            instructionalButtonsMgr:Draw()
            Wait(0)
        end

        instructionalButtonsMgr:Destroy()
        isBrickThreadRunning = false
    end)
end

local function takeBrick()
    m:EmitServerCb("tryToTakeBrick", function(err)
        if err then
            local errorLabel = m.Errors[err]
            if errorLabel then
                GAME.Notification(errorLabel)
            end

            return
        end

        local playerPed = CPlayer().Ped

        local dict <const> = 'random@domestic'
        local freeAnimDict = GAME.RequestAnimDict(dict)
        TaskPlayAnim(playerPed, dict, 'pickup_low', 8.0, -8.0, -1, 48)
        freeAnimDict()
        Wait(1000)

        GiveWeaponToPed(playerPed, `WEAPON_BRICK`, 1, false, false)
        SetCurrentPedWeapon(playerPed, `WEAPON_BRICK`, true)

        startBrickThread(playerPed)
    end)
end


local function clearBrickZones()
    for i = 1, #spawnedBrickZones do
        spawnedBrickZones[i]:Delete()
    end

    table.wipe(spawnedBrickZones)

    for _, brickTarget in pairs(brickTargets) do
        brickTarget:Destroy()
    end

    table.wipe(brickTargets)
end

local function spawnBrickZones()
    clearBrickZones()

    for i = 1, #(CFG.BrickZones or {}) do
        local brickZone <const> = CFG.BrickZones[i]

        local streamableEntity = entityStreamer.StreamableEntity(rageE.EntityType.Object, brickZone.model, brickZone.coords.xyz)

        streamableEntity:on('streamedIn', function(object)
            SetEntityHeading(object, (brickZone.coords.w or 0.0) - 180.0)
            PlaceObjectOnGroundProperly(object, false)
            FreezeEntityPosition(object, true)
        end)

        spawnedBrickZones[#spawnedBrickZones + 1] = streamableEntity

        local _, maximum <const> = GetModelDimensions(joaat(brickZone.model))
        local brickTarget = target.Entity(streamableEntity, { mode = 'prompt', distance = 2.0, promptOffset = vec3(0.0, 0.0, maximum.z) })

        brickTarget:AddOption(i18n("weapons_take_brick"), 'brick-wall')
            :ShowWhen(function() return CPlayer().Weapon ~= `WEAPON_BRICK` and CPlayer().Weapon ~= `WEAPON_BRICK_MELEE` end)
            :on('select', takeBrick)

        brickTargets[#brickTargets + 1] = brickTarget
    end
end

m:On('settingsInit', spawnBrickZones)

m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'BrickZones') then
        spawnBrickZones()
    end
end)