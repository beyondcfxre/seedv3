--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('emotes-gta5')
local CFG = m:CFG()

local worldEditorMod = Modules.Get('world-editor')

local PREVIEW_VEHICLE_MODEL <const> = `sultan`

local previewVehicle = nil

local EMOTE_TYPES <const> = {
    { cfgKey = 'Emotes', label = 'Emotes' },
    { cfgKey = 'Dances', label = 'Danses' },
    { cfgKey = 'Poses', label = 'Poses' },
    { cfgKey = 'PropEmotes', label = 'Emotes avec props' },
    { cfgKey = 'SharedEmotes', label = 'Emotes partagées' }
}

local function populateTypeSubmenu(submenu, cfgKey)
    local emotes = CFG[cfgKey]
    local emoteIds = {}

    for emoteId in pairs(emotes) do
        emoteIds[#emoteIds + 1] = emoteId
    end

    table.sort(emoteIds, function(a, b)
        local aBlacklisted = m.VehicleBlacklist[a] == true
        local bBlacklisted = m.VehicleBlacklist[b] == true

        if aBlacklisted ~= bBlacklisted then
            return aBlacklisted
        end

        return a < b
    end)
    submenu:Reset()

    for i = 1, #emoteIds do
        local emoteId = emoteIds[i]
        local label = emotes[emoteId][3] or emoteId

        local checkbox = submenu:AddCheckbox(('%s (%s)'):format(label, emoteId), m.VehicleBlacklist[emoteId] == true):SetIcon('person-standing')

        checkbox:on('checkboxChange', function(checked)
            m:EmitServer('setVehicleBlacklisted', emoteId, checked)
        end)

        checkbox:on('hovered', function()
            m.PlayEmote(CPlayer().Ped, m.GetEmote(emoteId))
        end)
    end

    submenu:Refresh()
end

m:OnStart(function()
    local blacklistMenu = SEED.Classes.xMenu('emotes_vehicle_blacklist', 'Anims véhicule', 'Animations bloquées en véhicule')

    blacklistMenu:on('close', function(_, goingToMenu)
        if goingToMenu then
            return
        end

        m.CancelEmote()

        if previewVehicle then
            DeleteEntity(previewVehicle)
            previewVehicle = nil
        end

        worldEditorMod.SetWorldEditorDisplay(true)
    end)

    for i = 1, #EMOTE_TYPES do
        local emoteType = EMOTE_TYPES[i]
        local submenu = SEED.Classes.xMenu(('emotes_vehicle_blacklist_%s'):format(emoteType.cfgKey), emoteType.label, 'Cocher une animation pour la bloquer en véhicule')

        submenu:SetSearchable(true, 'Rechercher une animation')

        blacklistMenu:AddSubmenu(submenu):SetIcon('folder'):SetRightText('➤'):on('buttonPress', function()
            populateTypeSubmenu(submenu, emoteType.cfgKey)
        end)
    end

    worldEditorMod.RegisterCategoryAction('Anims véhicule', function()
        if not CPlayer.HasPermission('manage_world_editor') then
            GAME.Notification("Vous n'avez pas la permission de faire cela")
            return
        end

        worldEditorMod.SetWorldEditorDisplay(false)

        if not CPlayer().InVehicle then
            local ped = CPlayer().Ped
            local coords = GetEntityCoords(ped)
            local freeVehicleModel = GAME.RequestModel(PREVIEW_VEHICLE_MODEL)

            previewVehicle = CreateVehicle(PREVIEW_VEHICLE_MODEL, coords.x, coords.y, coords.z, GetEntityHeading(ped), false, false)
            SetPedIntoVehicle(ped, previewVehicle, -1)
            freeVehicleModel()
        end

        blacklistMenu:Show(true)
    end)
end)
