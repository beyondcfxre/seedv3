--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('admin')

local reportCountMenu = SEED.Classes.xMenu("admin_report_count", i18n("admin_reports_taken"), i18n("admin_staffs_list"))

m:OnNet('openReportCountMenu', function(reportsList)
    reportCountMenu:Reset()

    reportCountMenu:AddButton(i18n("admin_copy_content")):SetIcon('copy'):on('buttonPress', function()
        local contentList = {}

        for i = 1, #reportsList do
            local report = reportsList[i]
            contentList[i] = ('%s	%s'):format(report.name, report.count)
        end

        reportCountMenu:Show(false)
        SEED.CopyToClipboard(table.concat(contentList, '\n'))
        reportCountMenu:Show(true)
    end)

    table.sort(reportsList, function(a, b)
        return a.count > b.count
    end)

    for i = 1, #reportsList do
        local report = reportsList[i]
        reportCountMenu:AddButton(report.name):SetIcon('user'):SetRightText(report.count)
    end

    reportCountMenu:Show(true)
end)
