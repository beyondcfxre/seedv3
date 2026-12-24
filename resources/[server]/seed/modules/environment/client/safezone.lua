--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("environment")

local worldEditorMod = Modules.Get('world-editor')

local inventory = Modules.Get('inventory')

local DISABLED_SAFEZONES_CONTROLS = nil

local manager = worldEditorMod.GetNodeManager('safezones')

if IS_GTA5 then
    DISABLED_SAFEZONES_CONTROLS = {
        { group = 0, control = rageE.Controls.INPUT_ATTACK, message = i18n("environment_safezone_forbidden"), condition = function()
            return CPlayer().Weapon == `weapon_unarmed`
        end },
        { group = 0, control = rageE.Controls.INPUT_VEH_ATTACK, message = i18n("environment_safezone_forbidden"), condition = function()
            return CPlayer().InVehicle
        end },
        { group = 0, control = rageE.Controls.INPUT_VEH_PASSENGER_ATTACK, message = i18n("environment_safezone_forbidden"), condition = function()
            return CPlayer().InVehicle
        end }
    }
else
    DISABLED_SAFEZONES_CONTROLS = {}
end

local authorizedWeapons <const> = {
    [`weapon_object`] = true,
    [`object`] = true,
    [`weapon_unarmed`] = true,
    [`weapon_snowball`] = true
}

m.inSafeZone = false
local closestZoneId = nil

m:On('enteredSafezone', function(zoneCoords)
    GAME.Notification(i18n("environment_safezone_entered"))

    m:ThreadNow(function()
        while m.inSafeZone do
            if CPlayer.GetFlag(E.PlayerFlags.AllowViolentActions) then
                goto continue
            end

            do
                local Player = CPlayer()

                DisablePlayerFiring(Player.ID, true)
                NetworkSetFriendlyFireOption(false)

                if not authorizedWeapons[CPlayer().Weapon] then
                    inventory.ClearHand()
                end
            end

            for i = 1, #DISABLED_SAFEZONES_CONTROLS do
                local disabledControl = DISABLED_SAFEZONES_CONTROLS[i]

                if (not disabledControl.condition or disabledControl.condition()) and IsControlEnabled(disabledControl.group, disabledControl.control) then
                    DisableControlAction(disabledControl.group, disabledControl.control, true)

                    if IsDisabledControlJustPressed(disabledControl.group, disabledControl.control) then
                        if disabledControl.message then
                            GAME.Notification(disabledControl.message)
                        end
                    end
                end
            end

            :: continue ::
            Wait(0)
        end
    end)
end)

m:On('exitedSafezone', function()
    NetworkSetFriendlyFireOption(true)
    GAME.Notification(i18n("environment_safezone_exited"))
end)

local function refreshClosestZone()
    local plyCoords = CPlayer().Coords
    local minDistance = 10000.0
    local newClosestZoneId = nil

    for nodeId, safeZone in pairs(manager and manager:GetAllNodes() or {}) do
        if safeZone.active then
            local dist = #(safeZone.coords - plyCoords)

            if dist < minDistance then
                minDistance = dist
                newClosestZoneId = nodeId
            end
        end
    end

    closestZoneId = newClosestZoneId
end

local function initSafezoneThreads()
    if not manager then
        return
    end

    m:Thread(function()
        while true do
            refreshClosestZone()
            Wait(1000)
        end
    end)

    m:Thread(function()
        while true do
            if closestZoneId then
                local safeZone = manager:GetNode(closestZoneId)

                if not safeZone or #(safeZone.coords - CPlayer().Coords) > safeZone.range or not safeZone.active then
                    if m.inSafeZone then
                        m.inSafeZone = false
                        m:Emit('exitedSafezone')
                    end
                else
                    if not m.inSafeZone then
                        m.inSafeZone = true
                        m:Emit('enteredSafezone', safeZone.coords)
                    end
                end
            else
                if m.inSafeZone then
                    m.inSafeZone = false
                    m:Emit('exitedSafezone')
                end
            end

            Wait(100)
        end
    end)
end

function m.IsInSafezone()
    return m.inSafeZone
end

function m.AuthorizeWeaponInSafezone(weaponHash)
    authorizedWeapons[weaponHash] = true
end

local function onPlayerSpawned(spawn, firstSpawn)
    if not firstSpawn then return end
    SEED.RemoveListener('playerSpawned', onPlayerSpawned)
    initSafezoneThreads()
end

SEED.On('playerSpawned', onPlayerSpawned)
