--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('rcore-activities')

local dartsGamemodes = {i18n("rcore_darts_reach_zero"), i18n("rcore_darts_max_score")}
local dartsGamemodesOptions = {{"201", "301", "501", "701"}, {"100", "200", "500", "700"}}

function m.RefreshDartsMenu(coords, onCloseCb)
    m.dartsCfgMenu:Reset()
    local nbPlayersList = m.dartsCfgMenu:AddList(i18n('players'), {"1", "2"}, '', 1):SetIcon('users')
    local gamemodeList = m.dartsCfgMenu:AddList(i18nU('game_mode'), dartsGamemodes, '', 1):SetIcon('target')
    local gamemodeCfgList = m.dartsCfgMenu:AddList(i18n('rcore_darts_starting_score'), dartsGamemodesOptions[1], '', 1):SetIcon('hash')

    m.dartsCfgMenu:AddButton(i18n('play'), ''):SetIcon('play'):on('buttonPress', function()
        local nbPlayers = nbPlayersList:GetListIndex()
        local selectedGamemodeIndex = gamemodeList:GetListIndex()
        local selectedGamemodeScoreIndex = gamemodeCfgList:GetListIndex()
        local gamemodeCfg = dartsGamemodesOptions[selectedGamemodeIndex][selectedGamemodeScoreIndex]
        local characterFullName = CPlayer.GM.character.firstname .. CPlayer.GM.character.lastname

        TriggerServerEvent("rcore_darts:server:newGame", tonumber(selectedGamemodeIndex), tonumber(gamemodeCfg),
                { coords = coords, name = characterFullName }, false, false, false, false,
                tonumber(nbPlayers), false, nil)

        m.dartsCfgMenu:Show(false)
        onCloseCb()
    end)

    gamemodeList:on('listChange', function(listIndex)
        local dartsGamemode = dartsGamemodes[listIndex]
        gamemodeCfgList:SetListIndex(1)
        gamemodeCfgList:SetListContent(dartsGamemodesOptions[listIndex])
        gamemodeCfgList:SetText(dartsGamemode)
    end)
end