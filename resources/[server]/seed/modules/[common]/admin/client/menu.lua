--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('admin')
local CFG = m:CFG()

local inventory = Modules.Get('inventory')

local items = Modules.Get('items')

local personalMenu = Modules.Get('personalmenu')

local propertiesMod = Modules.Get('properties-gta5')

local drugSelling = Modules.Get('drugs-selling-gta5')

local petsShop = Modules.Get('pets-shop-gta5')

local target = Modules.Get('target')

local vehicleMod = Modules.Get('vehicle')

local rageMenu = Modules.Get('rage-menu')

local illegalCore = Modules.Get('illegal-core-gta5')

local illegalEvents = Modules.Get('illegal-events-gta5')

local craftingMod = Modules.Get("crafting-gta5")

local ui = Modules.Get("ui")

local govTerritories = Modules.Get('gov-territories')

local itemSearch = nil

local lastPlayersListRequest, lastSocietiesRequest, lastRolesRequest, lastSocietiesListRequest = 0, 0, 0, 0
local PLAYER_LIST_REQUEST_COOLDOWN, SOCIETIES_LIST_REQUEST_COOLDOWN, SOCIETIES_REQUEST_COOLDOWN, ROLES_REQUEST_COOLDOWN <const> = 10 * 1000, 30 * 1000, 5 * 1000, 30 * 1000
local WARP_INTO_VEHICLE_TIMEOUT <const> = 5000

local currentPlayer = nil
local currentCategoryItems = nil

local reports = {}
local reportsLen = 0

local onlineStaffs = 0
local staffsInService = 0

local cachedRoles = {}
local cachedOwnedVehicles = {}

m.ignorePlayersListRefresh = false

m.seePlayersBlips = false

local crewTagsVisibleKvp = GetResourceKvpInt('admin:crew_tags_visible')
if crewTagsVisibleKvp == nil then
    SetResourceKvpInt('admin:crew_tags_visible', 1)
end

m.crewTagsVisible = GetResourceKvpInt('admin:crew_tags_visible') == 1
m.staffHudVisible = GetResourceKvpInt('admin:hide_staff_hud') == 0

local toggledPlayersBlipsAt = 0

local function ensureStaffHudVisible()
    if not m.staffHudVisible then
        if not CPlayer.HasPermission('hide_staff_hud') then
            SetResourceKvpInt('admin:hide_staff_hud', 0)
            return true
        end

        return false
    end

    if not personalMenu.characterHudVisible then
        return not CPlayer.HasPermission('hide_staff_hud')
    end

    return true
end

local function kickPlayer(targetServerId, confirmedCb, cancelledCb)
    local inputBox = SEED.Classes.InputBox(i18n("reason"), { maxCharacters = 50 })

    inputBox:on('confirmed', function(result)
        inputBox:Close()

        if confirmedCb then
            confirmedCb(result)
        end

        if result == '' then
            return
        end

        m:EmitServer('kickPlayer', targetServerId, result)
    end)

    inputBox:on('cancelled', function()
        if cancelledCb then
            cancelledCb()
        end
    end)
end

function m.IsMe(serverId)
    return tonumber(currentPlayer.id) == serverId
end

if DEV then
    function m.IsMe()
        return false
    end
end

function m.OpenPlayerAdminMenu(targetPlayer, isServerId)
    local targetPlayerServerId
    if isServerId then
        targetPlayerServerId = targetPlayer
    else
        targetPlayerServerId = GetPlayerServerId(targetPlayer)
    end

    m:TriggerServerCallback('getPlayerMenuData', function(playerData)
        if not playerData then
            GAME.Notification(i18n("admin_player_not_found"))
            return
        end

        currentPlayer = playerData
        m.CreatePlayerActionsMenu()
        m.adminPlayersMenu:SwitchTo(m.adminPlayerActionsMenu)
    end, targetPlayerServerId)
end

function m.IsInStaffMode(noBypass)
    if DEV then
        if noBypass then
            return m.staffMode
        end

        return true
    end

    return m.staffMode or (not noBypass and CPlayer.HasPermission('bypass_staff_mode'))
end

function m.OpenToNextMenu(menu, checkStaffMode)
    if checkStaffMode and not m.IsInStaffMode() then
        GAME.Notification(i18n("admin_staff_mode_required"))
        return false
    end

    m.adminMenu:SwitchTo(menu)
    return true
end

m.adminMenu = nil
function m.CreateAdminMenu()
    m.adminMenu = SEED.Classes.xMenu('admin_menu', i18n("administration"), i18n("available_options"))

    m.adminMenu:on('open', function()
        if m.ignorePlayersListRefresh then
            m.ignorePlayersListRefresh = false
        end
    end)

    m.CreateSelfMenu()
    m.CreateSelfTeleportMenu()
    m.CreatePlayersMenu()
    m.CreateSocietiesMenu()
    m.CreatePlayerActionsMenu()
    m.CreatePlayerCharactersMenu()
    m.CreateServerManagementMenu()
    m.CreatePlayerFinancesMenu()
    m.CreatePlayerBillsMenu()
    m.CreateReportsMenu()
    m.CreateBansSearchMenu()

    if IS_GTA5 then
        m.CreateSpawnMenu()
    end

    if DEV and IS_GTA5 then
        m.CreateMaskMenu()
    end

    m.CreatePreferencesMenu()

    m:Emit('adminMenuCreated')
end

function m.CreateSelfMenu()
    m.adminSelfMenu = SEED.Classes.xMenu('admin_self_menu', i18n("me"), i18n("actions"))

    m.adminMenu:AddButton(i18n("me")):SetRightText("➤"):SetIcon('user'):on("buttonPress", function()
        m.OpenToNextMenu(m.adminSelfMenu)
    end)

    m.adminSelfMenu:AddButton(i18n("teleportation")):SetRightText("➤"):SetIcon('locate'):on("buttonPress", function()
        if not m.IsInStaffMode() then
            GAME.Notification(i18n("admin_staff_mode_required"))
            return
        end

        m.adminSelfMenu:SwitchTo(m.adminSelfTeleportMenu)
    end)

    m.shadowTraceBtn = m.adminSelfMenu:AddCheckbox('Shadow Trace', false):SetIcon('log-in')
    m.shadowTraceBtn:on('checkboxChange', function(checked)
        if not m.IsInStaffMode() then
            GAME.Notification(i18n("admin_staff_mode_required"))
            m.shadowTraceBtn:SetChecked(not checked)
            return
        end

        m:EmitServer('toggleShadowTrace')
    end)

    m.invicibilityBtn = m.adminSelfMenu:AddCheckbox(i18n("invincibility"), m.invincibilityActive):SetIcon('shield')
    m.invicibilityBtn:on('checkboxChange', function(checked)
        if not m.IsInStaffMode() then
            GAME.Notification(i18n("admin_staff_mode_required"))
            m.invicibilityBtn:SetChecked(not checked)
            return
        end

        m.ToggleInvincibility(checked)
    end)

    m.invisibilityBtn = m.adminSelfMenu:AddCheckbox(i18n("invisibility"), m.invisibilityActive):SetIcon('eye')
    m.invisibilityBtn:on('checkboxChange', function(checked)
        if not m.IsInStaffMode() then
            GAME.Notification(i18n("admin_staff_mode_required"))
            m.invisibilityBtn:SetChecked(not checked)
            return
        end

        m.ToggleInvisibility(checked)
    end)

    m.bypassDoorsBtn = m.adminSelfMenu:AddCheckbox(i18n("admin_open_all_doors"), m.staffDoorsEnabled):SetIcon('door-closed')
    m.bypassDoorsBtn:on('checkboxChange', function(checked)
        if not m.IsInStaffMode() then
            GAME.Notification(i18n("admin_staff_mode_required"))
            m.bypassDoorsBtn:SetChecked(not checked)
            return
        end

        m.staffDoorsEnabled = checked
    end)

    m.adminSelfMenu:AddButton(i18n("admin_set_ped")):SetIcon('user'):on('buttonPress', function()
        if not CPlayer.HasPermission('change_appearance') then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        if m.IsInStaffMode(true) then
            GAME.Notification(i18n("admin_cant_change_ped_staff_mode"))
            return
        end

        m.OpenPedPickerMenu(function(chosenPedModelKey)
            if not chosenPedModelKey then
                GAME.Notification(i18n("admin_no_ped_selected"))
                return
            end

            CPlayer.SetModel(chosenPedModelKey, nil, true)
        end, m.adminSelfMenu)
    end)

    local changeSkinButton = m.adminSelfMenu:AddButton(i18nU("change_skin"))
    changeSkinButton:SetIcon('shirt'):SetRightText("➤")
    changeSkinButton:on('buttonPress', function()
        if not CPlayer.HasPermission('change_appearance') then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        if m.IsInStaffMode(true) then
            GAME.Notification(i18n("admin_cant_change_appearance_staff_mode"))
            return
        end

        m.OpenSkinChangerMenu(m.adminSelfMenu)
    end)

    m.adminSelfMenu:AddButton(i18n("admin_restore_ped")):SetIcon('rotate-cw'):on('buttonPress', function()
        if not CPlayer.HasPermission('change_appearance') then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        if m.IsInStaffMode(true) then
            GAME.Notification(i18n("admin_cant_restore_ped_staff_mode"))
            return
        end

        local charSkin = CPlayer.Get('GM').character.skin
        CPlayer.SetModel(charSkin.model, nil, true)
        CPlayer.ApplySkin(charSkin, true)

        GAME.Notification(i18n("admin_ped_restored"))
    end)

    m.adminSelfMenu:AddButton(i18n("admin_explode_vehicle")):SetIcon('bomb'):on('buttonPress', function()
        if not CPlayer.HasPermission('explode_vehicle') then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        if not m.IsInStaffMode() then
            GAME.Notification(i18n("admin_staff_mode_required"))
            return
        end

        if not CPlayer().InVehicle then
            GAME.Notification(i18n("admin_must_be_in_vehicle"))
            return
        end

        NetworkExplodeVehicle(CPlayer().Vehicle, true, false, false)
    end)

    if m.CreateSkinChangerMenu then
        m.CreateSkinChangerMenu()
    end
end

function m.CreateSelfTeleportMenu()
    m.adminSelfTeleportMenu = SEED.Classes.xMenu('admin_self_teleport_menu', i18n("teleportation"), i18n("actions"))

    m.adminSelfTeleportMenu:AddButton(i18n("admin_teleport_waypoint")):SetIcon('map-pin'):on('buttonPress', function()
        m.TeleportToWaypoint()
    end)

    local vehicleTeleportInput = m.adminSelfTeleportMenu:AddInput(i18n("admin_teleport_vehicle"), nil, i18n("admin_plate_or_id")):SetIcon('car'):SetMinLength(1)
    vehicleTeleportInput:on('inputChange', function(value)
        vehicleTeleportInput:SetValue(nil)

        m:TriggerServerCallback("getVehicleCoordsFromSearch", function(err, vehicleCoords)
            if err then
                if err == 0x2 then
                    GAME.Notification(i18n("admin_no_vehicle_found_search"))
                end

                return
            end

            SEED.DoScreenFadeOut(250)
            Wait(250)

            GAME.Teleport(CPlayer().Ped, vehicleCoords, { noOffset = true, withVehicle = true })

            SEED.DoScreenFadeIn(500)
            GAME.Notification(i18n("admin_teleported_to_vehicle"))
        end, value)
    end)

    local lootTeleportInput = m.adminSelfTeleportMenu:AddInput(i18n("admin_teleport_loot"), nil, "ID"):SetIcon('box')
    lootTeleportInput:on('inputChange', function(value)
        local lootId = tonumber(value)
        if not lootId or lootId < 0 then
            lootTeleportInput:SetValue(nil)
            return
        end

        lootTeleportInput:SetValue(nil)

        m:TriggerServerCallback('getDroppedLootCoords', function(err, coords)
            if err then
                if err == 0x2 then
                    GAME.Notification(i18n("admin_no_loot_found_id"))
                end

                return
            end

            SEED.DoScreenFadeOut(250)
            Wait(250)

            GAME.Teleport(CPlayer().Ped, coords, { withVehicle = true })
            SEED.DoScreenFadeIn(500)

            GAME.Notification(i18n("admin_teleported_to_loot"))
        end, lootId)
    end)
end

function m.OpenPlayersMenu(customPlayersList)
    if not m.OpenToNextMenu(m.adminPlayersMenu, true) then
        return
    end

    if m.ignorePlayersListRefresh then
        return
    end

    if not customPlayersList then
        local timeNow = GetGameTimer()

        if (timeNow - lastPlayersListRequest) < PLAYER_LIST_REQUEST_COOLDOWN then
            return
        end

        lastPlayersListRequest = timeNow

        m:TriggerServerCallback('getPlayersList', function(playersList)
            if not playersList then
                m.RefreshPlayersMenu({})
                return
            end

            m.RefreshPlayersMenu(playersList, nil, nil, nil, false)
        end)
    else
        m.RefreshPlayersMenu(customPlayersList, nil, nil, nil, true)
    end
end

function m.CreatePlayersMenu()
    m.adminPlayersMenu = SEED.Classes.xMenu('admin_players_menu', i18n("players"), i18n("admin_players_list"))

    m.adminMenu:AddButton(i18n("players")):SetRightText("➤"):SetIcon('users'):on("buttonPress", function()
        m.OpenPlayersMenu()
    end)
end

local function fetchSocietiesList()
    lastSocietiesListRequest = GetGameTimer()
    m:EmitServerCb('getSocietiesList', function(societiesList)
        if not societiesList then
            m.RefreshSocietiesMenu({})
            return
        end

        m.RefreshSocietiesMenu(societiesList)
    end)
end

function m.OpenSocietiesMenu()
    local menu = m.adminSocietiesMenu
    if not m.OpenToNextMenu(menu, true) then
        return
    end

    local timeNow = GetGameTimer()
    if lastSocietiesListRequest > 0 and (timeNow - lastSocietiesListRequest) < SOCIETIES_LIST_REQUEST_COOLDOWN then
        return
    end

    fetchSocietiesList()
end

function m.CreateSocietiesMenu()
    m.adminSocietiesMenu = SEED.Classes.xMenu('admin_societies_menu', i18n("admin_jobs_crews"), i18n("admin_societies_list"))
    m.adminSocietiesMenu:SetSearchable(true, i18n("search_a_society"))
    m.adminSocietyActionMenu = SEED.Classes.xMenu('admin_society_action_menu', i18n("society"), i18n("actions"))
    m.adminSocietyMembersMenu = SEED.Classes.xMenu('admin_society_members_menu', i18n("members"), i18n("admin_members_list"))
    m.adminSocietyGradesMenu = SEED.Classes.xMenu('admin_society_grades_menu', i18n("grades"), i18n("admin_grades_list"))
    m.adminSocietyVehiclesMenu = SEED.Classes.xMenu('admin_society_vehicles_menu', i18nU("vehicles"), i18n("admin_society_vehicles_list"))
    m.adminSocietyVehiclesMenu:SetSearchable(true, i18n("search_a_vehicle"))
    m.adminSocietyVehicleActionsMenu = SEED.Classes.xMenu('admin_society_vehicle_action_menu', i18n("vehicle"), i18n("available_actions"))
    m.adminSocietyGiveVehicleMenu = SEED.Classes.xMenu('admin_society_give_vehicle_menu', i18n("give_a_vehicle"), i18n("service_vehicle"))
    m.adminSocietyDeleteConfirmMenu = SEED.Classes.xMenu('admin_society_delete_confirm_menu', i18n("confirmation"), '')

    m.adminMenu:AddButton(i18n("admin_jobs_crews")):SetRightText('➤'):SetIcon('users'):on('buttonPress', function()
        if not CPlayer.HasPermission('access_societies_list') then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        m.OpenSocietiesMenu()
    end)
