--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("society")

local ui = Modules.Get("ui")

function m.HideManagementUi()
    m.isManagementUiVisible = false

    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "enterprise", data = { visible = false } })
    ui.vueUi:Unfocus()
end

local UiReceivers = {
    ["enterprise_hideUI"] = function(data, cb)
        m.CloseSocietyManagement()
        cb({})
    end,

    ["enterprise_recruit"] = function(data, cb)
        m.Recruit()
        cb({})
    end,

    ["enterprise_fireEmployee"] = function(data, cb)
        m.FireMember(data.characterId)
        cb({})
    end,

    ["enterprise_stopService"] = function(data, cb)
        m.StopService(data.characterId)
        cb({})
    end,

    ["enterprise_resetServicesTimes"] = function(data, cb)
        m.ResetServicesTimes()
        cb({})
    end,

    ["enterprise_editService"] = function(data, cb)
        m.EditService(data.id, data.startTime, data.endTime)
        cb({})
    end,

    ["enterprise_editServices"] = function(data, cb)
        m.EditServices(data.services)
        cb({})
    end,

    ["enterprise_deleteService"] = function(data, cb)
        m.DeleteService(data.id)
        cb({})
    end,

    ["enterprise_addService"] = function(data, cb)
        m.AddService(data.characterId, data.startTime, data.endTime)
        cb({})
    end,

    ["enterprise_changeEmployeeGrade"] = function(data, cb)
        m.ChangeMemberGrade(data.characterId, data.gradeId)
        cb({})
    end,

    ["enterprise_getAnnouncementsHistory"] = function(data, cb)
        m.GetAnnouncementsHistory(function(history)
            cb(history)
        end)
    end,

    ["enterprise_getOpeningHoursHistory"] = function(data, cb)
        m.GetOpeningHoursHistory(function(history)
            cb(history)
        end)
    end,

    ["enterprise_getVehicleSales"] = function(data, cb)
        m.GetVehicleSales(data.page, data.search, data.sortKey, data.sortDirection, cb)
    end,

    ["enterprise_toggleOpenState"] = function(data, cb)
        m.ToggleOpenSociety(function(isOpened)
            cb({ isOpened = isOpened })
        end)
    end,

    ["enterprise_setEmployeePrefix"] = function(data, cb)
        m.SetMemberPrefix(data.characterId, data.prefix)
        cb({})
    end,

    ["enterprise_declareTurnover"] = function(data, cb)
        m.DeclareTurnover(data.amount, data.note)
        cb({})
    end,

    ["enterprise_washMoney"] = function(data, cb)
        m.WashMoney(data.amount)
        cb({})
    end,

    ["enterprise_addGrade"] = function(data, cb)
        m.AddGrade(data.label, data.salary, data.permissions, data.permissionsGroups, data.serviceZoneDistance)
        cb({})
    end,

    ["enterprise_editGrade"] = function(data, cb)
        m.EditGrade(data.gradeId, data.label, data.salary, data.permissions, data.permissionsGroups,
            data.serviceZoneDistance)
        cb({})
    end,

    ["enterprise_deleteGrade"] = function(data, cb)
        m.DeleteGrade(data.gradeId)
        cb({})
    end,

    ["enterprise_updateGradePosition"] = function(data, cb)
        m.UpdateGradePosition(data.gradeId, data.position)
        cb({})
    end,

    ["enterprise_saveSettings"] = function(data, cb)
        m.SaveSettings(data.settings)
        cb({})
    end,

    ["enterprise_deleteRecruitment"] = function(data, cb)
        m.DeleteRecruitment(data.recruitmentId)
        cb({})
    end,

    ["enterprise_markRecruitmentRead"] = function(data, cb)
        m.MarkRecruitmentAsRead(data.recruitmentId)
        cb({})
    end,

    ["enterprise_markRecruitmentUnread"] = function(data, cb)
        m.MarkRecruitmentAsUnread(data.recruitmentId)
        cb({})
    end,

    ["enterprise_openPhone"] = function(data, cb)
        m.CloseSocietyManagement()
        m.OpenPhone(data.phoneNumber)
        cb({})
    end,
}

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        local receiver = UiReceivers[data.action]
        if receiver then
            receiver(data, cb)
        end
    end)
end)
