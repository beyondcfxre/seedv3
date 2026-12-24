--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("jobsbuilder")
local CFG = m:CFG()

local eco = Modules.Get('economy')

local function paycheckNotification(msg)
    GAME.AdvancedNotification(i18nU('bank'), i18n('paycheck'), msg, 'CHAR_BANK_FLEECA', 9)
end

m:OnNet('paychecksReport', function(paychecksReport)
    local reportStrDump = {}

    for i = 1, #paychecksReport do
        local report = paychecksReport[i]
        local society = CPlayer.GetCharacterSociety(report[1])
        if not society then
            IO.Debug('paychecksReport: society not found', report[1], report[2], report[3])
            goto continue
        end

        local reportErr = report[3]
        if reportErr then
            IO.Debug('paychecksReport: report error', society.name, report[2], reportErr)
            reportStrDump[#reportStrDump + 1] = ("%s: ~r~%s~s~"):format(society.name, i18n('paycheck_impossible'))
            goto continue
        end

        local rewardStr = SEED.LocalizeCurrency(report[2], 'cash', true)
        reportStrDump[#reportStrDump + 1] = ("%s: ~g~%s~s~"):format(society.name, rewardStr)

        ::continue::
    end

    if CPlayer.IsRank('vip') then
        local playerRank = CPlayer.GetHighestRank()
        local rewardStr = eco.SLA(CFG.RanksSalaries[playerRank], eco.AT.MIXED, 'cash', true)
        reportStrDump[#reportStrDump + 1] = i18n('state_help', rewardStr)
    end

    if #reportStrDump == 0 then
        return
    end

    paycheckNotification(i18n('paycheck_received', table.concat(reportStrDump, '~n~')))
end)

m:OnNet('paycheckGeneralizedReport', function(reportType)

    local playerRank = CPlayer.GetHighestRank()
    if reportType == 1 then
        local isVIP = CPlayer.IsRank('vip')
        local reward = isVIP and CFG.RanksSalaries[playerRank] or CFG.UnemployedSalary
        local rewardStr = eco.SLA(reward, eco.AT.MIXED, 'cash', true)
        paycheckNotification(i18n('paycheck_report_1', isVIP and '(VIP) ' or '', rewardStr))
    elseif reportType == 2 then
        if CPlayer.IsRank('vip') then
            local rewardStr = eco.SLA(CFG.RanksSalaries[playerRank], eco.AT.MIXED, 'cash', true)
            paycheckNotification(i18n('paycheck_report_2_vip', rewardStr))
        else
            paycheckNotification(i18n('paycheck_report_2'))
        end
    elseif reportType == 3 then
        if CPlayer.IsRank('vip') then
            local rewardStr = eco.SLA(CFG.RanksSalaries[playerRank], eco.AT.MIXED, 'cash', true)
            paycheckNotification(i18n('paycheck_report_3_vip', rewardStr))
        else
            paycheckNotification(i18n('paycheck_report_3'))
        end
    elseif reportType == 4 then
        local rewardStr = eco.SLA(CFG.RanksSalaries[playerRank], eco.AT.MIXED, 'cash', true)
        paycheckNotification(i18n('paycheck_report_4', rewardStr))
    end
end)