end

function m.CreatePreferencesMenu()
    m.adminPreferencesMenu = SEED.Classes.xMenu('admin_preferences_menu', i18n("preferences"), i18n("admin_preferences_list"))

    local seePlayersBlipsCheckbox = m.adminPreferencesMenu:AddCheckbox(i18n("admin_players_blips")):SetIcon('map-pin')

    seePlayersBlipsCheckbox:on('checkboxChange', function(checked)
        if not CPlayer.HasPermission('see_players_blips') then
            GAME.Notification(i18nU('no_access_functionality'))
            seePlayersBlipsCheckbox:SetChecked(not checked)
            return
        end

        if checked then
            if GetGameTimer() - toggledPlayersBlipsAt < 5000 then
                GAME.Notification(i18n("admin_wait_before_toggle"))
                seePlayersBlipsCheckbox:SetChecked(not checked)
                return
            end

            toggledPlayersBlipsAt = GetGameTimer()
        else
            m.RemovePlayersBlips()
        end

        m.seePlayersBlips = checked
        SetResourceKvpInt('admin:players_blips', checked and 1 or 0)
        m:EmitServer('togglePlayersBlips', checked)
    end)

    seePlayersBlipsCheckbox:SetChecked(m.seePlayersBlips)

    local crewTagsCheckbox = m.adminPreferencesMenu:AddCheckbox(i18n("admin_crew_tags"), m.crewTagsVisible):SetIcon('tag')
    crewTagsCheckbox:on('checkboxChange', function(checked)
        m.crewTagsVisible = checked
        SetResourceKvpInt('admin:crew_tags_visible', checked and 1 or 0)
    end)

    local staffHudCheckbox = m.adminPreferencesMenu:AddCheckbox(i18n("admin_staff_hud")):SetIcon('layout-dashboard')

    staffHudCheckbox:on('checkboxChange', function(checked)
        if not CPlayer.HasPermission('hide_staff_hud') then
            GAME.Notification(i18nU('no_access_functionality'))
            staffHudCheckbox:SetChecked(not checked)
            return
        end

        m.staffHudVisible = checked
        SetResourceKvpInt('admin:hide_staff_hud', checked and 0 or 1)
    end)

    staffHudCheckbox:SetChecked(m.staffHudVisible)

    local gamerTagsDistInput = m.adminPreferencesMenu:AddInput(i18n("admin_ids_distance"), tostring(m.GetGamerTagsDistance()), '10 - 424'):SetIcon('ruler')
    gamerTagsDistInput:SetDescription(i18n("admin_ids_distance_desc"))

    gamerTagsDistInput:on('inputChange', function(value)
        local distance = tonumber(value)
        distance = distance and math.tointeger(math.floor(distance)) or nil

        if not distance or distance < 10 or distance > 424 then
            GAME.Notification(i18n("admin_invalid_distance"), 6)
            gamerTagsDistInput:SetValue(tostring(m.GetGamerTagsDistance()))
            return
        end

        SetMpGamerTagsVisibleDistance(distance + 0.0)

        if distance ~= 424 then
            SetResourceKvpInt('admin:gamer_tags_distance', distance)
        else
            DeleteResourceKvp('admin:gamer_tags_distance')
        end
    end)

    m.adminMenu:AddButton(i18n("preferences")):SetRightText("➤"):SetIcon('settings'):on("buttonPress", function()
        m.adminMenu:SwitchTo(m.adminPreferencesMenu)
    end)
end

