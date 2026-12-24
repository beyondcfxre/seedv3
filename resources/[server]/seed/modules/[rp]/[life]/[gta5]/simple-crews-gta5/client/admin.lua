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

local adminMod = Modules.Get('admin')

local govTerritories = Modules.Get('gov-territories')

local CREWS_REQUEST_COOLDOWN <const> = 10 * 1000

local lastCrewsRequest = 0
local crewsCache = {}
local crewsMembersCache = {}
local pendingCrewCreation = {}

local giveVehicleModel = nil

local function refreshCrewsCache()
    local p = promise.new()

    m:TriggerServerCallback('admin:getCrews', function(crews)
        table.sort(crews, function(a, b)
            return a.name < b.name
        end)

        crewsCache = crews
        p:resolve()
    end)

    Citizen.Await(p)
end

local function getCrewFromCache(crewId)
    for i = 1, #crewsCache do
        local crew = crewsCache[i]

        if crew.id == crewId then
            return crew
        end
    end

    return nil
end

adminMod:OnStarted(function()
    local menu = SEED.Classes.xMenu('admin_crews_management', i18n("simple_crews_admin_management"), i18n("crew_list"))
    local crewCreationMenu = SEED.Classes.xMenu('admin_crew_creation', i18n("add"), i18n("crew_creation"))
    local crewManagementMenu = SEED.Classes.xMenu('admin_crew_management', i18n("crew"), i18n("crew_management"))
    local crewMembersMenu = SEED.Classes.xMenu('admin_crew_members', i18n("simple_crews_admin_members"), i18n("simple_crews_admin_members_list"))
    local crewRankMenu = SEED.Classes.xMenu('admin_crew_rank', i18n("simple_crews_admin_rank"), i18n("ranks_list"))
    local crewGiveVehicleMenu = SEED.Classes.xMenu('admin_crew_give_vehicle', i18n("give_a_vehicle"), i18n("give_a_vehicle"))
    local currentCrewId = nil
    local rankBtns = {}

    crewManagementMenu:AddSubmenu(crewMembersMenu):SetIcon('users')
    crewManagementMenu:AddSubmenu(crewRankMenu):SetIcon('medal')
    crewManagementMenu:AddSubmenu(crewGiveVehicleMenu):SetIcon('car')

    crewManagementMenu:AddButton(i18nU("delete")):SetIcon('trash'):on('buttonPress', function()
        local crewId = currentCrewId
        if not crewId then
            return
        end

        m:TriggerServerCallback('admin:deleteCrew', function(errorCode)
            if errorCode then
                GAME.Notification(CFG.Errors[errorCode])
                return
            end

            for i = 1, #crewsCache do
                local crew = crewsCache[i]

                if crew.id == crewId then
                    table.remove(crewsCache, i)
                    break
                end
            end

            GAME.Notification(i18n("simple_crews_admin_deleted"))
            crewManagementMenu:Show(false)
        end, crewId)
    end)

    local function refreshRankBtns(crewRankId)
        for rankId, btn in pairs(rankBtns) do
            btn:SetRightText(rankId == crewRankId and i18n("selected") or '')
        end
    end

    for rankId, rank in pairs(CFG.CrewRanks) do
        rankBtns[rankId] = crewRankMenu:AddButton(rank.name):SetIcon('crown'):on('buttonPress', function()
            if not currentCrewId then
                return
            end

            m:TriggerServerCallback('admin:setCrewRank', function(errorCode)
                if errorCode then
                    GAME.Notification(CFG.Errors[errorCode])
                    return
                end

                local cachedCrew = getCrewFromCache(currentCrewId)
                if cachedCrew then
                    cachedCrew.rank = rankId
                end

                refreshRankBtns(rankId)
                GAME.Notification(i18n("simple_crews_admin_rank_selected"))
            end, currentCrewId, rankId)
        end)
    end

    menu:on('open', function()
        local currentTimer = GetGameTimer()
        if currentTimer - lastCrewsRequest > CREWS_REQUEST_COOLDOWN then
            lastCrewsRequest = currentTimer
            refreshCrewsCache()
        end

        menu:Reset()

        menu:AddSubmenu(crewCreationMenu):SetRightText('➤'):SetIcon('plus')

        for i = 1, #crewsCache do
            local crew = crewsCache[i]
            local crewBtn = menu:AddButton(crew.name):SetIcon('users')
            local rank = CFG.CrewRanks[crew.rank]

            crewBtn:SetRightText(i18n("simple_crews_admin_members_count", crew.membersCount, crew.maxSlots))
            crewBtn:SetDescription(i18n("simple_crews_admin_rank_desc", rank and rank.name or i18nU("unknown")))

            crewBtn:on('buttonPress', function()
                currentCrewId = crew.id
                menu:SwitchTo(crewManagementMenu)
            end)
        end

        menu:Refresh()
    end)

    crewMembersMenu:on('open', function()
        if not currentCrewId then
            return
        end

        if not crewsMembersCache[currentCrewId] then
            crewsMembersCache[currentCrewId] = { lastRequest = 0, members = {} }
        end

        local crewMembersCache = crewsMembersCache[currentCrewId]
        local currentTimer = GetGameTimer()
        if (currentTimer - crewMembersCache.lastRequest) > CREWS_REQUEST_COOLDOWN then
            crewMembersCache.lastRequest = currentTimer

            local p = promise.new()
            m:TriggerServerCallback('admin:getCrewMembers', function(members)
                crewMembersCache.members = members
                p:resolve()
            end, currentCrewId)

            Citizen.Await(p)
        end

        crewMembersMenu:Reset()

        if #crewMembersCache.members > 0 then
            for i = 1, #crewMembersCache.members do
                local member = crewMembersCache.members[i]
                local memberBtn = crewMembersMenu:AddButton(('%s %s'):format(member[2], member[3])):SetIcon('user')
                memberBtn:SetRightText(member[4])
                memberBtn:SetDescription(i18n("simple_crews_admin_character_id", member[1]))
            end
        else
            crewMembersMenu:AddButton(i18n("layouts.words.no_members")):SetIcon('user-x')
        end

        crewMembersMenu:Refresh()
    end)

    crewRankMenu:on('open', function()
        if not currentCrewId then return end

        local crew = getCrewFromCache(currentCrewId)
        if not crew then return end

        refreshRankBtns(crew.rank)
    end)

    local giveVehModelInput = crewGiveVehicleMenu:AddInput(i18n("vehicle_model"), giveVehicleModel, 'adder'):SetIcon('car'):SetMaxLength(30)
    giveVehModelInput:on('inputChange', function(value)
        if not IsModelValid(value) or not IsModelAVehicle(value) then
            GAME.Notification(i18n("r_invalid_s_model"))
            giveVehModelInput:SetValue(giveVehicleModel)
            return
        end

        giveVehicleModel = value
    end)

    local giveVehicleAmount = 1

    local giveVehAmountInput = crewGiveVehicleMenu:AddInput(i18nU("amount"), tostring(giveVehicleAmount), '1'):SetIcon('hash'):SetMaxLength(2)
    giveVehAmountInput:on('inputChange', function(value)
        local newAmount = math.tointeger(tonumber(value))

        if not newAmount or newAmount < 1 or newAmount > adminMod.MaxGivenSocietyVehicles then
            GAME.Notification(i18nU("invalid_amount"))
            giveVehAmountInput:SetValue(tostring(giveVehicleAmount))
            return
        end

        giveVehicleAmount = newAmount
    end)

    local territoryBtn = crewGiveVehicleMenu:AddList(i18n("territory"), govTerritories.GovTerritoryLabels):SetIcon('map')

    crewGiveVehicleMenu:SetActionButton({ label = i18n("confirm") }):on('buttonPress', function()
        local territory = govTerritories.GovTerritoryList[territoryBtn:GetListIndex()]
        m:EmitServer('admin:giveCrewVehicle', currentCrewId, giveVehicleModel, territory, giveVehicleAmount)
        crewGiveVehicleMenu:Show(false)
    end)

    crewGiveVehicleMenu:on('close', function()
        giveVehModelInput:SetValue(nil)
        giveVehicleModel = nil

        giveVehicleAmount = 1
        giveVehAmountInput:SetValue(tostring(giveVehicleAmount))

        territoryBtn:SetListIndex(1)
    end)

    crewCreationMenu:on('beforeOpening', function()
        crewCreationMenu:Reset()

        local nameInput = crewCreationMenu:AddInput(i18n("layouts.words.name"), pendingCrewCreation.name, i18n("crew_name")):SetIcon('type'):SetMinLength(1)
        nameInput:on('inputChange', function(value)
            pendingCrewCreation.name = value
        end)

        crewCreationMenu:SetActionButton({ label = i18n("create"), icon = 'plus' }):on('buttonPress', function()
            if not pendingCrewCreation.name then
                GAME.Notification(i18n("simple_crews_admin_no_name"))
                return
            end

            m:TriggerServerCallback('admin:createCrew', function(errorCode, crewId)
                if errorCode then
                    GAME.Notification(CFG.Errors[errorCode])
                    return
                end

                local defaultRankId <const> = 1

                crewsCache[#crewsCache + 1] = {
                    id = crewId,
                    name = pendingCrewCreation.name,
                    membersCount = 0,
                    maxSlots = CFG.CrewRanks[defaultRankId].baseSlots,
                    rank = defaultRankId
                }

                table.wipe(pendingCrewCreation)
                crewCreationMenu:Show(false)
                GAME.Notification(i18n("simple_crews_admin_created"))
            end, pendingCrewCreation)
        end)

        crewCreationMenu:Refresh()
    end)

    adminMod.adminServerManagementMenu:AddButton(i18n("simple_crews_admin_management")):SetRightText("➤"):SetIcon('crosshair'):on('buttonPress', function()
        if not CPlayer.HasPermission('manage_crews') then
            GAME.Notification(i18n("no_permission"))
            return
        end

        adminMod.adminServerManagementMenu:SwitchTo(menu)
    end)
end)