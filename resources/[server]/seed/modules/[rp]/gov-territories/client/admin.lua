--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('gov-territories')

local adminMod = Modules.Get('admin')

local societyMod = Modules.Get('society')

local govTerritoriesMenu = nil
local editGovTerritoryMenu = nil

local isInit = false

local function loadEditGovTerritoryMenu(id, societyId, percentRadarFine)
    editGovTerritoryMenu:Reset()

    local editJobBtn = editGovTerritoryMenu:AddButton(i18n("gov_territories_admin_edit_job"))
    editJobBtn:SetRightText(societyId or i18nU("none_f"))
    editJobBtn:SetIcon('briefcase')
    editJobBtn:on('buttonPress', function()
        societyMod.OpenSocietyPickerMenu(false, societyId, 'job', editGovTerritoryMenu, function(newChosenSociety, cancelled)
            if cancelled then
                return
            end

            societyId = newChosenSociety or nil
            editJobBtn:SetRightText(societyId or i18nU("none_f"))
        end)
    end)

    if MAP ~= 'ninja' then
        local editPercentRadarFineInput = editGovTerritoryMenu:AddInput(i18n("gov_territories_admin_radar_fine"), percentRadarFine and tostring(percentRadarFine) or nil, '50')
        editPercentRadarFineInput:SetIcon('percent')
        editPercentRadarFineInput:on('inputChange', function(value)
            local newPercent = tonumber(value)
            if not newPercent or newPercent <= 0 or newPercent > 100 then
                GAME.Notification(i18n("gov_territories_admin_invalid_percent"))
                editPercentRadarFineInput:SetValue(percentRadarFine and tostring(percentRadarFine) or nil)
                return
            end

            percentRadarFine = newPercent
        end)
    end

    editGovTerritoryMenu:SetActionButton({ label = i18n("save_changes"), icon = 'save' }):on('buttonPress', function()
        m:EmitServerCb('setGovTerritory', function(err)
            if err then
                GAME.Notification(i18n("gov_territories_admin_save_error"))
                return
            end

            GAME.Notification(i18n("gov_territories_admin_saved"))
            editGovTerritoryMenu:SwitchTo(govTerritoriesMenu)
        end, id, societyId, percentRadarFine)
    end)

    editGovTerritoryMenu:Refresh()
end

local function loadGovTerritoriesMenu()
    govTerritoriesMenu:Reset()

    for territoryId, territory in ipairs(m.GovTerritoryLabels) do
        local territoryBtn = govTerritoriesMenu:AddButton(territory)
        territoryBtn:SetRightText('➤')
        territoryBtn:SetIcon('map')
        territoryBtn:on('buttonPress', function()
            m:EmitServerCb('getGovTerritoryInfos', function(err, societyIdResult, percentResult)
                if err then
                    GAME.Notification(i18n("gov_territories_admin_fetch_error"))
                    return
                end

                loadEditGovTerritoryMenu(territoryId, societyIdResult, percentResult)
                govTerritoriesMenu:SwitchTo(editGovTerritoryMenu)
            end, territoryId)
        end)
    end

    govTerritoriesMenu:Refresh()
end

local function initMenu()
    govTerritoriesMenu = SEED.Classes.xMenu('gov_territories_admin', i18n("gov_territories_admin_title"), i18n("gov_territories_admin_subtitle"), true, false)
    editGovTerritoryMenu = SEED.Classes.xMenu('gov_territories_admin_edit', i18n("gov_territories_admin_edit_territory"), i18n("gov_territories_admin_edit_territory"), true, false)

    govTerritoriesMenu:on('beforeOpening', function()
        loadGovTerritoriesMenu()
    end)

    isInit = true
end

if not MATCH_PROJECT('rp:ninja') then
    adminMod:OnStarted(function()
        adminMod.adminServerManagementMenu:AddButton(i18n("gov_territories_admin_menu_label")):SetRightText('➤'):SetIcon('landmark'):on('buttonPress', function()
            if not isInit then
                initMenu()
            end

            adminMod.adminServerManagementMenu:SwitchTo(govTerritoriesMenu)
        end)
    end)
end