function m.RefreshPlayersMenu(fullPlayersList, pageIndex, filteredList, sortById, clientFilter, searchTerm, totalPages, onlineOnly)
    pageIndex = pageIndex or 1
    onlineOnly = onlineOnly == nil or onlineOnly

    local menu = m.adminPlayersMenu
    local playersList = filteredList and filteredList or fullPlayersList
    local nbPlayersPerPage = CFG.NbPlayersPerPage or 30
    local serverSearch = searchTerm ~= nil and not clientFilter
    local nbPageTotal = serverSearch and (totalPages or 1) or math.ceil(#playersList / nbPlayersPerPage)
    local sortKey = sortById and 'id' or 'nickname'

    menu:Reset()

    if filteredList then
        local searchButton = menu:AddButton(i18n("admin_cancel_search_term", searchTerm or '')):SetIcon('search-x')
        searchButton:on('buttonPress', function()
            m.RefreshPlayersMenu(fullPlayersList, nil, nil, nil, clientFilter, nil, nil, onlineOnly)
        end)
    else
        local searchInput = menu:AddInput(i18n("search"), nil, i18n("admin_search_players_placeholder")):SetIcon('search'):SetMaxLength(64):SetMinLength(1)
        searchInput:on('inputChange', function(value)
            sortById = not not tonumber(value)

            if clientFilter then
                local loweredValue = value:lower()
                filteredList = {}

                for i = 1, #fullPlayersList do
                    local player = fullPlayersList[i]
                    local playerId = player.id and tostring(player.id) or nil
                    local playerName = player.nickname and player.nickname:lower() or nil
                    local playerIdentifier = player.identifier

                    if playerId == value or (playerName and string.find(playerName, loweredValue, 1, true)) or playerIdentifier == value or player.discordId == value then
                        filteredList[#filteredList + 1] = player
                    end
                end

                m.RefreshPlayersMenu(fullPlayersList, 1, filteredList, sortById, clientFilter, value)
                return
            end

            m:TriggerServerCallback('searchPlayers', function(searchResult)
                filteredList = searchResult and searchResult.players or {}
                m.RefreshPlayersMenu(fullPlayersList, 1, filteredList, sortById, clientFilter, value, searchResult and searchResult.totalPages, onlineOnly)
            end, value, 1, onlineOnly)
        end)
    end

    if not clientFilter then
        menu:AddCheckbox(i18n("admin_offline_search"), not onlineOnly, i18n("admin_offline_search_desc")):SetIcon('wifi-off'):on('checkboxChange', function(checked)
            if searchTerm then
                m:TriggerServerCallback('searchPlayers', function(searchResult)
                    m.RefreshPlayersMenu(fullPlayersList, pageIndex, searchResult and searchResult.players or {}, sortById, clientFilter, searchTerm, searchResult and searchResult.totalPages, not checked)
                end, searchTerm, pageIndex, not checked)
                return
            end

            m.RefreshPlayersMenu(fullPlayersList, pageIndex, filteredList, sortById, clientFilter, searchTerm, totalPages, not checked)
        end)
    end

    if #playersList == 0 then
        menu:AddButton(i18n("admin_no_player")):SetIcon('user-x')
        m.adminPlayersMenu:Refresh()
        return
    end

    if pageIndex == 1 then
        local playerServerId <const> = CPlayer().ServerID

        table.sort(playersList, function(a, b)
            if a.id == playerServerId then
                return true
            end

            if b.id == playerServerId then
                return false
            end

            if a.id == nil and b.id ~= nil then
                return false
            end

            if a[sortKey] == b[sortKey] then
                return a.nickname < b.nickname
            end

            if a[sortKey] == nil then
                return false
            end

            if b[sortKey] == nil then
                return true
            end

            return a[sortKey] < b[sortKey]
        end)
    end

    local slidePagination = menu:AddNumeralList(i18nU("page"), 1, nbPageTotal, "", pageIndex):SetIcon('hash')
    slidePagination:on('listChange', function(newIndex)
        if serverSearch then
            m:TriggerServerCallback('searchPlayers', function(searchResult)
                m.RefreshPlayersMenu(fullPlayersList, newIndex, searchResult and searchResult.players or {}, sortById, clientFilter, searchTerm, searchResult and searchResult.totalPages, onlineOnly)
            end, searchTerm, newIndex, onlineOnly)
            return
        end

        m.RefreshPlayersMenu(fullPlayersList, newIndex, filteredList, sortById, clientFilter)

        menu:SetIndex(2)
    end)

    local firstPlayerIndex = serverSearch and 1 or ((pageIndex - 1) * nbPlayersPerPage + 1)
    local lastPlayerIndex = serverSearch and #playersList or pageIndex * nbPlayersPerPage

    for i = firstPlayerIndex, lastPlayerIndex do
        local player = playersList[i]
        if not player then
            break
        end

        local buttonText = player.id ~= nil and ('%s (ID: %d)'):format(player.nickname, player.id) or i18n("admin_offline_suffix", player.nickname)
        local button = m.adminPlayersMenu:AddButton(buttonText):SetIcon('user')

        button:on('buttonPress', function()
            currentPlayer = player

            m.CreatePlayerActionsMenu()
            m.adminPlayersMenu:SwitchTo(m.adminPlayerActionsMenu)
        end)
    end

    m.adminPlayersMenu:Refresh()
end

function m.OpenSocietyMembersMenu(societyData, societyMembers)
    local menu = m.adminSocietyMembersMenu
    menu:Reset()

    local membersList = societyMembers
    table.sort(membersList, function(a, b)
        if a.grade.position == b.grade.position then
            return a.name < b.name
        end

        if a.grade.position == nil then
            return false
        end

        if b.grade.position == nil then
            return true
        end

        return a.grade.position > b.grade.position
    end)

    for i = 1, #membersList do
        local member = membersList[i]
        local memberBtn = menu:AddList(
            ('%s %s'):format(member.name, member.isConnected and ('(ID: %d)'):format(member.serverId) or i18n("admin_offline_paren")),
            { i18n("teleport_to"), i18n("admin_open_player_menu"), i18n("remove"), i18n("admin_copy_account_id"), i18n("copy_character_id"), i18n("admin_copy_username") },
            i18n("admin_member_grade_desc", member.grade.label or 'N/A', member.grade.position or 'N/A', member.nickname or 'N/A')
        ):SetIcon('user')

        local actionListIndex = 1
        memberBtn:on('listChange', function(listIndex)
            actionListIndex = listIndex
        end)

        memberBtn:on('buttonPress', function()
            if actionListIndex == 1 then
                if not member.isConnected then
                    GAME.Notification(i18n("admin_member_offline"), 6)
                    return
                end

                m.TpToPlayer(member.serverId)
            elseif actionListIndex == 2 then
                if not member.isConnected then
                    GAME.Notification(i18n("admin_member_offline"), 6)
                    return
                end

                currentPlayer = { id = member.serverId, nickname = member.name, identifier = member.accountId }
                m.CreatePlayerActionsMenu()
                menu:SwitchTo(m.adminPlayerActionsMenu)
            elseif actionListIndex == 3 then
                m:EmitServer('removeCharacterFromSociety', member.characterId, societyData.id)
                menu:Show(false)
            elseif actionListIndex == 4 then
                if member.accountId then
                    SEED.CopyToClipboard(member.accountId)
                    GAME.Notification(i18n("admin_account_id_copied"))
                else
                    GAME.Notification(i18n("admin_no_account_id"))
                end
            elseif actionListIndex == 5 then
                SEED.CopyToClipboard(member.characterId)
                GAME.Notification(i18n("admin_character_id_copied"))
            else
                SEED.CopyToClipboard(member.nickname)
                GAME.Notification(i18n("admin_username_copied"))
            end
        end)
    end

    menu:Refresh()
end

function m.OpenSocietyGradesMenu(societyGrades)
    local menu = m.adminSocietyGradesMenu
    menu:Reset()

    local gradesList = societyGrades
    table.sort(gradesList, function(a, b)
        if a.position == b.position then
            return a.label < b.label
        end

        if a.position == nil then
            return false
        end

        if b.position == nil then
            return true
        end

        return a.position > b.position
    end)

    for i = 1, #gradesList do
        local grade = gradesList[i]
        menu:AddButton(('%s [%d]'):format(grade.label, grade.position)):SetIcon('list')
    end

    menu:Refresh()
end

local function askSubCrewDeletion(societyData, fromMenu)
    local confirmMenu = m.adminSocietyDeleteConfirmMenu
    confirmMenu.description = i18n("admin_delete_sub_crew_confirm", societyData.name)
    confirmMenu:Reset()

    confirmMenu:AddButton(i18nU('no')):SetIcon('x'):on('buttonPress', function()
        confirmMenu:Show(false)
    end)

    confirmMenu:AddButton(i18nU('yes')):SetIcon('check'):on('buttonPress', function()
        m:EmitServerCb('deleteSubCrew', function(errCode)
            if errCode then
                GAME.Notification(m.Errors[errCode])
                confirmMenu:Show(false)
                return
            end

            GAME.Notification(i18n("admin_sub_crew_deleted"))
            confirmMenu:Show(false)
            fromMenu:Show(false)
            fetchSocietiesList()
        end, societyData.id)
    end)

    fromMenu:SwitchTo(confirmMenu)
end

function m.OpenSocietyMenu(societyData, parentBtn)
    local menu = m.adminSocietyActionMenu
    menu:Reset()

    menu:AddButton('ID', i18n("admin_press_to_copy")):SetRightText(societyData.id):SetIcon('hash'):on('buttonPress', function()
        SEED.CopyToClipboard(societyData.id)
        GAME.Notification(i18n("admin_society_id_copied"))
    end)

    local nameBtn = menu:AddButton(i18n("layouts.words.name")):SetRightText(societyData.name):SetIcon('briefcase')
    nameBtn:on('buttonPress', function()
        if societyData.type == 'crew' and CPlayer.HasPermission('manage_jobs') and illegalCore then
            local isValideName, result = illegalCore.ShowCrewNameInput()
            if not isValideName then
                if result then
                    GAME.Notification(result)
                end
                return
            end

            m:EmitServerCb('updateCrewName', function(errCode)
                if errCode then
                    GAME.Notification(m.Errors[errCode])
                    return
                end

                societyData.name = result
                nameBtn:SetRightText(result)
                menu:Refresh()

                if parentBtn then
                    local newLabel = ("%s (%s%s)"):format(result, societyData.membersCount or 0, societyData.maxSlots ~= nil and '/' .. societyData.maxSlots or ' ' .. i18n("members"):lower())
                    parentBtn:SetText(newLabel)
                end

                GAME.Notification(i18n("admin_crew_name_updated"))
            end, societyData.id, result)
        end
    end)

    menu:AddButton(i18nU("type")):SetRightText(societyData.type == 'job' and i18n("job") or i18n("crew")):SetIcon('briefcase')
    menu:AddButton(i18n("members")):SetRightText(tostring(societyData.membersCount or 0)):SetIcon('users')
    menu:AddButton(i18n("admin_max_slots")):SetRightText(societyData.maxSlots or 'N/A'):SetIcon('armchair')

    if societyData.type == 'crew' and CPlayer.HasPermission('manage_jobs') and illegalCore then
        local tagInput = menu:AddInput(i18n("tag"), societyData.tag, i18n("admin_empty_to_remove")):SetIcon('tag'):SetMaxLength(4)
        tagInput:on('inputChange', function(value)
            local parsedTag = nil
            if value ~= '' and value:lower() ~= 'none' then
                parsedTag = value:upper()
            end

            m:EmitServerCb('updateCrewTag', function(errCode)
                if errCode then
                    GAME.Notification(m.Errors[errCode])
                    tagInput:SetValue(societyData.tag)
                    return
                end

                societyData.tag = parsedTag
                tagInput:SetValue(parsedTag)

                GAME.Notification(i18n("admin_crew_tag_updated"))
            end, societyData.id, parsedTag)
        end)
    end

    menu:AddButton(i18n("admin_see_members")):SetIcon('users'):SetRightText('➤'):on('buttonPress', function()
        m:EmitServerCb('getSocietyMembers', function(errCode, societyMembers)
            if errCode then
                GAME.Notification(m.Errors[errCode])
                return
            end

            m.OpenSocietyMembersMenu(societyData, societyMembers)
            menu:SwitchTo(m.adminSocietyMembersMenu)
        end, societyData.id)
    end)

    menu:AddButton(i18n("admin_see_grades")):SetIcon('list'):SetRightText('➤'):on('buttonPress', function()
        m:EmitServerCb('getSocietyGrades', function(errCode, societyGrades)
            if errCode then
                GAME.Notification(m.Errors[errCode])
                return
            end

            m.OpenSocietyGradesMenu(societyGrades)
            menu:SwitchTo(m.adminSocietyGradesMenu)
        end, societyData.id)
    end)

    menu:AddButton(i18n("admin_see_vehicles")):SetIcon('car'):SetRightText('➤'):on('buttonPress', function()
        if not CPlayer.HasPermission('consult_characters_vehicles') then
            GAME.Notification(i18nU('not_enough_perms'))
            return
        end

        m:EmitServerCb('getSocietyOwnedVehicles', function(societyVehicles)
            if not societyVehicles then
                GAME.Notification(m.Errors[0x9])
                return
            end

            m.OpenSocietyVehiclesMenu(societyData, societyVehicles)
            menu:SwitchTo(m.adminSocietyVehiclesMenu)
        end, societyData.id)
    end)

    menu:AddButton(i18n("give_a_vehicle")):SetIcon('car-front'):SetRightText('➤'):on('buttonPress', function()
        if not CPlayer.HasPermission('give_vehicle') then
            GAME.Notification(i18nU('not_enough_perms'))
            return
        end

        m.OpenSocietyGiveVehicleMenu(societyData)
        menu:SwitchTo(m.adminSocietyGiveVehicleMenu)
    end)

    if societyData.isSubCrew and CPlayer.HasPermission('manage_crews') then
        menu:AddButton(i18n("admin_delete_sub_crew")):SetIcon('trash-2'):on('buttonPress', function()
            askSubCrewDeletion(societyData, menu)
        end)
    end

    menu:Refresh()
end

function m.OpenSocietyGiveVehicleMenu(societyData)
    local menu = m.adminSocietyGiveVehicleMenu
    menu:Reset()

    local vehicleModel = nil
    local territoryIndex = 1
    local territoryLabels = govTerritories and govTerritories.GovTerritoryLabels or {}

    menu:AddInput(i18n("vehicle_model"), nil, 'adder'):SetIcon('car'):SetMaxLength(30):SetMinLength(1):on('inputChange', function(value)
        vehicleModel = value
    end)

    local amount = 1

    local amountInput = menu:AddInput(i18nU("amount"), tostring(amount), '1'):SetIcon('hash'):SetMaxLength(2)
    amountInput:on('inputChange', function(value)
        local newAmount = math.tointeger(tonumber(value))

        if not newAmount or newAmount < 1 or newAmount > m.MaxGivenSocietyVehicles then
            GAME.Notification(i18nU("invalid_amount"))
            amountInput:SetValue(tostring(amount))
            return
        end

        amount = newAmount
    end)

    if #territoryLabels > 1 then
        menu:AddList(i18n("territory"), territoryLabels, nil, territoryIndex):SetIcon('map'):on('listChange', function(listIndex)
            territoryIndex = listIndex
        end)
    end

    menu:AddButton(i18n("validate"), i18n("admin_give_vehicle_to_society")):SetIcon('check'):on('buttonPress', function()
        if not vehicleModel or not IsModelValid(vehicleModel) or not IsModelAVehicle(vehicleModel) then
            GAME.Notification(i18n("r_invalid_s_model"))
            return
        end

        local territory = govTerritories and govTerritories.GovTerritoryList[territoryIndex] or nil

        m:EmitServerCb('giveSocietyVehicle', function(errorCode, givenCount)
            if errorCode then
                GAME.Notification(m.Errors[errorCode])
                return
            end

            menu:Show(false)

            if givenCount < amount then
                GAME.Notification(i18n("admin_vehicles_partially_given_to", givenCount, amount, vehicleModel, societyData.name))
                return
            end

            GAME.Notification(i18n("admin_vehicle_given_to", amount > 1 and amount .. "x " .. vehicleModel or vehicleModel, societyData.name))
        end, societyData.id, vehicleModel, territory, amount)
    end)

    menu:Refresh()
end

function m.RefreshSocietiesMenu(fullSocietiesList, sortByMembersCount)
    local menu = m.adminSocietiesMenu
    menu:Reset(true)

    local societiesList = fullSocietiesList
    local sortKey = sortByMembersCount and 'membersCount' or 'name'

    menu:AddList(i18n("admin_filter_by_type"), { i18n("jobs"), i18n("crews") }, nil, m.filterSocietiesByTypeIndex or 1):SetIcon('funnel'):SetPinned(true):on('listChange', function(listIndex)
        m.filterSocietiesByTypeIndex = listIndex
        m.RefreshSocietiesMenu(fullSocietiesList, sortByMembersCount)
    end)

    menu:AddList(i18n("sort_by"), { i18n("layouts.words.name"), i18n("members_count") }, nil, not sortByMembersCount and 1 or 2):SetIcon('arrow-up-down'):SetPinned(true):on('listChange', function(listIndex)
        sortByMembersCount = listIndex == 2
        m.RefreshSocietiesMenu(fullSocietiesList, sortByMembersCount)
    end)

    local filterType = ((m.filterSocietiesByTypeIndex or 1) == 1 and 'job' or 'crew')
    societiesList = Utils.Table.Filter(societiesList, function(society)
        return society.type == filterType
    end)

    table.sort(societiesList, function(a, b)
        if a[sortKey] == b[sortKey] then
            return a.name < b.name
        end

        if a[sortKey] == nil then
            return false
        end

        if b[sortKey] == nil then
            return true
        end

        if sortByMembersCount then
            return a[sortKey] > b[sortKey]
        end

        return a[sortKey] < b[sortKey]
    end)

    for i = 1, #societiesList do
        local society = societiesList[i]
        local label = ("%s (%s%s)"):format(society.name, society.membersCount or 0, society.maxSlots ~= nil and '/' .. society.maxSlots or ' ' .. i18n("members"):lower())
        local societyBtn = menu:AddButton(label):SetIcon('briefcase')
        societyBtn:SetRightText('➤')
        societyBtn:on('buttonPress', function()
            m.OpenSocietyMenu(society, societyBtn)
            menu:SwitchTo(m.adminSocietyActionMenu)
        end)
    end

    menu:Refresh()
end

local function initLeaveInstanceThread()
    local leaveInstanceIB = rageMenu.InstructionalButton.New()

    leaveInstanceIB:Add(i18n("admin_leave_instance"), 73)

    leaveInstanceIB:Refresh()
    leaveInstanceIB:Visible(true)

    IO.Debug("Created leaveInstanceIB")

    m:Thread(function()
        while propertiesMod.currentProperty do
            leaveInstanceIB:Draw()

            if IsControlJustPressed(0, 73) then
                m:TriggerServerCallback('adminLeaveProperty', function(errCode, outCoords)
                    if errCode then
                        GAME.Notification(m.Errors[errCode])
                        return
                    end

                    propertiesMod.LeaveProperty(outCoords, nil, false, false)
                end)

                break
            end

            Wait(0)
        end

        IO.Debug("Destroyed leaveInstanceIB")
        leaveInstanceIB:Destroy()
    end)
end

function m.TpToPlayer(playerServerId)
    m:TriggerServerCallback('tpToPlayer', function(errCode, checkPropertyData)
        if errCode then
            if type(errCode) == 'number' then
                GAME.Notification(m.Errors[errCode])
            end

            return
        end

        if checkPropertyData.fromPlayerInAProperty then
            propertiesMod.LeaveProperty(nil, nil, false, true)
        end

        local enterPropertyData = checkPropertyData.targetPlayerPropertyData
        if enterPropertyData then
            propertiesMod.EnterProperty(enterPropertyData, checkPropertyData.permissionInTargetProperty, false, true)
            while not propertiesMod.currentProperty do
                Wait(0)
            end

            initLeaveInstanceThread()
        end
    end, playerServerId)
end

local function addBanList(menu, onConfirm, shouldCancel)
    local banMenu = SEED.Classes.xMenu(('%s_ban_menu'):format(menu.id), i18n("admin_ban"), i18n("admin_ban_duration_reason"))
    local hoursPerIndexes = { 24, 48, 72, 96, 0 }

    local banListIndex = 1
    local customHours = nil
    local reason = nil

    menu:AddButton(i18n("admin_ban")):SetIcon('ban'):SetRightText('➤'):on('buttonPress', function()
        if shouldCancel and shouldCancel() then
            return
        end

        menu:SwitchTo(banMenu)
    end)

    local durationList = banMenu:AddList(i18n("duration"), { '24h', '48h', '72h', '96h', i18n("admin_lifetime"), i18n("other") }, nil, banListIndex):SetIcon('clock')
    durationList:on('listChange', function(listIndex)
        banListIndex = listIndex
    end)

    local customHoursInput = banMenu:AddInput(i18n("admin_hours_count"), nil, i18n("admin_if_duration_other")):SetIcon('clock')
    customHoursInput:on('inputChange', function(value)
        local hourNb = tonumber(value)

        if not hourNb or hourNb < 1 then
            GAME.Notification(i18n("admin_invalid_hours_count"))
            customHoursInput:SetValue(customHours and tostring(customHours) or nil)
            return
        end

        customHours = hourNb
    end)

    local reasonInput = banMenu:AddInput(i18n("reason"), nil, i18n("admin_ban_reason")):SetIcon('message-square')
    reasonInput:on('inputChange', function(value)
        reason = value ~= '' and value or nil
    end)

    banMenu:on('beforeOpening', function()
        banListIndex = 1
        customHours = nil
        reason = nil

        durationList:SetListIndex(1)
        customHoursInput:SetValue(nil)
        reasonInput:SetValue(nil)
    end)

    banMenu:SetActionButton({ label = i18n("admin_ban"), icon = 'ban' }):on('buttonPress', function()
        local hour = hoursPerIndexes[banListIndex] or customHours

        if not hour then
            GAME.Notification(i18n("admin_invalid_hours_count"))
            return
        end

        if not reason then
            GAME.Notification(i18n("admin_reason_required"))
            return
        end

        banMenu:Show(false, true)
        onConfirm(hour, reason)
    end)
end

function m.CreatePlayerActionsMenu()
    local serverId = GetPlayerServerId(PlayerId())

    m.adminPlayerActionsMenu = SEED.Classes.xMenu('admin_player_actions_menu', i18n("player"), i18n("actions"))

    m.adminPlayerActionsMenu:AddButton(i18n("teleport_to")):SetIcon('locate'):on('buttonPress', function()
        if m.IsMe(serverId) then
            GAME.Notification(i18n("you_cannot_teleport_to_yourself"))
            return
        end

        m.TpToPlayer(currentPlayer.id)
    end)

    m.adminPlayerActionsMenu:AddButton(i18n("admin_bring")):SetIcon('magnet'):on('buttonPress', function()
        if m.IsMe(serverId) then
            GAME.Notification(i18n("admin_cant_bring_self"))
            return
        end

        m:EmitServer('bringPlayer', currentPlayer.id)
    end)

    local teleportLabelList = {}
    for i, teleportLocation in ipairs(CFG.TeleportLocations or {}) do
        teleportLabelList[i] = teleportLocation.label
    end

    local teleportList = m.adminPlayerActionsMenu:AddList(i18n("admin_teleport_location"), teleportLabelList):SetIcon('map-pinned')
    local teleportListIndex = 1

    teleportList:on('listChange', function(listIndex)
        teleportListIndex = listIndex
    end)

    teleportList:on('buttonPress', function()
        local teleportLocation = (CFG.TeleportLocations or {})[teleportListIndex]
        if not teleportLocation then
            return
        end

        m.adminPlayerActionsMenu:Show(false, true)

        m:EmitServer('bringPlayerCoords', currentPlayer.id, teleportListIndex)
    end)

    m.adminPlayerActionsMenu:AddButton(i18n("admin_return_position")):SetIcon('rewind'):on('buttonPress', function()
        m:EmitServer('returnPlayer', currentPlayer.id)
    end)

    m.adminPlayerActionsMenu:AddButton(i18n("heal")):SetIcon('bandage'):on('buttonPress', function()
        m:EmitServer('healPlayer', currentPlayer.id)
    end)

    m.adminPlayerActionsMenu:AddButton(i18n("revive")):SetIcon('briefcase-medical'):on('buttonPress', function()
        m:EmitServer('revivePlayer', currentPlayer.id)
    end)

    m.adminPlayerActionsMenu:AddButton(i18n("admin_spectate_mode")):SetIcon('binoculars'):on('buttonPress', function()
        if tonumber(currentPlayer.id) == serverId then
            GAME.Notification(i18n("admin_cant_spectate_self"))
            return
        end

        m:EmitServer('spectatePlayer', currentPlayer.id)
    end)

    m.adminPlayerActionsMenu:AddButton('KABOOM!'):SetIcon('bomb'):on('buttonPress', function()
        if not CPlayer.HasPermission('take_player_screenshot') then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        if m.IsMe(serverId) then
            GAME.Notification(i18n("admin_cant_screenshot_self"))
            return
        end

        m:EmitServer('takePlayerScreenshot', currentPlayer.id)
    end)

    local messageInput = m.adminPlayerActionsMenu:AddInput(i18n("send_a_message"), nil, i18nU("message")):SetIcon('messages-square'):SetMaxLength(100):SetMinLength(1)
    messageInput:on('inputChange', function(value)
        messageInput:SetValue(nil)

        if m.IsMe(serverId) then
            GAME.Notification(i18n("admin_cant_message_self"))
            return
        end

        m:EmitServer('sendMessageToPlayer', currentPlayer.id, value)
    end)

    m.adminPlayerActionsMenu:AddButton(i18n("sanction")):SetIcon('triangle-alert'):on('buttonPress', function()
        m.adminPlayerActionsMenu:Show(false, true)

        m:EmitServer('openWarnMenu', currentPlayer.id)
    end)

    m.adminPlayerActionsMenu:AddButton(i18n("admin_see_inventory")):SetIcon('luggage'):on('buttonPress', function()
        if m.IsMe(serverId) then
            GAME.Notification(i18n("admin_cant_see_own_inventory"))
            return
        end

        inventory.SearchCharacterInventory(currentPlayer.id, inventory.SEARCHING_PLAYER_AS.ADMIN)
    end)

    m.adminPlayerActionsMenu:AddButton(i18n("replays")):SetIcon('clapperboard'):SetRightText("➤"):on('buttonPress', function()
        if not currentPlayer.id then
            GAME.Notification(i18n("admin_player_must_be_online"))
            return
        end

        m.OpenPlayerReplaysMenu(m.adminPlayerActionsMenu, currentPlayer.id)
    end)

    m.adminPlayerActionsMenu:AddButton(i18n("admin_give_item")):SetIcon('plus'):SetRightText("➤"):on("buttonPress", function()
        craftingMod.PickItems(m.adminPlayerActionsMenu, function(item, amount)
            local neededPerm = item.staffGiveRequiredPerm
            if neededPerm and not CPlayer.HasPermission(neededPerm) then
                GAME.Notification(i18nU('no_access_functionality'))
                return
            end

            if item.preventStaffGive then
                GAME.Notification(i18n("admin_cant_give_item"))
                return
            end

            local normalizedAmount = item.isUnique and 1 or amount
            m:EmitServerCb('giveItemToPlayer', function(err)
                if err then
                    GAME.Notification(i18n("admin_give_item_failed"))
                    return
                end

                GAME.Notification(i18n("admin_item_given", normalizedAmount, item.label, currentPlayer.nickname))
            end, currentPlayer.id, item.name, normalizedAmount)
        end, { amountSelection = true })
    end)

    if petsShop then
        m.adminPlayerActionsMenu:AddButton(i18n("admin_give_pet")):SetIcon('paw-print'):SetRightText("➤"):on("buttonPress", function()
            petsShop.OpenAdminGivePetMenu(currentPlayer.id, m.adminPlayerActionsMenu)
        end)
    end

    m.adminPlayerActionsMenu:AddButton(i18n("finances")):SetIcon('arrow-left-right'):SetRightText("➤"):on("buttonPress", function()
        m.adminPlayerActionsMenu:SwitchTo(m.adminPlayerFinancesMenu)
    end)

    m.adminPlayerActionsMenu:AddButton(i18n("bills")):SetIcon('receipt-text'):SetRightText("➤"):on('buttonPress', function()
        m.adminPlayerActionsMenu:SwitchTo(m.adminPlayerBillsMenu)
    end)

    local warningInput = m.adminPlayerActionsMenu:AddInput(i18n("warning"), nil, i18n("content")):SetIcon('triangle-alert'):SetMaxLength(100):SetMinLength(1)
    warningInput:on('inputChange', function(value)
        warningInput:SetValue(nil)

        if m.IsMe(serverId) then
            GAME.Notification(i18n("admin_cant_message_self"))
            return
        end

        m:EmitServer('sendWarningToPlayer', currentPlayer.id, value)
    end)

    m.adminPlayerActionsMenu:AddButton(i18n("admin_freeze_unfreeze")):SetIcon('snowflake'):on('buttonPress', function()
        if m.IsMe(serverId) then
            GAME.Notification(i18n("admin_cant_freeze_self"))
            return
        end

        m:EmitServer('freezePlayer', currentPlayer.id)
    end)

    m.adminPlayerActionsMenu:AddButton(i18n("admin_open_skin_menu")):SetIcon('stethoscope'):on('buttonPress', function()
        m:EmitServer('openSurgeon', currentPlayer.id)
    end)

    if drugSelling then
        m.adminPlayerActionsMenu:AddButton(i18n("drug_network")):SetIcon('flask-conical'):on('buttonPress', function()
            drugSelling.OpenPlayerDrugNetworkMenu(currentPlayer.id, m.adminPlayerActionsMenu)
        end)
    end

    if illegalEvents and currentPlayer?.id then
        local eventsMenu = SEED.Classes.xMenu('admin_player_events_menu', i18n("events"), i18n("admin_events_checked_owned"))
        m.adminPlayerActionsMenu:AddSubmenu(eventsMenu):SetIcon('calendar')

        local eventCheckboxes = {}

        for _, eventCfg in ipairs(illegalEvents:CFG().Events) do
            local eventCheckbox = eventsMenu:AddCheckbox(eventCfg.label, false)
            eventCheckbox:on('checkboxChange', function(checked)
                ExecuteCommand(('%s %s %d'):format(checked and 'giveevent' or 'removeevent', currentPlayer.id, eventCfg.type))
            end)

            eventCheckboxes[eventCfg.type] = eventCheckbox
        end

        eventsMenu:on('open', function()
            illegalEvents:EmitServerCb('getOwnedEvents', function(ownedTypes)
                if not ownedTypes then
                    return
                end

                local owned = {}

                for _, eventType in ipairs(ownedTypes) do
                    owned[eventType] = true
                end

                for eventType, eventCheckbox in pairs(eventCheckboxes) do
                    eventCheckbox:SetChecked(owned[eventType] == true)
                end
            end, currentPlayer.id)
        end)
    end

    local characterIdLabel = currentPlayer and currentPlayer.id and i18n("admin_copy_current_character_id") or i18n("admin_copy_last_character_id")
    m.adminPlayerActionsMenu:AddButton(characterIdLabel):SetIcon('id-card'):on('buttonPress', function()
        if not CPlayer.HasPermission('see_character_ids') then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        if not currentPlayer.characterId then
            GAME.Notification(i18n("admin_character_id_not_found"))
            return
        end

        SEED.CopyToClipboard(currentPlayer.characterId)
        GAME.Notification(i18n("admin_character_id_copied_g"))
    end)

    m.adminPlayerActionsMenu:AddButton(i18n("admin_copy_player_discord_id")):SetIcon('message-circle'):on('buttonPress', function()
        if not CPlayer.HasPermission('see_character_ids') then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        if not currentPlayer.discordId then
            GAME.Notification(i18n("admin_discord_id_not_found"))
            return
        end

        SEED.CopyToClipboard(currentPlayer.discordId)
        GAME.Notification(i18n("admin_discord_id_copied"))
    end)

    m.adminPlayerActionsMenu:AddButton(i18n("admin_copy_license")):SetIcon('id-card'):on('buttonPress', function()
        if not currentPlayer.identifier or currentPlayer.identifier == '' then
            GAME.Notification(i18n("admin_license_not_found"))
            return
        end

        SEED.CopyToClipboard(currentPlayer.identifier)
        GAME.Notification(i18n("admin_license_copied"))
    end)

    m.adminPlayerActionsMenu:AddButton(i18n("kick")):SetIcon('shield-off'):on('buttonPress', function()
        if m.IsMe(serverId) then
            GAME.Notification(i18n("admin_cant_kick_self"))
            return
        end

        m.adminPlayerActionsMenu:Show(false, true)

        kickPlayer(currentPlayer.id, function()
            m.adminPlayerActionsMenu:Show(true)
        end, function()
            m.adminPlayerActionsMenu:Show(true)
        end)
    end)

    addBanList(m.adminPlayerActionsMenu, function(hour, reason)
        if currentPlayer.id then
            m:EmitServer('banPlayer', currentPlayer.id, hour, reason)
            return
        end

        m:EmitServerCb('banAccount', function(banId)
            if not banId then
                GAME.Notification(i18n("generic_error"))
                return
            end

            GAME.Notification(i18n("admin_player_banned", currentPlayer.nickname))
        end, currentPlayer.identifier, hour, reason)
    end, function()
        if currentPlayer.id and m.IsMe(serverId) then
            GAME.Notification(i18n("admin_cant_ban_self"))
            return true
        end

        return false
    end)

    if MATCH_PROJECT('rp:ninja') then
        local skillTreeCFG = Modules.Get('skill-tree'):CFG()

        local chooseNinjaRanks = {}
        for i = 1, #skillTreeCFG.NinjaRanks do
            local rank = skillTreeCFG.NinjaRanks[i].rank
            chooseNinjaRanks[i] = ("Rang %s"):format(rank)
        end

        local ninjaRankList = m.adminPlayerActionsMenu:AddList('Ninja rang', chooseNinjaRanks):SetIcon('venetian-mask')
        local ninjaRankListIndex = 1

        ninjaRankList:on('listChange', function(listIndex)
            ninjaRankListIndex = listIndex
        end)

        ninjaRankList:on('buttonPress', function()
            m:EmitServer('updateNinjaRank', currentPlayer.id, ninjaRankListIndex)
        end)

        local ninjaCoreCFG = Modules.Get('ninja-core'):CFG()

        local chooseCelestialGates = { 'Niveau 0' }
        for i = 1, #ninjaCoreCFG.CelestialGates do
            chooseCelestialGates[i + 1] = ("Niveau %s"):format(i)
        end

        local celestGatesLevelList = m.adminPlayerActionsMenu:AddList('Porte céleste', chooseCelestialGates):SetIcon('venetian-mask')
        local celestGatesLevel = 0

        celestGatesLevelList:on('listChange', function(listIndex)
            celestGatesLevel = listIndex - 1
        end)

        celestGatesLevelList:on('buttonPress', function()
            m:EmitServer('updateCelestialGate', currentPlayer.id, celestGatesLevel)
        end)

        local sharinganTypes = {
            { key = 'Sharingan',    label = 'Sharingan %d', type = 'sharingan' },
            { key = 'SharinganMS',  label = 'MS %d',        type = 'ms' },
            { key = 'SharinganEMS', label = 'EMS %d',       type = 'ems' },
        }

        local sharinganList  = { 'Sharingan 0' }
        local sharinganMap   = { [0] = { type = 'none', index = 0 } }

        for i = 1, #sharinganTypes do
            local t = sharinganTypes[i]
            for j = 1, #ninjaCoreCFG[t.key] do
                sharinganList[#sharinganList + 1] = t.label:format(j)
                sharinganMap[#sharinganMap + 1]   = { type = t.type, index = j }
            end
        end

        local sharinganLevel = 0
        local sharinganLevelList = m.adminPlayerActionsMenu:AddList('Sharingan', sharinganList):SetIcon('venetian-mask')

        sharinganLevelList:on('listChange', function(listIndex)
            sharinganLevel = listIndex - 1
        end)

        sharinganLevelList:on('buttonPress', function()
            local selected = sharinganMap[sharinganLevel]
            m:EmitServer('updateSharingan', currentPlayer.id, selected.type, selected.index)
        end)
    end

    local renameMenu = SEED.Classes.xMenu('admin_player_rename_menu', i18n("admin_rename_character"), i18n("admin_new_character_name"))
    local renameIdentity = nil
    local renameFirstname, renameLastname, renameDob = nil, nil, nil
    local renameUpdateDocuments = true

    local firstnameInput = renameMenu:AddInput(i18nU("firstname"), nil, i18n("admin_character_firstname")):SetMaxLength(20):SetMinLength(1):SetIcon('user')
    firstnameInput:on('inputChange', function(value)
        renameFirstname = value ~= "" and value or nil
    end)

    local lastnameInput = renameMenu:AddInput(i18nU("lastname"), nil, i18n("admin_character_lastname")):SetMaxLength(20):SetMinLength(1):SetIcon('user')
    lastnameInput:on('inputChange', function(value)
        renameLastname = value ~= "" and value or nil
    end)

    local dobInput = renameMenu:AddInput(i18nU("dob"), nil, i18n("admin_character_dob")):SetIcon('calendar')
    dobInput:on('inputChange', function(value)
        if value == "" then
            renameDob = nil
            return
        end

        if not value:match('^%d+/%d+/%d+$') then
            GAME.Notification(i18n('character_invalid_dob'))
            dobInput:SetValue(renameDob)
            return
        end

        renameDob = value
    end)

    local updateDocumentsCheckbox = renameMenu:AddCheckbox(i18n("admin_update_documents"), true, i18n("admin_update_documents_desc")):SetIcon('id-card')
    updateDocumentsCheckbox:on('checkboxChange', function(checked)
        renameUpdateDocuments = checked
    end)

    m.adminPlayerActionsMenu:AddButton(i18n("admin_rename_character")):SetIcon('pencil'):SetRightText('➤'):on('buttonPress', function()
        if not CPlayer.HasPermission('rename_characters') then
            GAME.Notification(i18n('not_enough_perms'))
            return
        end

        m:TriggerServerCallback('getCharacterIdentity', function(identity)
            if not identity then
                GAME.Notification(m.Errors[0x1])
                return
            end

            renameIdentity = identity
            renameFirstname, renameLastname, renameDob = identity.firstname, identity.lastname, identity.dob
            renameUpdateDocuments = true

            firstnameInput:SetValue(identity.firstname)
            lastnameInput:SetValue(identity.lastname)
            dobInput:SetValue(identity.dob)
            updateDocumentsCheckbox:SetChecked(true)

            m.adminPlayerActionsMenu:SwitchTo(renameMenu)
        end, currentPlayer.id)
    end)

    renameMenu:SetActionButton({ label = i18n("rename"), icon = 'pencil' }):on('buttonPress', function()
        if not renameFirstname then
            GAME.Notification(i18n("admin_firstname_required"))
            return
        end

        if not renameLastname then
            GAME.Notification(i18n("admin_lastname_required"))
            return
        end

        local nameChanged <const> = renameFirstname ~= renameIdentity.firstname or renameLastname ~= renameIdentity.lastname
        local dobChanged <const> = renameDob ~= nil and renameDob ~= renameIdentity.dob

        if not nameChanged and not dobChanged then
            GAME.Notification(i18n("admin_identity_unchanged"))
            return
        end

        local firstname <const> = nameChanged and renameFirstname or nil
        local lastname <const> = nameChanged and renameLastname or nil
        local dob <const> = dobChanged and renameDob or nil

        renameMenu:Show(false, true)

        m:EmitServerCb('renameCharacter', function(errCode)
            if errCode then
                GAME.Notification(m.Errors[errCode])
                return
            end

            if firstname then
                GAME.Notification(i18n("admin_character_renamed", firstname, lastname))
            end

            if dob then
                GAME.Notification(i18n("admin_character_dob_updated", dob))
            end
        end, currentPlayer.id, firstname, lastname, renameUpdateDocuments, dob)
    end)

    m.adminPlayerActionsMenu:AddButton(i18n("characters")):SetRightText("➤"):SetIcon('id-card'):on('buttonPress', function()
        if not CPlayer.HasPermission('see_character_ids') then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        m:TriggerServerCallback('getPlayerCharacters', function(characters)
            m.RefreshPlayerCharactersMenu(characters or {})
            m.adminPlayerActionsMenu:SwitchTo(m.adminPlayerCharactersMenu)
        end, currentPlayer.identifier)
    end)

    m.CreatePlayerSocietiesMenu()
    m.CreatePlayerRolesMenu()
    m.CreatePlayerRanksMenu()
    m.CreatePlayerOwnedVehiclesMenu()
    m.CreatePlayerPropertiesMenu()
    m.CreatePlayerCooldownsMenu()

    m.adminPlayerActionsMenu:on('close', function(triggeredByPlayer, goingToMenu)
        if not triggeredByPlayer or goingToMenu then
            return
        end

        m.adminPlayerActionsMenu:Show(false, true)
        m.OpenPlayersMenu()
    end)
end

function m.RefreshPlayerCharactersMenu(characters)
    local menu = m.adminPlayerCharactersMenu
    menu:Reset()

    if #characters == 0 then
        menu:AddButton(i18n("admin_no_character")):SetIcon('user-x')
        menu:Refresh()
        return
    end

    for i = 1, #characters do
        local character = characters[i]
        menu:AddButton(character.name, i18n("admin_press_enter_copy_character_id")):SetIcon('id-card'):on('buttonPress', function()
            SEED.CopyToClipboard(character.id)
            GAME.Notification(i18n("admin_character_id_copied_g"))
        end)
    end

    menu:Refresh()
end

function m.CreatePlayerCharactersMenu()
    m.adminPlayerCharactersMenu = SEED.Classes.xMenu('admin_player_characters_menu', i18n("characters"), i18n("admin_characters_list"))
end

local wipeItemsSelection = {}

local function setWipeItemsSelection(wipeItems)
    table.wipe(wipeItemsSelection)

    for i = 1, #(wipeItems or {}) do
        local item = wipeItems[i]
        wipeItemsSelection[item.name] = item
    end
end

local function openWipeItemsMenu()
    m:EmitServerCb('getPendingWipeItems', function(err, wipeItems)
        if err then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        setWipeItemsSelection(wipeItems or {})
        m.RefreshWipeItemsMenu()

        m.adminMenu:SwitchTo(m.adminWipeItemsMenu)
    end)
end

function m.RefreshWipeItemsMenu()
    local menu = m.adminWipeItemsMenu
    menu:Reset()

    menu:AddButton(i18n("admin_search_item")):SetIcon('search'):on('buttonPress', function()
        craftingMod.PickItems(menu, function(item)
            if wipeItemsSelection[item.name] then
                GAME.Notification(i18n("admin_item_already_in_list"))
                return
            end

            m:EmitServerCb('addWipeItem', function(err)
                if err then
                    GAME.Notification(i18nU('no_access_functionality'))
                    return
                end

                openWipeItemsMenu()
            end, item.name)
        end, { amountSelection = false, returnMenu = m.adminWipeItemsMenu })
    end)

    for itemName, item in pairs(wipeItemsSelection) do
        menu:AddButton(item.label or itemName, i18n("admin_cancel_wipe")):SetIcon('trash'):on('buttonPress', function()
            m:EmitServerCb('removeWipeItem', function(err)
                if err then
                    GAME.Notification(i18nU('no_access_functionality'))
                    return
                end

                openWipeItemsMenu()
            end, itemName)
        end)
    end

    menu:Refresh()
end

m:OnNet('wipeItemsUpdated', function(wipeItems)
    setWipeItemsSelection(wipeItems)

    if m.adminWipeItemsMenu and m.adminWipeItemsMenu:IsVisible(true) then
        m.RefreshWipeItemsMenu()
    end
end)

function m.CreateServerManagementMenu()
    m.adminServerManagementMenu = SEED.Classes.xMenu('admin_servermanagement_menu', i18n("admin_server_management"), i18n("actions"))
    m.adminWipeItemsMenu = SEED.Classes.xMenu('admin_wipe_items_menu', i18n("admin_wipe_items"), i18n("admin_items_list"))
    m.adminWipeItemsMenu:SetInfoPanel({
        title = i18n("explanations"),
        description = i18n("admin_wipe_items_desc")
    })

    m.adminMenu:AddButton(i18n("admin_server_management")):SetRightText("➤"):on('buttonPress', function()
        if not CPlayer.HasPermission('access_server_management_menu') then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        m.OpenToNextMenu(m.adminServerManagementMenu, true)
    end):SetIcon('server')

    m.adminMenu:AddButton(i18n("admin_wipe_items")):SetRightText("➤"):SetIcon('trash'):on('buttonPress', function()
        if not CPlayer.HasPermission('wipe_items') then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        openWipeItemsMenu()
    end)
end

local function getInputBoxAmount()
    local p = promise.new()
    local inputBox = SEED.Classes.InputBox(i18n("admin_enter_amount"), { type = 'number' })
    inputBox:on('confirmed', function(res)
        inputBox:Close()
        p:resolve(res)
    end)

    inputBox:on('cancelled', function()
        p:resolve(nil)
    end)

    return Citizen.Await(p)
end

local function refreshFinanceMenu(financesList, index)
    index = index or 1
    m.adminPlayerFinancesMenu:Reset()
    m.adminPlayerFinancesMenu:AddList('', { i18n("liquidities"), i18n("admin_bank_account") }, '', index):SetIcon('wallet'):on('listChange', function(listIndex)
        refreshFinanceMenu(financesList, listIndex)
    end)

    local currentFinanceList = financesList[index]
    local function createFinanceOperationList(label, currencyType, targetId, balance, haveSymbol, isAPlayer)
        local isBank = currencyType == 'bank'
        local function getDescription(descBalance)
            local description = isBank and "admin_balance_with_type" or "admin_balance"
            local targetString = isAPlayer and i18n("player") or i18n("society")
            local formattedBalance = not haveSymbol and descBalance or SEED.LocalizeCurrency(descBalance, 'cash', true)
            return i18n(description, isBank and targetString or '', formattedBalance)
        end

        local currencyItemList = m.adminPlayerFinancesMenu:AddList(label, { i18n("give"), i18n("remove") }, getDescription(balance), 1):SetIcon('coins')
        currencyItemList:on('buttonPress', function()
            local operationAmount = getInputBoxAmount()
            if not operationAmount then
                GAME.Notification(i18n("layouts.words.invalid_amount"))
                return
            end

            local operationType = currencyItemList:GetListIndex()
            m:TriggerServerCallback('proceedCharacterCurrencyAdminOperation', function(errCode, newBalance)
                if errCode then
                    GAME.Notification(m.Errors[errCode])
                    return
                end

                currencyItemList:SetDescription(getDescription(newBalance))
                m.adminPlayerFinancesMenu:Refresh()
            end, targetId, currencyType, operationType, operationAmount, isAPlayer)
        end)
    end

    if index == 1 then
        for currencyName, amount in pairs(currentFinanceList) do
            local currencyCfg = GlobalCFG.Currencies[currencyName]
            createFinanceOperationList(currencyCfg.label, currencyName, currentPlayer.id, tostring(amount), currencyCfg.symbol ~= '', true)
        end
    else
        for bankAccountHolder, bankAccountData in pairs(currentFinanceList) do
            createFinanceOperationList(bankAccountHolder, 'bank', bankAccountData.societyId or currentPlayer.id, bankAccountData.balance, true, bankAccountData.societyId == nil)
        end
    end

    m.adminPlayerFinancesMenu:Refresh()
end

function m.CreatePlayerFinancesMenu()
    m.adminPlayerFinancesMenu = SEED.Classes.xMenu('admin_player_finances_menu', i18n("admin_player_finances"), '')
    m.adminPlayerFinancesMenu:on('beforeOpening', function()
        m:TriggerServerCallback('getCharacterFinances', function(financesList)
            refreshFinanceMenu(financesList)
        end, currentPlayer.id)
    end)
end

local function renderPlayerBillsMenu(bills, keepIndex)
    m.adminPlayerBillsMenu:Reset(keepIndex)

    if #bills == 0 then
        m.adminPlayerBillsMenu:AddButton(i18n("admin_no_bill")):SetIcon('inbox')
        m.adminPlayerBillsMenu:Refresh()
        return
    else
        m.adminPlayerBillsMenu:AddButton(i18n("admin_delete_player_bills")):SetIcon('trash'):on('buttonPress', function()
            m:EmitServer('removePermanentBillings', currentPlayer.id)
            renderPlayerBillsMenu({})
        end)
    end

    for i = 1, #bills do
        local bill = bills[i]
        local societyName = bill.societyName ~= '' and bill.societyName or i18nU("unknown")
        local description = i18n("admin_bill_status_desc", bill.reason ~= '' and bill.reason or i18nU("unknown"), bill.isPaid and i18n("paid") or i18n("unpaid"))

        local billButton = m.adminPlayerBillsMenu:AddButton(('%s : %s'):format(societyName, bill.invoiceNumber or i18nU("unknown")), description):SetIcon('receipt-text')
        billButton:SetRightText(SEED.LocalizeCurrency(bill.amount or 0, 'cash', true))

        billButton:on('buttonPress', function()
            m:EmitServerCb('removePermanentBilling', function(removed)
                if not removed then
                    GAME.Notification(i18n("admin_bill_delete_failed"))
                    return
                end

                table.remove(bills, i)
                GAME.Notification(i18n("admin_bill_deleted"))
                renderPlayerBillsMenu(bills, true)
            end, currentPlayer.id, i, bill.id)
        end)
    end

    m.adminPlayerBillsMenu:Refresh()
end

function m.CreatePlayerBillsMenu()
    m.adminPlayerBillsMenu = SEED.Classes.xMenu('admin_player_bills_menu', i18n("admin_player_bills"), i18n("admin_bills_list"))

    m.adminPlayerBillsMenu:on('beforeOpening', function()
        m:EmitServerCb('getTargetPermanentBills', function(bills)
            renderPlayerBillsMenu(bills or {})
        end, currentPlayer.id)
    end)
end

local btnAdminReport = nil
function m.CreateReportsMenu()
    m.adminReportsMenu = SEED.Classes.xMenu('admin_reports_menu', i18n("reports"), i18n("admin_reports_list"))

    btnAdminReport = m.adminMenu:AddButton(i18n("reports"), "")
    btnAdminReport:SetRightText(tostring(#reports))
    btnAdminReport:SetIcon('mail')
    btnAdminReport:on("buttonPress", function()
        if not CPlayer.HasPermission('take_reports') then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        m.RefreshReportsMenu()
        m.OpenToNextMenu(m.adminReportsMenu, true)
    end)
end

local function displayBanInformations(bansSearchMenu, banInfos)
    bansSearchMenu:Reset()

    bansSearchMenu:AddButton(i18n("admin_ban_id")):SetIcon('hash'):SetRightText(banInfos.id)
    bansSearchMenu:AddButton(i18n("admin_account_id")):SetIcon('hash'):SetRightText(banInfos.accountId)

    if banInfos.discordId then
        bansSearchMenu:AddButton(i18n("admin_discord_id")):SetIcon('message-circle'):SetRightText(banInfos.discordId)
    end

    local durationButton = bansSearchMenu:AddButton(i18n("duration")):SetIcon('clock'):SetRightText(SEED.SecondsToLocalizedString(banInfos.duration))
    local timeLeftButton = bansSearchMenu:AddButton(i18n("timeleft")):SetIcon('clock'):SetRightText(SEED.SecondsToLocalizedString(banInfos.timeLeft))

    bansSearchMenu:AddButton(i18n("admin_banned_at")):SetIcon('calendar'):SetRightText(banInfos.bannedAt)
    local expireAtButton = bansSearchMenu:AddButton(i18n("admin_expires_at")):SetIcon('calendar'):SetRightText(banInfos.expirationAt)

    bansSearchMenu:AddButton(i18n("reason")):SetIcon('message-square'):SetRightText(banInfos.reason)
    bansSearchMenu:AddButton(i18n("author")):SetIcon('user'):SetRightText(banInfos.authorUsername)

    local newDurationInput = bansSearchMenu:AddInput(i18n("admin_change_duration"), nil, i18n("in_hours")):SetIcon('pen')
    newDurationInput:on('inputChange', function(value)
        local hours = tonumber(value)

        if not hours or hours < 1 then
            GAME.Notification(i18n("invalid_duration"))
            newDurationInput:SetValue(nil)
            return
        end

        local durationInSeconds = hours * 3600

        m:TriggerServerCallback('tryChangeBanDuration', function(data)
            if data.err then
                local errLabel = m.Errors[data.err]
                if errLabel then
                    GAME.Notification(errLabel)
                end

                return
            end

            durationButton:SetRightText(SEED.SecondsToLocalizedString(durationInSeconds))
            timeLeftButton:SetRightText(SEED.SecondsToLocalizedString(data.timeLeft))
            expireAtButton:SetRightText(data.expirationAt)
            newDurationInput:SetValue(nil)
        end, banInfos.id, durationInSeconds, banInfos.timeAt)
    end)

    bansSearchMenu:AddButton(i18n("unban")):SetIcon('trash-2'):on('buttonPress', function()
        m:TriggerServerCallback('tryUnban', function(err)
            if err then
                local errLabel = m.Errors[err]
                if errLabel then
                    GAME.Notification(errLabel)
                end

                return
            end

            GAME.Notification(i18n("admin_player_unbanned"))
            bansSearchMenu:Show(false)
        end, banInfos.id)
    end)

    bansSearchMenu:Refresh()
end

function m.CreateBansSearchMenu()
    local bansSearchMenu = SEED.Classes.xMenu('admin_bans_search_menu', i18n("layouts.words.ban"), i18n("admin_ban_infos"))

    local bansSearchInput = m.adminMenu:AddInput(i18n("admin_search_ban"), nil, i18n("admin_ban_search_placeholder")):SetMinLength(1)
    bansSearchInput:SetIcon('files')
    bansSearchInput:on('inputChange', function(value)
        bansSearchInput:SetValue(nil)

        if not CPlayer.HasPermission('manage_bans') then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        m:TriggerServerCallback('tryGetBanInfos', function(data)
            if data.err then
                local errLabel = m.Errors[data.err]
                if errLabel then
                    GAME.Notification(errLabel)
                end

                return
            end

            displayBanInformations(bansSearchMenu, data.ban)
            m.OpenToNextMenu(bansSearchMenu, true)
        end, value)
    end)
end

local function getReportWaitingEmoji(createdAt, currentTime)
    local elapsedTime = currentTime - createdAt
    if elapsedTime < 60 then
        return '🟢'
    end

    if elapsedTime < 180 then
        return '🟠'
    end

    return '🔴'
end

function m.RefreshReportsMenu()
    btnAdminReport:SetRightText(tostring(#reports))

    m.adminReportsMenu:Reset(true)

    local currentTime = SEED.GetSvTime()

    for i = 1, #reports do
        local report = reports[i]
        local reported = report.reported
        local listLabel = string.format('%s (ID: %s) %s', tostring(report.playerName), tostring(report.id), getReportWaitingEmoji(tonumber(report.createdAt) or currentTime, currentTime))
        local description = i18n("admin_reason_desc", report.message)
        local options = { i18n("take"), i18n("reject"), i18n("admin_player_menu") }

        if reported then
            local name = reported.characterName and ('%s (%s)'):format(reported.name, reported.characterName) or reported.name
            local where = reported.serverId and ('ID: %d'):format(reported.serverId) or i18n("admin_report_reported_offline")
            description = ('%s\n%s'):format(description, i18n("admin_report_reported_player", name, where))

            if reported.serverId then
                options[#options + 1] = i18n("admin_report_reported_player_menu")
            end
        end

        local list = m.adminReportsMenu:AddList(listLabel, options, description, 1)
        list:SetIcon('flag')

        list:on('buttonPress', function()
            local listIndex = list:GetListIndex()

            if listIndex >= 3 then
                local onReported = listIndex == 4
                currentPlayer = onReported and { id = reported.serverId, name = reported.name } or { id = report.id, name = report.playerName }
                m.CreatePlayerActionsMenu()
                m.adminReportsMenu:SwitchTo(m.adminPlayerActionsMenu)
                return
            end

            m:EmitServer(list:GetListIndex() == 1 and 'takeReport' or 'rejectReport', report.id)
        end)
    end

    m.adminReportsMenu:Refresh()
end

local societiesItems = {}
local societyTypeFilter = nil

local function onPlayerSocietiesMenuClose()
    societyTypeFilter = nil
end

local function populateSocietiesListByType(menu, societiesList, remove)
    for i = 1, #societiesList do
        local society = societiesList[i]
        if society.type == societyTypeFilter then
            local item = nil

            if not remove then
                local gradesLabels = {}

                for j = 1, #society.grades do
                    gradesLabels[#gradesLabels + 1] = society.grades[j].label
                end

                item = menu:AddList(society.name, gradesLabels, i18n("admin_press_add_player_society")):SetIcon('briefcase')

                item:on('buttonPress', function()
                    local grade = society.grades[item:GetListIndex()]
                    m:EmitServer('addPlayerToSociety', currentPlayer.id, society.id, grade.id)
                end)
            else
                item = menu:AddButton(society.name, i18n("admin_press_remove_player_society")):SetIcon('briefcase')

                item:SetRightText(society.gradeLabel)
                item:on('buttonPress', function()
                    m:EmitServer('removePlayerFromSociety', currentPlayer.id, society.id)
                    m.playerRemoveSocietiesMenu:Show(false)
                end)
            end

            societiesItems[#societiesItems + 1] = item
        end
    end

    menu:Refresh()
end

local function refreshAddPlayerSocietiesMenu(societiesList, societiesTypes, societyTypeListIndex)
    m.playerAddSocietiesMenu:Reset()

    local currentSocietiesTypeListIndex = societyTypeListIndex or 1
    local societiesTypesList = societiesTypes and #societiesTypes > 0 and societiesTypes or { i18n("admin_no_society") }
    societyTypeFilter = societiesTypesList[currentSocietiesTypeListIndex]

    m.playerAddSocietiesMenu:AddList("", societiesTypesList, nil, currentSocietiesTypeListIndex):SetIcon('funnel'):SetPinned(true):on('listChange', function(listIndex)
        currentSocietiesTypeListIndex = listIndex
        societyTypeFilter = societiesTypesList[currentSocietiesTypeListIndex]
        refreshAddPlayerSocietiesMenu(societiesList, societiesTypes, currentSocietiesTypeListIndex)
    end)

    populateSocietiesListByType(m.playerAddSocietiesMenu, societiesList, false)

    m.playerAddSocietiesMenu:Refresh()
    m.playerAddSocietiesMenu:once('close', onPlayerSocietiesMenuClose)
end

local function refreshRemovePlayerSocietiesMenu(societiesList, societiesTypes, societyTypeListIndex)
    m.playerRemoveSocietiesMenu:Reset()

    local currentSocietiesTypeListIndex = societyTypeListIndex or 1
    local societiesTypesList = societiesTypes and #societiesTypes > 0 and societiesTypes or { i18n("admin_no_society") }
    societyTypeFilter = societiesTypesList[currentSocietiesTypeListIndex]

    m.playerRemoveSocietiesMenu:AddList("", societiesTypesList, nil, currentSocietiesTypeListIndex):SetIcon('funnel'):SetPinned(true):on('listChange', function(listIndex)
        currentSocietiesTypeListIndex = listIndex
        societyTypeFilter = societiesTypesList[currentSocietiesTypeListIndex]
        refreshRemovePlayerSocietiesMenu(societiesList, societiesTypes, currentSocietiesTypeListIndex)
    end)


    populateSocietiesListByType(m.playerRemoveSocietiesMenu, societiesList, true)

    m.playerRemoveSocietiesMenu:Refresh()
    m.playerRemoveSocietiesMenu:once('close', onPlayerSocietiesMenuClose)
end

local function fetchSocietiesTypes(societies)
    local societiesTypesList = {}
    local societiesTypes = {}

    for i = 1, #societies do
        local society = societies[i]
        if not societiesTypes[society.type] then
            societiesTypesList[#societiesTypesList + 1] = society.type
            societiesTypes[society.type] = true
        end
    end

    table.sort(societiesTypesList)

    return societiesTypesList
end

function m.CreatePlayerSocietiesMenu()
    local societiesMenu = SEED.Classes.xMenu('admin_player_societies_menu', i18nU("societies"), i18n("available_actions"))
    m.adminPlayerActionsMenu:AddSubmenu(societiesMenu):SetIcon('landmark'):SetLocked(not CPlayer.HasPermission('manage_players_societies'))

    local addMenu = SEED.Classes.xMenu('admin_player_societies_add_menu', i18n("admin_add_society"), i18n("admin_societies_list"))
    addMenu:SetSearchable(true, i18n("search_a_society"))
    societiesMenu:AddSubmenu(addMenu):SetIcon('plus')

    addMenu:on('open', function()
        local timeNow = GetGameTimer()
        if addMenu.items[1] and (timeNow - lastSocietiesRequest) < SOCIETIES_REQUEST_COOLDOWN then
            return
        end

        lastSocietiesRequest = timeNow
        m:TriggerServerCallback('getSocietiesWithGrades', function(societies)
            table.sort(societies, function(a, b)
                return a.type == b.type and a.name < b.name or a.type < b.type
            end)

            refreshAddPlayerSocietiesMenu(societies, fetchSocietiesTypes(societies))
        end)
    end)

    local removeMenu = SEED.Classes.xMenu('admin_player_societies_remove_menu', i18n("admin_remove_society"), i18n("admin_player_societies_list"))
    removeMenu:SetSearchable(true, i18n("search_a_society"))
    societiesMenu:AddSubmenu(removeMenu):SetIcon('minus')

    removeMenu:on('open', function()
        m:TriggerServerCallback('getPlayerSocieties', function(societies)
            table.sort(societies, function(a, b)
                return a.type == b.type and a.name < b.name or a.type < b.type
            end)

            refreshRemovePlayerSocietiesMenu(societies, fetchSocietiesTypes(societies))
        end, currentPlayer.id)
    end)

    m.playerAddSocietiesMenu = addMenu
    m.playerRemoveSocietiesMenu = removeMenu
end

function m.CreatePlayerRolesMenu()
    local rolesMenu = SEED.Classes.xMenu('admin_player_roles_menu', i18n("roles"), i18n("available_actions"))
    m.adminPlayerActionsMenu:AddSubmenu(rolesMenu):SetIcon('badge')

    rolesMenu:on('open', function()
        rolesMenu:Reset()

        local addMenu = SEED.Classes.xMenu('admin_player_roles_add_menu', i18n("admin_add_role"), i18n("admin_roles_list"))
        rolesMenu:AddSubmenu(addMenu):SetIcon('plus')

        addMenu:on('open', function()
            local timeNow = GetGameTimer()

            if (timeNow - lastRolesRequest) >= ROLES_REQUEST_COOLDOWN then
                lastRolesRequest = timeNow

                local p = promise.new()

                m:TriggerServerCallback('getAllRoles', function(errorCode, roles)
                    if errorCode then
                        GAME.Notification(i18n("admin_roles_fetch_failed"))
                        p:resolve()
                        return
                    end

                    table.sort(roles, function(a, b)
                        return a.name < b.name
                    end)

                    cachedRoles = roles
                    p:resolve()
                end)

                Citizen.Await(p)
            end

            addMenu:Reset()

            for i = 1, #cachedRoles do
                local role = cachedRoles[i]

                addMenu:AddButton(role.name, i18n("admin_press_add_role")):SetIcon('badge'):on('buttonPress', function()
                    m:TriggerServerCallback('addPlayerRole', function(addRoleErrorCode)
                        if addRoleErrorCode then
                            GAME.Notification(m.Errors[addRoleErrorCode])
                            return
                        end

                        GAME.Notification(i18n("admin_role_added"))
                    end, currentPlayer.identifier, role.id)
                end)
            end

            addMenu:Refresh()
        end)

        m:TriggerServerCallback('getPlayerRoles', function(errorCode, roles)
            if errorCode then
                GAME.Notification(m.Errors[errorCode])
                return
            end

            table.sort(roles, function(a, b)
                return a.name < b.name
            end)

            for i = 1, #roles do
                local role = roles[i]
                local btn = nil

                btn = rolesMenu:AddButton(role.name, i18n("admin_press_remove_role")):SetIcon('badge'):on('buttonPress', function()
                    m:TriggerServerCallback('removePlayerRole', function(removeRoleErrorCode)
                        if removeRoleErrorCode then
                            GAME.Notification(m.Errors[removeRoleErrorCode])
                            return
                        end

                        btn:Remove()
                        rolesMenu:SetIndex(1)
                        GAME.Notification(i18n("admin_role_removed"))
                    end, currentPlayer.identifier, role.id)
                end)
            end

            rolesMenu:Refresh()
        end, currentPlayer.identifier)
    end)
end

function m.CreatePlayerRanksMenu()
    local ranksMenu = SEED.Classes.xMenu('admin_player_roles_menu', i18n("rank"), i18n("available_actions"))
    local addRankButton = m.adminPlayerActionsMenu:AddButton(i18n("rank"))
    addRankButton:SetRightText('➤')
    addRankButton:SetIcon('star')
    addRankButton:on('buttonPress', function()
        if not CPlayer.HasPermission('manage_players_ranks') then
            GAME.Notification(i18nU('not_enough_perms'))
            return
        end

        m.adminPlayerActionsMenu:SwitchTo(ranksMenu)
    end)

    local addMenu = SEED.Classes.xMenu('admin_player_roles_add_menu', i18n("admin_add_rank"), i18n("ranks_list"))
    ranksMenu:AddSubmenu(addMenu):SetIcon('plus')

    local removeMenu = SEED.Classes.xMenu('admin_player_roles_remove_menu', i18n("admin_remove_rank"), i18n("ranks_list"))
    ranksMenu:AddSubmenu(removeMenu):SetIcon('minus')

    for _, rankName in ipairs(m.GetAddableRanks()) do
        addMenu:AddButton(rankName):SetIcon('star'):on('buttonPress', function()
            local inputBox = SEED.Classes.InputBox(i18n("admin_rank_duration_days"), { type = "number", placeholder = i18n("admin_zero_for_permanent") })
            inputBox:on('confirmed', function(rankDuration)
                inputBox:Close()

                if not rankDuration or rankDuration < 0 then
                    GAME.Notification(i18n("invalid_duration"))
                    return
                end

                m:TriggerServerCallback('tryAddPlayerRank', function(err)
                    if err then
                        local errLabel = m.Errors[err]
                        if errLabel then
                            GAME.Notification(errLabel)
                        end

                        return
                    end

                    local rankDurationText = rankDuration > 0 and i18n("admin_rank_for_days", rankDuration) or i18n("admin_rank_permanently")
                    GAME.Notification(i18n("admin_rank_added", rankName, rankDurationText))
                end, currentPlayer.id, rankName, rankDuration)
            end)
        end)
    end

    removeMenu:on('beforeOpening', function()
        removeMenu:Reset()

        m:TriggerServerCallback('getPlayerRanks', function(ranks)
            for i = 1, #ranks do
                local rankName = ranks[i]
                local btn = nil

                btn = removeMenu:AddButton(rankName, i18n("admin_press_remove_rank")):SetIcon('star'):on('buttonPress', function()
                    m:TriggerServerCallback('tryRemovePlayerRank', function(err)
                        if err then
                            GAME.Notification(i18n('generic_error'))
                            return
                        end

                        btn:Remove()
                        removeMenu:SetIndex(1)
                        GAME.Notification(i18n("admin_rank_removed"))
                    end, currentPlayer.id, rankName)
                end)
            end

            removeMenu:Refresh()
        end, currentPlayer.id)
    end)
end

local function teleportPlayerToPropertyEntrance(propertyEntranceCoords)
    SEED.DoScreenFadeOut(250)
    Wait(250)
    GAME.Teleport(CPlayer().Ped, propertyEntranceCoords.xyz, { withVehicle = true, findGround = true })
    SEED.DoScreenFadeIn(500)
end

local function getPlayerCharacterProperties()
    local p = promise.new()
    m:TriggerServerCallback('getCharacterProperties', function(propertiesList, matePropertiesList)
        p:resolve({ owned = propertiesList, mate = matePropertiesList })
    end, currentPlayer.id)
    return Citizen.Await(p)
end

local playerPropertiesFilters = nil

local function addPropertyButton(propertiesMenu, property, isMateProperty)
    local holderDisplayedName = isMateProperty and i18n("admin_property_owner_line", property.holderDisplayedName) or ""
    local propertyButtonDesc = i18n("admin_property_desc",
        holderDisplayedName,
        propertiesMod.PropertyTypeLabels[property.type],
        not property.readableExpirationDate and i18n("purchase") or i18n("rent"),
        property.readableExpirationDate or i18nU("never"),
        property.extra.interiorId
    )

    local propertyButton = propertiesMenu:AddButton(property.extra.rpId, propertyButtonDesc):SetIcon('house')
    propertyButton:SetRightText(playerPropertiesFilters:GetRightText(property))
    propertyButton:on('buttonPress', function()
        teleportPlayerToPropertyEntrance(property.outCoords)
    end)
end

local function populatePlayerPropertiesMenu(propertiesMenu, propertiesList, keepIndex)
    propertiesMenu:Reset(keepIndex)

    playerPropertiesFilters:AddItems(propertiesMenu, function()
        populatePlayerPropertiesMenu(propertiesMenu, propertiesList, true)

        propertiesMenu:Refresh()
    end)

    propertiesMenu:AddSeparator(i18nU("properties"))
    local ownedProperties = playerPropertiesFilters:Apply(propertiesList.owned)
    for i = 1, #ownedProperties do
        local property = ownedProperties[i]
        addPropertyButton(propertiesMenu, property)
    end

    local mateProperties = playerPropertiesFilters:Apply(propertiesList.mate)
    propertiesMenu:AddSeparator(i18n("admin_co_properties"))
    for i = 1, #mateProperties do
        local property = mateProperties[i]
        addPropertyButton(propertiesMenu, property, true)
    end
end

function m.CreatePlayerPropertiesMenu()
    local propertiesMenu = SEED.Classes.xMenu('admin_player_properties_menu', i18nU("properties"), i18n("admin_player_properties_list"))

    local playerPropertiesButton = m.adminPlayerActionsMenu:AddButton(i18nU("properties"))
    playerPropertiesButton:SetIcon('building')
    playerPropertiesButton:SetRightText('➤')

    playerPropertiesButton:on('buttonPress', function()
        if not CPlayer.HasPermission('access_players_list') then
            GAME.Notification(i18nU('not_enough_perms'))
            return
        end

        m.adminPlayerActionsMenu:SwitchTo(propertiesMenu)
    end)

    propertiesMenu:on('beforeOpening', function()
        local propertiesList = getPlayerCharacterProperties()

        playerPropertiesFilters = playerPropertiesFilters or propertiesMod.CreatePropertyFilters(false)
        playerPropertiesFilters:Reset()

        populatePlayerPropertiesMenu(propertiesMenu, propertiesList)
    end)
end

local function getCharacterOwnedVehicles()
    local p = promise.new()

    m:TriggerServerCallback('getCharacterOwnedVehicles', function(ownedVehiclesList)
        p:resolve(ownedVehiclesList or {})
    end, currentPlayer.id)

    return Citizen.Await(p)
end

local function populateOwnedVehicleActionsMenu(vehiclesActionMenu, vehicle)
    vehiclesActionMenu:Reset()

    if vehicle.isSpawned then
        vehiclesActionMenu:AddButton(i18n("store")):on('buttonPress', function()
            m:TriggerServerCallback('deleteOwnedVehicleEntity', function(errorCode)
                vehiclesActionMenu:Show(false)

                if errorCode then
                    GAME.Notification(m.Errors[errorCode])
                    return
                end

                vehicle.isSpawned = false
                GAME.Notification(i18n("admin_vehicle_stored"))
            end, vehicle.id)
        end):SetIcon('warehouse')

        vehiclesActionMenu:AddButton(i18n("teleport_to")):on('buttonPress', function()
            m:EmitServer('tpToVehicle', vehicle.id)
        end):SetIcon('locate')
    end

    vehiclesActionMenu:AddButton(i18n("admin_bring")):on('buttonPress', function()
        local playerPed = CPlayer().Ped

        local coords = GetOffsetFromEntityInWorldCoords(playerPed, 0.0, 4.0, 0.0)
        local heading = GetEntityHeading(playerPed) + 180

        m:EmitServer('bringVehicle', vehicle.id, coords, heading)
    end):SetIcon('magnet')

    vehiclesActionMenu:AddButton(i18n("admin_see_trunk")):on('buttonPress', function()
        if not vehicle.inventoryId then
            GAME.Notification(i18n('generic_error'))
            return
        end

        m:TriggerServerCallback('searchOwnedVehicleInventory', function(errorCode)
            if errorCode then
                GAME.Notification(m.Errors[errorCode])
                return
            end

            vehiclesActionMenu:Show(false, true)

            inventory.OpenInventory({
                target = {
                    id = vehicle.inventoryId,
                    name = i18n("admin_vehicle_trunk")
                },
                hooks = {
                    ['removeTargetItem'] = function(data, cb)
                        if not CPlayer.HasPermission('manage_characters_vehicles') then
                            GAME.Notification(i18n('not_enough_perms'))
                            return
                        end

                        m:EmitServer('getOwnedVehicleInventoryItem', vehicle.id, data.name, data.amount, data.uniqueId, data.toSlot, data.fromSlot)
                        cb()
                    end,
                    ['addTargetItem'] = function(data, cb)
                        cb()
                    end,
                    ['closed'] = function()
                        vehiclesActionMenu:Show(true)
                        m:EmitServer('stopOwnedVehicleInventorySearch', vehicle.id)
                    end
                }
            })
        end, vehicle.id)
    end):SetIcon('truck')

    vehiclesActionMenu:AddButton(i18n("admin_delete_permanently")):on('buttonPress', function()
        if not CPlayer.HasPermission('delete_characters_vehicles') then
            GAME.Notification(i18n('not_enough_perms'))
            return
        end

        m:TriggerServerCallback('permanentlyRemoveCharacterOwnedVehicle', function(errorCode)
            vehiclesActionMenu:Show(false)

            if errorCode then
                GAME.Notification(m.Errors[errorCode])
                return
            end

            local cachedVehicles = cachedOwnedVehicles[currentPlayer.id].vehicles
            for i = 1, #cachedVehicles do
                if cachedVehicles[i].id == vehicle.id then
                    table.remove(cachedVehicles, i)
                    break
                end
            end

            GAME.Notification(i18n("admin_vehicle_deleted"))
        end, vehicle.id, currentPlayer.id)
    end):SetIcon('trash-2')

    vehiclesActionMenu:Refresh()
end

local function populatePlayerOwnedVehicleMenu(vehiclesMenu, vehicleActionsMenu)
    local cachedVehicles = cachedOwnedVehicles[currentPlayer.id].vehicles

    vehiclesMenu:Reset()

    for i = 1, #cachedVehicles do
        local vehicle = cachedVehicles[i]
        local vehicleLabel = vehicle.name or SEED.GetDisplayNameFromVehicleModel(vehicle.model, true) or i18nU("unknown")
        local vehicleButton = vehiclesMenu:AddButton(('%s [%s]'):format(vehicleLabel, vehicle.plate)):SetIcon('car')
        vehicleButton:SetRightText(vehicle.isSpawned and i18n("spawned") or i18n("admin_not_spawned"))

        vehicleButton:on('buttonPress', function()
            populateOwnedVehicleActionsMenu(vehicleActionsMenu, vehicle)
            vehiclesMenu:SwitchTo(vehicleActionsMenu)
        end)
    end
end

function m.CreatePlayerOwnedVehiclesMenu()
    local vehiclesMenu = SEED.Classes.xMenu('admin_player_vehicles_menu', i18nU("vehicles"), i18n("admin_player_vehicles_list"))
    local vehicleActionsMenu = SEED.Classes.xMenu('admin_player_vehicle_action_menu', i18n("vehicle"), i18n("available_actions"))

    local playerVehiclesBtn = m.adminPlayerActionsMenu:AddButton(i18nU("vehicles"))
    playerVehiclesBtn:SetIcon('car')
    playerVehiclesBtn:SetRightText('➤')

    playerVehiclesBtn:on('buttonPress', function()
        if not CPlayer.HasPermission('consult_characters_vehicles') then
            GAME.Notification(i18nU('not_enough_perms'))
            return
        end

        m.adminPlayerActionsMenu:SwitchTo(vehiclesMenu)
    end)

    vehiclesMenu:on('beforeOpening', function()
        cachedOwnedVehicles[currentPlayer.id] = { vehicles = getCharacterOwnedVehicles() }

        populatePlayerOwnedVehicleMenu(vehiclesMenu, vehicleActionsMenu)
    end)
end

local function populateSocietyVehicleActionsMenu(societyData, societyVehicles, vehicle)
    local actionsMenu = m.adminSocietyVehicleActionsMenu
    actionsMenu:Reset()

    if vehicle.isSpawned then
        actionsMenu:AddButton(i18n("store")):on('buttonPress', function()
            m:TriggerServerCallback('deleteOwnedVehicleEntity', function(errorCode)
                actionsMenu:Show(false)

                if errorCode then
                    GAME.Notification(m.Errors[errorCode])
                    return
                end

                vehicle.isSpawned = false
                GAME.Notification(i18n("admin_vehicle_stored"))
            end, vehicle.id)
        end):SetIcon('warehouse')

        actionsMenu:AddButton(i18n("teleport_to")):on('buttonPress', function()
            m:EmitServer('tpToVehicle', vehicle.id)
        end):SetIcon('locate')
    end

    actionsMenu:AddButton(i18n("admin_bring")):on('buttonPress', function()
        local playerPed = CPlayer().Ped

        local coords = GetOffsetFromEntityInWorldCoords(playerPed, 0.0, 4.0, 0.0)
        local heading = GetEntityHeading(playerPed) + 180

        m:EmitServer('bringVehicle', vehicle.id, coords, heading)

        vehicle.isSpawned = true
        actionsMenu:Show(false)
    end):SetIcon('magnet')

    actionsMenu:AddButton(i18n("admin_see_trunk")):on('buttonPress', function()
        if not vehicle.inventoryId then
            GAME.Notification(i18n('generic_error'))
            return
        end

        m:EmitServerCb('searchOwnedVehicleInventory', function(errorCode)
            if errorCode then
                GAME.Notification(m.Errors[errorCode])
                return
            end

            actionsMenu:Show(false, true)

            inventory.OpenInventory({
                target = {
                    id = vehicle.inventoryId,
                    name = i18n("admin_vehicle_trunk")
                },
                hooks = {
                    ['removeTargetItem'] = function(data, cb)
                        if not CPlayer.HasPermission('manage_characters_vehicles') then
                            GAME.Notification(i18n('not_enough_perms'))
                            return
                        end

                        m:EmitServer('getOwnedVehicleInventoryItem', vehicle.id, data.name, data.amount, data.uniqueId, data.toSlot, data.fromSlot)
                        cb()
                    end,
                    ['addTargetItem'] = function(data, cb)
                        cb()
                    end,
                    ['closed'] = function()
                        actionsMenu:Show(true)
                        m:EmitServer('stopOwnedVehicleInventorySearch', vehicle.id)
                    end
                }
            })
        end, vehicle.id)
    end):SetIcon('truck')

    actionsMenu:AddButton(i18n("admin_delete_permanently")):on('buttonPress', function()
        if not CPlayer.HasPermission('delete_characters_vehicles') then
            GAME.Notification(i18n('not_enough_perms'))
            return
        end

        m:EmitServerCb('permanentlyRemoveSocietyOwnedVehicle', function(errorCode)
            actionsMenu:Show(false)

            if errorCode then
                GAME.Notification(m.Errors[errorCode])
                return
            end

            for i = 1, #societyVehicles do
                if societyVehicles[i].id == vehicle.id then
                    table.remove(societyVehicles, i)
                    break
                end
            end

            m.OpenSocietyVehiclesMenu(societyData, societyVehicles)

            GAME.Notification(i18n("admin_vehicle_deleted"))
        end, vehicle.id, societyData.id)
    end):SetIcon('trash-2')

    actionsMenu:Refresh()
end

function m.OpenSocietyVehiclesMenu(societyData, societyVehicles, isSelecting, isAllSelected)
    local menu = m.adminSocietyVehiclesMenu
    menu:Reset()
    menu:SetActionButton(nil)

    if #societyVehicles == 0 then
        menu:AddButton(i18n("admin_no_vehicle")):SetIcon('car')
        menu:Refresh()
        return
    end

    local canDelete = CPlayer.HasPermission('delete_characters_vehicles')
    local canCopy = CPlayer.HasPermission('manage_characters_vehicles')

    if canDelete or canCopy then
        menu:AddCheckbox(i18n("admin_multiple_selection"), isSelecting):SetIcon('list-checks'):SetPinned(true):on('checkboxChange', function(checked)
            m.OpenSocietyVehiclesMenu(societyData, societyVehicles, checked)
        end)

        if isSelecting then
            menu:AddCheckbox(i18n("admin_select_all"), isAllSelected):SetIcon('check-check'):SetPinned(true):on('checkboxChange', function(checked)
                m.OpenSocietyVehiclesMenu(societyData, societyVehicles, true, checked)
            end)
        end

        menu:AddSeparator()
    end

    local selectedIds = {}

    for i = 1, #societyVehicles do
        local vehicle = societyVehicles[i]
        local vehicleLabel = vehicle.name or SEED.GetDisplayNameFromVehicleModel(vehicle.model, true) or i18nU("unknown")
        local label = ('%s [%s]'):format(vehicleLabel, vehicle.plate)

        if isSelecting then
            selectedIds[vehicle.id] = isAllSelected or nil

            menu:AddCheckbox(label, isAllSelected or false):SetIcon('car'):on('checkboxChange', function(checked)
                selectedIds[vehicle.id] = checked or nil
            end)
        else
            local vehicleButton = menu:AddButton(label):SetIcon('car')
            vehicleButton:SetRightText(vehicle.isSpawned and i18n("spawned") or i18n("admin_not_spawned"))

            vehicleButton:on('buttonPress', function()
                populateSocietyVehicleActionsMenu(societyData, societyVehicles, vehicle)
                menu:SwitchTo(m.adminSocietyVehicleActionsMenu)
            end)
        end
    end

    local function getSelectedIds()
        local vehicleIds = {}

        for vehicleId in pairs(selectedIds) do
            vehicleIds[#vehicleIds + 1] = vehicleId
        end

        return vehicleIds
    end

    if isSelecting and canDelete then
        menu:AddActionButton({ label = i18n("admin_delete_selection"), icon = 'trash-2', holdMs = 1000 }):on('buttonPress', function()
            local vehicleIds = getSelectedIds()

            if #vehicleIds == 0 then
                GAME.Notification(i18n("admin_no_vehicle_selected"))
                return
            end

            m:EmitServerCb('permanentlyRemoveSocietyOwnedVehicles', function(errorCode, deletedIds)
                if errorCode then
                    GAME.Notification(m.Errors[errorCode])
                    return
                end

                local isDeleted = {}

                for i = 1, #deletedIds do
                    isDeleted[deletedIds[i]] = true
                end

                for i = #societyVehicles, 1, -1 do
                    if isDeleted[societyVehicles[i].id] then
                        table.remove(societyVehicles, i)
                    end
                end

                m.OpenSocietyVehiclesMenu(societyData, societyVehicles)

                GAME.Notification(i18n("admin_vehicles_deleted", #deletedIds, #vehicleIds))
            end, vehicleIds, societyData.id)
        end)
    end

    if isSelecting and canCopy then
        menu:AddActionButton({ label = i18n("admin_copy_appearance"), description = i18n("admin_copy_appearance_desc"), icon = 'paintbrush', holdMs = 1000 }):on('buttonPress', function()
            local vehicleIds = getSelectedIds()

            if #vehicleIds == 0 then
                GAME.Notification(i18n("admin_no_vehicle_selected"))
                return
            end

            m:EmitServerCb('copySocietyVehiclesAppearance', function(errorCode, copiedCount)
                if errorCode then
                    GAME.Notification(m.Errors[errorCode])
                    return
                end

                GAME.Notification(i18n("admin_vehicles_appearance_copied", copiedCount, #vehicleIds))
            end, vehicleIds, societyData.id, SEED.GetEntityProperties(GetVehiclePedIsIn(CPlayer().Ped, false)))
        end)
    end

    menu:Refresh()
end

local function displayCooldowns(cooldownsMenu, cooldowns)
    cooldownsMenu:Reset()

    for i = 1, #cooldowns do
        local cooldown = cooldowns[i]
        local label = cooldown.label and i18n(cooldown.label) or cooldown.key
        local cooldownButton = cooldownsMenu:AddList(label, { i18n("reset") }):SetIcon('timer')
        cooldownButton:on('buttonPress', function()
            m:TriggerServerCallback('tryDeleteCooldown', function(err)
                if err then
                    local errLabel = m.Errors[err]
                    if errLabel then
                        GAME.Notification(errLabel)
                    end

                    return
                end

                table.remove(cooldowns, i)
                displayCooldowns(cooldownsMenu, cooldowns)

                GAME.Notification(i18n("admin_cooldown_removed"))
            end, cooldown.key, currentPlayer.id)
        end)
    end

    cooldownsMenu:Refresh()
end

function m.CreatePlayerCooldownsMenu()
    local cooldownsMenu = SEED.Classes.xMenu('admin_player_cooldowns_menu', i18n("cooldowns"), i18n("available_actions"))

    local manageCooldownsButton = m.adminPlayerActionsMenu:AddButton(i18n("cooldowns"))
    manageCooldownsButton:SetIcon('clock')
    manageCooldownsButton:on('buttonPress', function()
        if not CPlayer.HasPermission('manage_players_cooldowns') then
            GAME.Notification(i18nU('not_enough_perms'))
            return
        end

        m.adminPlayerActionsMenu:SwitchTo(cooldownsMenu)
    end)

    cooldownsMenu:on('beforeOpening', function()
        local p = promise.new()

        m:TriggerServerCallback('getPlayerCooldowns', function(cooldowns)
            p:resolve(cooldowns)
        end, currentPlayer.id)

        local cooldowns = Citizen.Await(p)

        displayCooldowns(cooldownsMenu, cooldowns)
    end)
end

local VK_LALT <const> = 0xA4
local VK_RALT <const> = 0xA5

function m.OpenAdminMenu()
    if not CPlayer.HasPermission('access_admin_menu') then
        return
    end

    if IsRawKeyDown(VK_LALT) or IsRawKeyDown(VK_RALT) then
        return
    end

    m.adminMenu:Show(not m.adminMenu:IsVisible(true), false)
end

local function sortReports(a, b)
    if a.priority == b.priority then
        if a.createdAt == b.createdAt then
            return a.id < b.id
        end

        return a.createdAt < b.createdAt
    end

    return a.priority < b.priority
end

m:OnNet('sendStaffsData', function(staffData)
    if staffData.reportsList then
        reports = staffData.reportsList or {}
        reportsLen = #reports
        table.sort(reports, sortReports)
        m.RefreshReportsMenu()
    end

    if staffData.onlineStaffs then
        onlineStaffs = staffData.onlineStaffs
    end

    if staffData.staffsInService then
        staffsInService = staffData.staffsInService
    end
end)

m:OnNet('cacheReport', function(report)
    reportsLen += 1
    reports[reportsLen] = report
    table.sort(reports, sortReports)
    m.RefreshReportsMenu()

    if not personalMenu.streamerMode then
        GAME.Notification(i18n("admin_new_report_received"))
    end
end)

m:OnNet('uncacheReport', function(reportId, code, staffName)
    for i = 1, reportsLen do
        if reports[i].id == reportId then
            table.remove(reports, i)
            reportsLen -= 1
            table.sort(reports, sortReports)
            m.RefreshReportsMenu()
            break
        end
    end

    if not personalMenu.streamerMode then
        if code == 1 then
            GAME.Notification(i18n("admin_report_taken_by", reportId, staffName))
        elseif code == 2 then
            GAME.Notification(i18n("admin_report_rejected_by", reportId, staffName))
        end
    end
end)

m:OnNet('copyReportPlayerId', function(playerServerId)
    SEED.CopyToClipboard(tostring(playerServerId))
    GAME.Notification(i18n("admin_report_player_id_copied"))
end)

m:OnNet('sendStaffMessage', function(message, staffId)
    local text = i18n("admin_staff_message", RAGE_Color('Blue'), message)
    PlaySoundFrontend(-1, 'CONFIRM_BEEP', 'HUD_MINI_GAME_SOUNDSET')

    if not staffId then
        GAME.Notification(text)
        return
    end

    GAME.ChoiceNotification(nil, i18nU('staff'), text, nil, nil, function()
        local inputBox = SEED.Classes.InputBox(i18n("admin_staff_reply_prompt"), { minCharacters = 1, maxCharacters = 100 })
        if not inputBox then
            return
        end

        inputBox:on('confirmed', function(reply)
            inputBox:Close()
            m:EmitServer('replyToStaff', staffId, reply)
        end)
    end, nil, i18n("reply"), true)
end)

m:OnNet('staffReply', function(playerId, playerName, message)
    GAME.Notification(i18n("admin_staff_reply_received", RAGE_Color('Blue'), ('%s (%d)'):format(playerName, playerId), message))
    PlaySoundFrontend(-1, 'CONFIRM_BEEP', 'HUD_MINI_GAME_SOUNDSET')
end)

m:OnNet('warpIntoVehicle', function(coords, vehicleNetId, seatIndex)
    GAME.Teleport(CPlayer().Ped, coords, { noOffset = true })

    local timeout = GetGameTimer() + WARP_INTO_VEHICLE_TIMEOUT
    while not NetworkDoesEntityExistWithNetworkId(vehicleNetId) do
        if GetGameTimer() > timeout then
            return
        end

        Wait(0)
    end

    local vehicle = NetworkGetEntityFromNetworkId(vehicleNetId)
    GAME.TaskWarpPedIntoVehicle(CPlayer().Ped, vehicle, seatIndex)
end)

do
    local renderedText = ''
    local textLineCount = 0
    local activeTargetPlayerServerId = nil
    local playersAdvandedIdsCache = {}

    function m.ToggleAdvancedIds()
        m.advancedIdActive = not m.advancedIdActive

        if not m.advancedIdActive then
            activeTargetPlayerServerId = nil
            GAME.Notification(i18n("admin_advanced_ids_stopped"))
            return
        end

        if m.advancedIdActive then
            GAME.Notification(i18n("admin_advanced_ids_started"))

            m:ThreadNow(function()
                while m.advancedIdActive do
                    Wait(250)

                    local entityInView = GAME.GetEntityInScreenView(50.0)
                    if entityInView == 0 or (not IsEntityAPed(entityInView) and not IsPedAPlayer(entityInView)) then
                        activeTargetPlayerServerId = nil
                        goto continue
                    end

                    local targetPlayerId = NetworkGetPlayerIndexFromPed(entityInView)
                    local targetPlayerServerId = GetPlayerServerId(targetPlayerId)
                    if targetPlayerServerId <= 0 then
                        activeTargetPlayerServerId = nil
                        goto continue
                    end

                    if targetPlayerServerId == activeTargetPlayerServerId then
                        goto continue
                    end

                    activeTargetPlayerServerId = targetPlayerServerId

                    local playerAdvandedIdsCache = playersAdvandedIdsCache[targetPlayerServerId]

                    if not playerAdvandedIdsCache or (GetGameTimer() - playerAdvandedIdsCache.lastRequest) >= 15000 then
                        local p = promise.new()

                        m:TriggerServerCallback("getPlayerAdvancedIdData", function(advancedData)
                            p:resolve(advancedData)
                        end, targetPlayerServerId)

                        local advancedData = Citizen.Await(p)

                        playerAdvandedIdsCache = {
                            username = advancedData[1],
                            societies = advancedData[2],
                            lastRequest = GetGameTimer()
                        }

                        playersAdvandedIdsCache[targetPlayerServerId] = playerAdvandedIdsCache
                    end

                    local playerCachedSocieties = playerAdvandedIdsCache.societies

                    local societiesNames = {}
                    if #playerCachedSocieties > 0 then
                        for i = 1, #playerCachedSocieties do
                            if i >= 6 then
                                societiesNames[i] = "..."
                                break
                            end

                            local society = playerCachedSocieties[i]
                            societiesNames[i] = ('%s: ~b~%s~s~'):format(society.name, society.gradeLabel)
                        end
                    end

                    renderedText = i18n("admin_advanced_ids_societies", playerAdvandedIdsCache.username, #societiesNames == 0 and i18n("admin_no_society") or table.concat(societiesNames, "\n"))
                    textLineCount = #societiesNames == 0 and 3 or #societiesNames + 2

                    :: continue ::
                end
            end)

            local textColor = { 255, 255, 255, 255 }

            m:ThreadNow(function()
                while m.advancedIdActive do
                    if activeTargetPlayerServerId then
                        local lineHeight = 0.026

                        local rectX = 0.9
                        local rectY = 0.5
                        local rectWidth = 0.15

                        local rectHeight = (textLineCount * lineHeight) + 0.015

                        DrawRect(rectX, rectY, rectWidth, rectHeight, 0, 0, 0, 200)

                        local textY = rectY - rectHeight / 2 + 0.01

                        GAME.DrawText(renderedText, vec2(rectX, textY), 0.4, 4, textColor, true)
                        Wait(0)
                    else
                        Wait(250)
                    end
                end
            end)
        end
    end

    local function invalidateAdvancedIdsCache(playerServerId)
        if type(playerServerId) ~= 'number' then
            table.wipe(playersAdvandedIdsCache)
            activeTargetPlayerServerId = nil
            return
        end

        playersAdvandedIdsCache[playerServerId] = nil
        if activeTargetPlayerServerId == playerServerId then
            activeTargetPlayerServerId = nil
        end
    end

    m:OnNet("advancedIdToggle", m.ToggleAdvancedIds)
    m:OnNet("idTags:snapshot", function()
        invalidateAdvancedIdsCache(nil)
    end)
    m:OnNet("idTags:update", function(playerServerId)
        invalidateAdvancedIdsCache(playerServerId)
    end)
    m:OnNet("idTags:remove", function(playerServerId)
        invalidateAdvancedIdsCache(playerServerId)
    end)
end

do
    local vanishActive = false

    m:OnNet("vanishToggle", function(_vanishActive)
        vanishActive = _vanishActive

        if not vanishActive then
            GAME.Notification(i18n("admin_vanish_disabled"))
            return
        end

        GAME.Notification(i18n("admin_vanish_enabled"))
    end)
end

m:OnStart(function()
    local function canUseStaffActions()
        return CPlayer.HasPermission('access_admin_menu') and m.IsInStaffMode()
    end

    local playerStaffOption = target.Player({ distance = 45.0, includeSelf = true }):AddOption(i18n("staff"), 'user-pen'):ShowWhen(canUseStaffActions)

    playerStaffOption:AddOption(i18n("admin_open_player_menu"), 'user-pen')
        :ShowWhen(canUseStaffActions)
        :on('select', function(ctx)
            local targetPlayer = NetworkGetPlayerIndexFromPed(ctx.entity)
            m.OpenPlayerAdminMenu(targetPlayer)
        end)

    playerStaffOption:AddOption(i18n("kick"), 'shield-plus')
        :ShowWhen(function(ctx)
            return canUseStaffActions() and not ctx:IsSelf()
        end)
        :on('select', function(ctx)
            local targetPlayer = NetworkGetPlayerIndexFromPed(ctx.entity)
            local targetServerId = GetPlayerServerId(targetPlayer)

            kickPlayer(targetServerId)
        end)

    playerStaffOption:AddOption(i18n("sanction"), 'triangle-alert')
        :ShowWhen(function(ctx)
            return canUseStaffActions() and not ctx:IsSelf()
        end)
        :on('select', function(ctx)
            local targetPlayer = NetworkGetPlayerIndexFromPed(ctx.entity)
            local targetServerId = GetPlayerServerId(targetPlayer)

            m:EmitServer('openWarnMenu', targetServerId)
        end)

    playerStaffOption:AddOption(i18n("heal"), "bandage")
        :ShowWhen(function(ctx)
            local ped = ctx.entity

            return canUseStaffActions() and CPlayer.HasPermission("heal") and
                not IsPlayerDead(NetworkGetPlayerIndexFromPed(ped)) and
                GetEntityHealth(ped) < GetEntityMaxHealth(ped)
        end)
        :on("select", function(ctx)
            local targetPlayer = NetworkGetPlayerIndexFromPed(ctx.entity)

            m:EmitServer("healPlayer", GetPlayerServerId(targetPlayer))
        end)

    playerStaffOption:AddOption(i18n("revive"), "briefcase-medical")
        :ShowWhen(function(ctx)
            return canUseStaffActions() and CPlayer.HasPermission("revive") and
                IsPlayerDead(NetworkGetPlayerIndexFromPed(ctx.entity))
        end)
        :on("select", function(ctx)
            local targetPlayer = NetworkGetPlayerIndexFromPed(ctx.entity)

            m:EmitServer("revivePlayer", GetPlayerServerId(targetPlayer))
        end)

    local function canCopyEntityInfo(ctx)
        local entity = ctx.entity

        return CPlayer.HasPermission('access_admin_menu') and
            m.IsInStaffMode() and
            NetworkGetEntityIsNetworked(entity) and
            (GetEntityType(entity) ~= rageE.EntityType.Ped or not IsPedAPlayer(entity))
    end

    local function addEntityStaffOptions(entityTarget)
        local staffOption = entityTarget:AddOption(i18n("staff"), 'user-pen'):ShowWhen(canCopyEntityInfo)

        staffOption:AddOption(i18n("admin_copy_creator_id"), 'id-card')
            :ShowWhen(canCopyEntityInfo)
            :on('select', function(ctx)
                m:EmitServerCb('getFirstEntityOwner', function(ownerServerId)
                    if not ownerServerId then
                        GAME.Notification(i18n("admin_entity_not_synced"))
                        return
                    end

                    if ownerServerId == -1 then
                        GAME.Notification(i18n("admin_entity_created_by_server"))
                        return
                    end

                    SEED.CopyToClipboard(tostring(ownerServerId))
                    GAME.Notification(i18n("admin_creator_id_copied"))
                end, NetworkGetNetworkIdFromEntity(ctx.entity))
            end)

        staffOption:AddOption(i18n("admin_copy_user_id"), 'id-card')
            :ShowWhen(canCopyEntityInfo)
            :on('select', function(ctx)
                m:EmitServerCb('getEntityOwner', function(ownerServerId)
                    if not ownerServerId then
                        GAME.Notification(i18n("admin_entity_not_synced"))
                        return
                    end

                    if ownerServerId == -1 then
                        GAME.Notification(i18n("admin_entity_no_user"))
                        return
                    end

                    SEED.CopyToClipboard(tostring(ownerServerId))
                    GAME.Notification(i18n("admin_user_id_copied"))
                end, NetworkGetNetworkIdFromEntity(ctx.entity))
            end)

        staffOption:AddOption(i18n("admin_receive_temp_keys"), 'key')
            :ShowWhen(function(ctx)
                return GetEntityType(ctx.entity) == rageE.EntityType.Vehicle and canCopyEntityInfo(ctx)
            end)
            :on('select', function(ctx)
                vehicleMod:TriggerServerCallback('receiveVehicleKeys', function(errorCode)
                    if errorCode then
                        GAME.Notification(i18n(vehicleMod.Errors[errorCode]))
                        return
                    end

                    GAME.Notification(i18n('received_temporary_vehicle_keys'))
                end, NetworkGetNetworkIdFromEntity(ctx.entity))
            end)

        staffOption:AddOption(i18n("repair_the_vehicle"), 'wrench')
            :ShowWhen(function(ctx)
                return GetEntityType(ctx.entity) == rageE.EntityType.Vehicle and
                    CPlayer.HasPermission('repair_vehicle') and m.IsInStaffMode()
            end)
            :on('select', function(ctx)
                vehicleMod:EmitServerCb('repairVehicle', function(errorCode)
                    if errorCode then
                        GAME.Notification(i18n(vehicleMod.Errors[errorCode]))
                        return
                    end

                    GAME.Notification(i18n("admin_vehicle_repaired"))
                end, NetworkGetNetworkIdFromEntity(ctx.entity))
            end)

        staffOption:AddOptions(m.spawnedPedStaffActions)
    end

    addEntityStaffOptions(target.Ped({ distance = 45.0 }))
    addEntityStaffOptions(target.Vehicle({ distance = 45.0 }))
    addEntityStaffOptions(target.Object({ distance = 45.0 }))
end)

local function initStaffHud()
    m:Thread(function()
        local STAFF_HUD_TICK_DELAY <const> = 250
        local lastReports, lastBusy, lastAvailable = nil, nil, nil

        while not ui.IsReady() do
            Wait(0)
        end

        while true do
            Wait(STAFF_HUD_TICK_DELAY)

            local canTakeReports <const> = CPlayer.HasPermission('take_reports')
            local canSeeStaffs <const> = CPlayer.HasPermission('see_online_staffs')

            local visible <const> = ensureStaffHudVisible()
                and ((canTakeReports and reportsLen > 0) or canSeeStaffs)

            if not visible then
                if lastReports then
                    lastReports, lastBusy, lastAvailable = nil, nil, nil
                    ui.vueUi:SendMessage({ action = "hud_setStaffInfo" })
                end

                goto continue
            end

            local reportsAmount <const> = canTakeReports and reportsLen or 0
            local busyAmount <const> = canSeeStaffs and math.max(onlineStaffs - staffsInService, 0) or 0
            local availableAmount <const> = canSeeStaffs and staffsInService or 0

            if reportsAmount == lastReports and busyAmount == lastBusy and availableAmount == lastAvailable then
                goto continue
            end

            lastReports, lastBusy, lastAvailable = reportsAmount, busyAmount, availableAmount

            ui.vueUi:SendMessage({
                action = "hud_setStaffInfo",
                staff = { reports = reportsAmount, staffBusy = busyAmount, staffAvailable = availableAmount }
            })

            :: continue ::
        end
    end)
end

local function onPlayerSpawned(spawn, firstSpawn)
    if not firstSpawn then
        return
    end

    SEED.RemoveListener('playerSpawned', onPlayerSpawned)

    initStaffHud()

    if m.seePlayersBlips then
        if CPlayer.HasPermission('see_players_blips') then
            m:EmitServer('togglePlayersBlips', m.seePlayersBlips)
        else
            SetResourceKvpInt('admin:players_blips', 0)
        end
    end
end

SEED.On('playerSpawned', onPlayerSpawned)
