--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('personalmenu')
local CFG <const> = m:CFG()

local voice = Modules.Get('voice')

local ui = Modules.Get('ui')

local items = Modules.Get('items')

local weaponsMod = Modules.Get('weapons')

local pauseMenu = Modules.Get('pausemenu')

m.characterHudVisible = true
m.gpsVisible = true

m.streamerMode = GetResourceKvpInt('personalmenu:streamer_mode') ~= 0

function m.GetPersonalMenu(cb)
    if not m.personalMenu then
        m:On('personalMenuCreated', function()
            cb(m.personalMenu)
        end)

        return
    end

    cb(m.personalMenu)
end

function m.CreatePersonalMenu()
    m.personalMenu = SEED.Classes.xMenu('personal_menu', i18n('personal_menu'), i18n('available_categories'))
    m:Emit('personalMenuCreating')

    m.AddSkillsMenu()

    if IS_RDR3 then
        m.AddWalkingStyles()
    end

    if voice then
    end

    m.RegisterSettings()

    m:Emit('personalMenuCreated')
end

function m.OpenPersonalMenu()
    m.personalMenu:Show(not m.personalMenu:IsVisible(true), false)
end

function m.AddSkillsMenu()
    if not GlobalCFG.Skills or not next(GlobalCFG.Skills) then return end
    m.skillsMenu = SEED.Classes.xMenu('personal_skills_menu', i18n('skills'), i18n('skills_list'))
    m.personalMenu:AddSubmenu(m.skillsMenu):SetIcon('sparkles')

    m.skillsMenu:on('open', function()
        m.LoadSkillsMenu()
    end)
end

function m.LoadSkillsMenu()
    local GM_DATA = CPlayer.Get('GM')
    local skills = GM_DATA.character.skills

    m.skillsMenu:Reset()

    for skillType, skillData in pairs(skills) do
        local skillBtn = m.skillsMenu:AddButton(GlobalCFG.Skills[skillType].label, GlobalCFG.Skills[skillType].description):SetIcon('dumbbell')

        skillBtn:SetRightText(SEED.GetSkillStageByPoints(skillData.points))
    end

    m.skillsMenu:Refresh()
end

function m.AddWalkingStyles()
    local lastWalkingStyle = nil
    local walkingStylesLabel = {}

    for i = 1, #CFG.WalkingStyles do
        walkingStylesLabel[#walkingStylesLabel + 1] = CFG.WalkingStyles[i].label
    end

    m.personalMenu:AddList('Démarche', walkingStylesLabel):SetIcon('footprints'):on('listChange', function(listIndex)
        if CPlayer.GetFlag(E.PlayerFlags.StopWalkingStyleChanges) then
            GAME.Notification('~COLOR_RED~Impossible~s~ de changer de démarche.')
            return
        end

        local playerPed = CPlayer().Ped

        if lastWalkingStyle then
            SetPedBlackboardBool(playerPed, lastWalkingStyle, false, -1)
        end

        local walkingStyle = CFG.WalkingStyles[listIndex]
        lastWalkingStyle = walkingStyle.name

        SetPedBlackboardBool(playerPed, lastWalkingStyle, true, -1)
        GAME.Notification('Nouvelle démarche : ~COLOR_BLUE~' .. walkingStyle.label)
    end)
end

function m.AddVoiceModes()
    local voiceModesCfg = voice:CFG().VoiceModes
    local voiceModesLabel = {}

    for i = 1, #voiceModesCfg do
        voiceModesLabel[#voiceModesLabel + 1] = voiceModesCfg[i][2]
    end

    m.personalMenu:AddList(i18n("personalmenu_voice_mode"), voiceModesLabel, i18n("personalmenu_voice_mode_desc"), voice.voiceModeIdx):SetIcon('mic'):on('listChange', function(listIndex)
        local voiceMode = voiceModesCfg[listIndex]
        voice.SetVoiceMode(listIndex)
        GAME.Notification(i18n("personalmenu_voice_mode_changed", voiceMode[2]))
    end)
end

function m.RegisterSettings()
    m.gpsVisible = pauseMenu.RegisterSetting("hud.minimap", true, function(visible)
        m.gpsVisible = visible
        ui.RefreshHudComponentSetting(ui.HudComponent.MINIMAP)
    end)

    m.characterHudVisible = pauseMenu.RegisterSetting("hud.visible", true, function(visible)
        m.characterHudVisible = visible
        ui.RefreshHudComponentSetting(ui.HudComponent.STATUSES)
        if MATCH_PROJECT('rp:ninja') then
            ui.ChangeHudComponentVisibility(ui.HudComponent.XP_BAR, visible)
            ui.ChangeHudComponentVisibility(ui.HudComponent.COMPASS, visible)
        end
    end)

    m.streamerMode = pauseMenu.RegisterSetting("streaming.mode", m.streamerMode, function(enabled)
        m.streamerMode = enabled
    end)

    if voice then
        pauseMenu.RegisterSetting("voice.safe", voice.safeVoice, voice.ToggleSafeVoice)

        if IS_GTA5 then
            voice.SetRangePreview(pauseMenu.RegisterSetting("voice.rangePreview", false, voice.SetRangePreview))
        end
    end

    if weaponsMod and not CHECK_SERVER_ID("hurricane") and not MATCH_PROJECT('rp:ninja') then
        pauseMenu.RegisterSetting("weapons.blankShot", false, weaponsMod.EnableBlankshot)

        SEED.On('playerSpawned', function(_, firstSpawn)
            if firstSpawn and pauseMenu.GetSetting("weapons.blankShot") then
                weaponsMod.EnableBlankshot(true)
            end
        end)
    end
end
