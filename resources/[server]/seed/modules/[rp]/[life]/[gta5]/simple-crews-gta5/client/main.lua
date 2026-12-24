--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if (Modules.Get('illegal-core-gta5') or {}).CrewsMode ~= 'simple-crews' then
    return
end

local m = iAm('simple-crews-gta5')
local CFG = m:CFG()

local targetSelection = Modules.Get('target-selection')

local crewMenu = nil
local crewMembersCache = {}

local CREW_MEMBERS_REQUEST_COOLDOWN <const> = 10 * 1000
local lastCrewMembersRequest = 0

m.activeCrew = nil

local function refreshMembersCache()
    local p = promise.new()

    m:TriggerServerCallback('getMembers', function(members)
        crewMembersCache = members

        table.sort(crewMembersCache, function(a, b)
            return a.firstname < b.firstname
        end)

        p:resolve()
    end)

    Citizen.Await(p)
end

local function openMyCrewMenu()
    if not crewMenu then
        crewMenu = SEED.Classes.xMenu('my_crew', i18n('crew'), i18n('crews_my_crew'))

        crewMenu:on('open', function()
            local crew = m.GetActiveCrew()
            if not crew then return end

            crewMenu:Reset()

            crewMenu:AddButton(i18n('layouts.words.name')):SetIcon('tag'):SetRightText(crew.name)

            local rank = CFG.CrewRanks[crew.extra.rankId]
            crewMenu:AddButton(i18n('category')):SetIcon('tags'):SetRightText(rank and rank.name or i18nU('unknown'))

            local gradeIdx, grade = CPlayer.GetCharacterSocietyGrade(crew, crew.gradeId)
            crewMenu:AddButton(i18n('crews_my_rank')):SetIcon('star'):SetRightText(gradeIdx ~= -1 and grade.label or i18nU('unknown'))

            crewMenu:AddButton(i18n('members_count')):SetIcon('users'):SetRightText(('%d/%d'):format(crew.membersCount, crew.extra.maxSlots))

            if grade.type == 'boss' then
                local membersSubmenu = SEED.Classes.xMenu('my_crew_members', i18n('members'), i18n('crews_members_management'))
                crewMenu:AddSubmenu(membersSubmenu):SetIcon('users')

                membersSubmenu:on('open', function()
                    membersSubmenu:Reset()

                    membersSubmenu:AddButton(i18n('crews_recruit')):SetIcon('plus'):on('buttonPress', function()
                        membersSubmenu:Show(false, true)

                        targetSelection.StartSelection(false, false, function(selectedPlayer, selectedPlayerServerId)
                            m:TriggerServerCallback('tryToRecruitMember', function(errorCode)
                                membersSubmenu:Show(true)

                                if errorCode then
                                    GAME.Notification(CFG.Errors[errorCode])
                                    return
                                end

                                GAME.Notification(i18n('crews_request_sent'))
                            end, selectedPlayerServerId)
                        end, function()
                            membersSubmenu:Show(true)
                        end)
                    end)

                    local currentTimer = GetGameTimer()
                    if (currentTimer - lastCrewMembersRequest) > CREW_MEMBERS_REQUEST_COOLDOWN then
                        lastCrewMembersRequest = currentTimer
                        refreshMembersCache()
                    end

                    for i = 1, #crewMembersCache do
                        local cachedMember = crewMembersCache[i]
                        local memberBtnDesc = i18n('crews_set_boss_desc')
                        local memberListBtn = membersSubmenu:AddList(('%s %s'):format(cachedMember[2], cachedMember[3]), { i18n('crews_kick'), i18n('crews_set_boss') }, memberBtnDesc):SetIcon('user')
                        local actionIndex = 1

                        memberListBtn:on('listChange', function(listIndex)
                            actionIndex = listIndex
                        end)

                        memberListBtn:on('buttonPress', function()
                            if actionIndex == 1 then
                                m:TriggerServerCallback('fireMember', function(errorCode)
                                    if errorCode then
                                        GAME.Notification(CFG.Errors[errorCode])
                                        return
                                    end

                                    table.remove(crewMembersCache, i)
                                    memberListBtn:Remove()
                                    membersSubmenu:SetIndex(1)
                                    GAME.Notification(i18n('crews_member_kicked'))
                                end, cachedMember[1])
                            elseif actionIndex == 2 then
                                m:TriggerServerCallback('setMemberAsBoss', function(errorCode)
                                    if errorCode then
                                        GAME.Notification(CFG.Errors[errorCode])
                                        return
                                    end

                                    membersSubmenu:Show(false, true)
                                    GAME.Notification(i18n('crews_boss_set'))
                                end, cachedMember[1])
                            end
                        end)
                    end

                    membersSubmenu:Refresh()
                end)
            end

            local leaveCrewDesc <const> = i18n('crews_leave_desc')
            crewMenu:AddButton(i18n('crews_leave'), leaveCrewDesc):SetIcon('door-open'):on('buttonPress', function()
                m:TriggerServerCallback('leaveCurrentCrew', function(errorCode)
                    if errorCode then
                        GAME.Notification(CFG.Errors[errorCode])
                        return
                    end

                    GAME.Notification(i18n('crews_left'))
                    crewMenu:Show(false)
                end)
            end)

            crewMenu:Refresh()
        end)
    end

    crewMenu:Show(not crewMenu:IsVisible(true), false)
end

local function openCrewMenu()
    if not m.GetActiveCrew() then
        GAME.Notification(i18n('crews_not_in_crew'))
        return
    end

    openMyCrewMenu()
end

m:OnNet('askForRecruitment', function(crewName)
    GAME.ChoiceNotification(crewName, i18n('offer'), i18n('crews_join_prompt'), 'CHAR_BLANK_ENTRY', nil, function()
        m:TriggerServerCallback('acceptRecruitment', function(errorCode)
            if errorCode then
                GAME.Notification(CFG.Errors[errorCode])
                return
            end

            GAME.Notification(i18n('crews_joined', crewName))
        end)
    end, function()
        m:EmitServer('denyRecruitment')
    end)
end)

m:OnNet('syncMembersCount', function(societyId, membersCount)
    local society = CPlayer.GetCharacterSociety(societyId)
    if not society then
        return
    end

    society.membersCount = membersCount
end)

SEED.On('playerSpawned', function(_, firstSpawn)
    if not firstSpawn then
        return
    end

    local character = CPlayer.Get('GM').character
    for i = 1, #character.societies do
        local society = character.societies[i]
        if society.type == 'crew' then
            m.activeCrew = society
            m:Emit('activeCrewReady')
            break
        end
    end
end)

GAME.RegisterControl('crew_menu', i18n('crew_menu'), 'f7'):on('pressed', openCrewMenu)