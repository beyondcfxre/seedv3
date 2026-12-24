--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("admin")

local personalMenu = Modules.Get('personalmenu')

local screenshot = Modules.Get('screenshot')

m.Errors = {
    [0x1] = i18n("generic_error"),
    [0x2] = i18n("admin_err_invalid_param"),
    [0x3] = i18n("admin_err_missing_params"),
    [0x4] = i18n("admin_err_save_cooldown"),
    [0x5] = i18n("admin_err_edit_cooldown"),
    [0x6] = i18n("admin_err_shop_vehicle_delete"),
    [0x7] = i18n("admin_err_vehicle_not_spawned"),
    [0x8] = i18n("admin_err_not_in_property"),
    [0x9] = i18n("admin_err_no_permission"),
    [0xA] = i18n("admin_err_not_enough_funds"),
    [0xB] = i18n("admin_err_no_ban_found"),
    [0xC] = i18n("admin_err_target_higher_privilege"),
    [0xD] = i18n("admin_err_role_already_owned"),
    [0xE] = i18n("admin_err_role_not_owned"),
    [0xF] = i18n("admin_err_role_higher_privilege"),
    [0x10] = i18n("admin_err_permission_not_owned"),
    [0x11] = i18n("admin_err_role_position_too_high"),
    [0x12] = i18n("admin_err_role_not_found"),
    [0x13] = i18n("admin_err_account_not_found"),
    [0x14] = i18n("admin_err_not_in_vehicle")
}

m.AutoSpectateErrors = {
    [0x1] = i18n("generic_error"),
    [0x2] = i18n("admin_err_no_player_to_spectate"),
    [0x3] = i18n("admin_err_cant_spectate_player")
}

m.ParticlesKey = {
    Cancel = 73,
    Play = 191,
    Test = 46,
    Save = 246,
    Bookmark = 29,
    Increase = 208,
    Decrease = 207,
    Rotation = 45,
    ChangeColor = 74,
}

m.KeepVehSpawnKey = 21

m.OpenPlayerMenuControl = 24
m.DeleteEntityControl = 58
m.StopSpectateControl = 73

m.AutoSpectateControl = 23
m.AutoSpectateIgnoreControl = 23
m.AutoSpectateValidateControl = 58
m.ChangePerspectiveControl = 0
m.HideControlsControl = 74

m.noclipActive = false
m.noclipFreecam = SEED.Classes.FreeCamera()
m.noclipFreecam:EnableControl(0, m.OpenPlayerMenuControl, i18n("admin_player_menu"))
m.noclipFreecam:EnableControl(0, m.DeleteEntityControl, i18n("admin_delete_entity"))
m.noclipFreecam:EnableControl(0, m.AutoSpectateControl, i18n("admin_auto_spectate_short"))
m.noclipFreecam:EnableControl(0, m.ChangePerspectiveControl, nil)
m.noclipFreecam:EnableControl(0, m.HideControlsControl, nil)

m.invincibilityActive = false
m.invisibilityActive = false
m.firstPersonActive = false
m.freezeActive = false
m.idActive = false
m.advancedIdActive = false
m.staffMode = false

local VEHICLE_CAM_OFFSET_MULT = vec3(0.0, -8.0, 0.5)
local PED_CAM_OFFSET_MULT = vec3(0.0, -4.0, 0.5)
local FIRST_PERSON_CAM_OFFSET_MULT = vec3(0.0, 0.0, 0.5)

local canSendReport = true

function m.SetReportPending()
    canSendReport = false
end

m.noclipFreecam:on('beforeTick', function()
    local playerPed = PlayerPedId()
    m.noclipFreecam.coords = GetEntityCoords(playerPed)
end)

local function toggleEntityAlpha(entity, toggle)
    if toggle then
        if m.firstPersonActive then
            SetEntityAlpha(entity, 0, false)
        else
            SetEntityAlpha(entity, 51, false)
        end
    else
        ResetEntityAlpha(entity)
    end
end

m.noclipFreecam:on('tick', function()
    local playerPed = PlayerPedId()

    local vehicle = GetVehiclePedIsIn(playerPed, false)
    if vehicle > 0 then
        SetEntityVelocity(vehicle, 0.0, 0.0, 0.0)

        SetPedIntoVehicle(playerPed, vehicle, -1)
        toggleEntityAlpha(playerPed, true)
    else
        SetEntityVelocity(playerPed, 0.0, 0.0, 0.0)
    end
end)

local function applyEntityNoclipOverrides(entity, toggled, vehiclePassenger, entityOwner)
    if not vehiclePassenger then
        FreezeEntityPosition(entity, toggled)
        SetEntityInvincible(entity, toggled)

        if not toggled and IsEntityAVehicle(entity) then
            ActivatePhysics(entity)
        end
    end

    if entityOwner then
        SetEntityCollision(entity, not toggled, false)
        SetEntityVisible(entity, not toggled, false)
    end

    SetEntityLocallyVisible(entity)
    toggleEntityAlpha(entity, toggled)
end

local function applyPlayerNoclipOverrides(playerPed, toggled, vehiclePassenger)
    applyEntityNoclipOverrides(playerPed, toggled, vehiclePassenger, true)

    local vehicle = vehiclePassenger or GetVehiclePedIsIn(playerPed, false)

    if vehicle > 0 then
        applyEntityNoclipOverrides(vehicle, toggled, vehiclePassenger, not vehiclePassenger)

        for seatIdx = -1, (GetVehicleMaxNumberOfPassengers(vehicle) - 1) do
            local pedInSeat = GetPedInVehicleSeat(vehicle, seatIdx)

            if pedInSeat > 0 and pedInSeat ~= playerPed then
                applyEntityNoclipOverrides(pedInSeat, toggled, vehiclePassenger, false)
            end
        end

        SetVehicleDoorsLocked(vehicle, toggled and 2 or 0)
    end

    local PlayerId = CPlayer().ID

    SetEveryoneIgnorePlayer(PlayerId, toggled)
    if IS_GTA5 then
        SetPoliceIgnorePlayer(PlayerId, toggled)
    end
end

function m.InitInvincibilityThread()
    m:ThreadNow(function()
        while m.invincibilityActive do
            SetEntityInvincible(CPlayer().Ped, true)
            Wait(0)
        end

        SetEntityInvincible(CPlayer().Ped, false)
    end)
end

function m.InitInvisibilityThread()
    m:ThreadNow(function()
        while m.invisibilityActive do
            SetEntityVisible(CPlayer().Ped, false, false)
            Wait(0)
        end

        SetEntityVisible(CPlayer().Ped, true, false)
    end)
end

local inNoclipVehicle = nil

local function updateNoclipPassengerVehicle(vehicle)
    if not vehicle then
        if inNoclipVehicle then
            applyPlayerNoclipOverrides(PlayerPedId(), false, inNoclipVehicle)
            inNoclipVehicle = nil
        end

        return
    end

    local threadActive = inNoclipVehicle
    inNoclipVehicle = vehicle

    if threadActive then
        return
    end

    m:ThreadNow(function()
        local lastNoclipVehicle = nil

        while inNoclipVehicle do
            if not DoesEntityExist(inNoclipVehicle) then
                updateNoclipPassengerVehicle(nil)
                break
            end

            local playerPed = PlayerPedId()

            if lastNoclipVehicle and lastNoclipVehicle ~= inNoclipVehicle and DoesEntityExist(lastNoclipVehicle) then
                applyPlayerNoclipOverrides(playerPed, false, inNoclipVehicle)
            end

            applyPlayerNoclipOverrides(playerPed, true, inNoclipVehicle)
            lastNoclipVehicle = inNoclipVehicle

            Wait(0)
        end
    end)
end

AddStateBagChangeHandler('noclip', nil, function(bagName, key, value, reserved, replicated)
    if replicated then
        return
    end

    local entity = GetEntityFromStateBagName(bagName)
    if entity == 0 then
        return
    end

    if NetworkHasControlOfEntity(entity) and NetworkGetEntityOwner(entity) == PlayerId() then
        SetEntityVisible(entity, not value, false)
    end

    if entity ~= CPlayer().Vehicle or CPlayer().IsDriver or m.noclipActive then
        return
    end

    if value then
        if entity ~= inNoclipVehicle then
            updateNoclipPassengerVehicle(entity)
        end
    else
        if entity == inNoclipVehicle then
            updateNoclipPassengerVehicle(nil)
        end
    end
end)

SEED.On('playerEnteredVehicle', function(vehicle)
    if m.noclipActive then
        return
    end

    if Entity(vehicle).state.noclip then
        updateNoclipPassengerVehicle(vehicle)
    else
        updateNoclipPassengerVehicle(nil)
    end
end)

SEED.On('playerExitedVehicle', function()
    if m.noclipActive then
        return
    end

    updateNoclipPassengerVehicle(nil)
end)

local function getAimedPlayers(entity)
    if IsEntityAPed(entity) and IsPedInAnyVehicle(entity, false) then
        entity = GetVehiclePedIsIn(entity, false)
    end

    if IsEntityAVehicle(entity) then
        return entity, m.GetSeatsPassengersUiData(entity)
    end

    if IsEntityAPed(entity) and IsPedAPlayer(entity) then
        return nil, { { passengerServerId = GetPlayerServerId(NetworkGetPlayerIndexFromPed(entity)) } }
    end

    return nil, {}
end

function m.InitNoclipThread()
    if m.firstPersonActive then
        if CPlayer().IsDriver then
            m.noclipFreecam:AttachTo(CPlayer().Vehicle, FIRST_PERSON_CAM_OFFSET_MULT)
        else
            m.noclipFreecam:AttachTo(CPlayer().Ped, FIRST_PERSON_CAM_OFFSET_MULT)
        end
    elseif CPlayer().IsDriver then
        m.noclipFreecam:AttachTo(CPlayer().Vehicle, VEHICLE_CAM_OFFSET_MULT)
    else
        m.noclipFreecam:AttachTo(CPlayer().Ped, PED_CAM_OFFSET_MULT)
    end

    m.noclipFreecam:SetActive(true)

    m:ThreadNow(function()
        local aimingPlayer = false

        while m.noclipActive do
            local _, seats = getAimedPlayers(GAME.GetEntityInScreenView(100.0))
            local aiming = #seats > 0

            if aiming ~= aimingPlayer then
                aimingPlayer = aiming
                m.noclipFreecam:SetControlName(m.AutoSpectateControl, i18n(aiming and "admin_spectate_short" or "admin_auto_spectate_short"))
            end

            Wait(250)
        end

        m.noclipFreecam:SetControlName(m.AutoSpectateControl, i18n("admin_auto_spectate_short"))
    end)

    m:ThreadNow(function()
        local pmControlPressedAt = 0

        while m.noclipActive do
            if not m.isInSpectate then
                if m.firstPersonActive then
                    if CPlayer().IsDriver then
                        m.noclipFreecam:AttachTo(CPlayer().Vehicle, FIRST_PERSON_CAM_OFFSET_MULT)
                    else
                        m.noclipFreecam:AttachTo(CPlayer().Ped, FIRST_PERSON_CAM_OFFSET_MULT)
                    end
                elseif CPlayer().IsDriver then
                    m.noclipFreecam:AttachTo(CPlayer().Vehicle, VEHICLE_CAM_OFFSET_MULT)
                else
                    m.noclipFreecam:AttachTo(CPlayer().Ped, PED_CAM_OFFSET_MULT)
                end

                if personalMenu.characterHudVisible and m.noclipFreecam:AreControlsVisible() then
                    local sizeBackground = GAME.PxToVp(vec2(8, 8))
                    local sizeFront = GAME.PxToVp(vec2(6, 6))
                    DrawRect(0.5, 0.5, sizeBackground.x, sizeBackground.y, 0, 0, 0, 255)
                    DrawRect(0.5, 0.5, sizeFront.x, sizeFront.y, 255, 255, 255, 255)
                end

                if not m.noclipFreecam:IsActive() then
                    m.noclipFreecam:SetActive(true)
                end

                if IsControlJustPressed(0, m.OpenPlayerMenuControl) then
                    pmControlPressedAt = GetGameTimer()
                end

                if IsControlJustReleased(0, m.OpenPlayerMenuControl) then
                    local pressTime = pmControlPressedAt ~= 0 and GetGameTimer() - pmControlPressedAt or 0
                    pmControlPressedAt = 0

                    m:ThreadNow(function()
                        if m.spectateFrame and m.spectateFrame.visible then
                            return
                        end

                        local entityInView = GAME.GetEntityInScreenView(100.0)
                        if entityInView == 0 then
                            return
                        end

                        if pressTime >= 500 and IsEntityAVehicle(entityInView) then
                            m.SetSpectateUIDisplay(true, entityInView, 'PLAYER_MENU')
                            return
                        end

                        local targetPlayerPed = IsEntityAVehicle(entityInView) and not IsVehicleSeatFree(entityInView, -1) and GetPedInVehicleSeat(entityInView, -1) or entityInView

                        if targetPlayerPed and IsPedAPlayer(targetPlayerPed) then
                            m.OpenPlayerAdminMenu(NetworkGetPlayerIndexFromPed(targetPlayerPed))
                        end
                    end)
                end

                if IsControlJustReleased(0, m.DeleteEntityControl) then
                    m:ThreadNow(function()
                        local entityInView = GAME.GetEntityInScreenView(100.0)
                        if entityInView == 0 then
                            return
                        end

                        local isPed = IsEntityAPed(entityInView)

                        if isPed then
                            if IsPedInAnyVehicle(entityInView, false) then
                                entityInView = GetVehiclePedIsIn(entityInView, false)
                                isPed = false
                            end
                        end

                        if isPed and IsPedAPlayer(entityInView) then
                            return
                        end

                        m:EmitServer('deleteEntity', NetworkGetNetworkIdFromEntity(entityInView))
                    end)
                end

                if IsControlJustReleased(0, m.AutoSpectateControl) then
                    if not IsPedInAnyVehicle(CPlayer().Ped, false) then
                        m:ThreadNow(function()
                            if m.spectateFrame and m.spectateFrame.visible then
                                return
                            end

                            local vehicle, seats = getAimedPlayers(GAME.GetEntityInScreenView(100.0))

                            if #seats == 0 then
                                m.StartAutoSpectate()
                            elseif #seats == 1 then
                                m:EmitServer('spectatePlayer', seats[1].passengerServerId)
                            else
                                m.SetSpectateUIDisplay(true, vehicle, 'SPECTATE')
                            end
                        end)
                    else
                        GAME.Notification(i18n("admin_action_unavailable_in_vehicle"))
                    end
                end

                if IsControlJustReleased(0, m.ChangePerspectiveControl) then
                    m.firstPersonActive = not m.firstPersonActive
                end

                if IsControlJustReleased(0, m.HideControlsControl) then
                    local currentVisibility = m.noclipFreecam:AreControlsVisible()
                    m.noclipFreecam:SetControlsVisible(not currentVisibility)
                end
            else
                if m.noclipFreecam:IsActive() then
                    m.noclipFreecam:SetActive(false)
                end
            end

            applyPlayerNoclipOverrides(CPlayer().Ped, true)
            Wait(0)
        end

        if m.noclipFreecam:IsActive() then
            m.noclipFreecam:SetActive(false)
        end

        applyPlayerNoclipOverrides(CPlayer().Ped, false)

        m:Emit('noclipStopped')
    end)
end

function m.InitFreezeThread()
    m:ThreadNow(function()
        while m.freezeActive do
            SEED.FreezePlayer(true, false)
            Wait(0)
        end
    end)
end

function m.GetGamerTagsDistance()
    local gamerTagsDistance = GetResourceKvpInt('admin:gamer_tags_distance')
    return gamerTagsDistance ~= 0 and gamerTagsDistance or 424.0
end

local playerOst = {}

AddStateBagChangeHandler('ost', nil, function(bagName, _, value)
    local serverId <const> = tonumber(bagName:match('^player:(%d+)$'))
    if serverId then
        playerOst[serverId] = value ~= nil and true or nil
    end
end)

AddEventHandler('onPlayerDropped', function(serverId)
    playerOst[serverId] = nil
end)

if IS_GTA5 then
    m.activeTags = {}
    m.activeTagsMutex = {}

    local idTagsCache = {}

    local ID_ICONS_TXD <const> = "admin_id_tags"
    local ID_ICONS <const> = { "police", "ems", "fib", "government", "new" }

    m:OnStart(function()
        local txd <const> = CreateRuntimeTxd(ID_ICONS_TXD)
        local path <const> = m:GetPath()

        for i = 1, #ID_ICONS do
            CreateRuntimeTextureFromImage(txd, ID_ICONS[i], ("%s/assets/id-tags/%s.png"):format(path, ID_ICONS[i]))
        end
    end)

    local function idIcon(name)
        return ("<img src='img://%s/%s' width='20' height='20' vspace='-12'/> "):format(ID_ICONS_TXD, name)
    end

    local ID_JOB_ICONS <const> = {
        police = idIcon("police"),
        ems = idIcon("ems"),
        fib = idIcon("fib"),
        government = idIcon("government")
    }

    local ID_NEW_ICON <const> = idIcon("new")

    local function unpackIdTagEntry(entry)
        if type(entry) ~= 'string' then
            return "", false, nil
        end

        local isPrincipal <const>, job <const>, crewTag <const> = entry:match('^(%d)|([^|]*)|(.*)$')
        return crewTag or "", isPrincipal == "1", job ~= "" and job or nil
    end

    local function reconcileIdTagsWithCache()
        local activeTagsMutex <const> = m.activeTagsMutex
        local removedAny = false

        for i = #activeTagsMutex, 1, -1 do
            local tag <const> = activeTagsMutex[i]
            if tag then
                local newCrewTag <const>, newIsPrincipal <const>, newJob <const> = unpackIdTagEntry(idTagsCache[tag.playerServerId])
                if newCrewTag ~= (tag.crewTag or "") or newIsPrincipal ~= (tag.isPrincipal or false) or newJob ~= tag.job then
                    if tag.handle then
                        RemoveMpGamerTag(tag.handle)
                    end
                    table.remove(activeTagsMutex, i)
                    removedAny = true
                end
            end
        end

        if removedAny then
            local _activeTags <const> = {}
            for i = 1, #activeTagsMutex do
                _activeTags[i] = activeTagsMutex[i]
            end
            m.activeTags = _activeTags
        end
    end

    local function requestIdTagsSnapshot()
        m:EmitServer('requestIdTagsSnapshot')
    end

    m:OnNet('idTags:snapshot', function(tags)
        idTagsCache = tags or {}
        reconcileIdTagsWithCache()
    end)

    m:OnNet('idTags:update', function(playerServerId, packedIdTag)
        if type(playerServerId) ~= 'number' then
            return
        end

        if type(packedIdTag) == 'string' and packedIdTag ~= '' then
            idTagsCache[playerServerId] = packedIdTag
        else
            idTagsCache[playerServerId] = nil
        end

        reconcileIdTagsWithCache()
    end)

    m:OnNet('idTags:remove', function(playerServerId)
        if type(playerServerId) ~= 'number' then
            return
        end

        idTagsCache[playerServerId] = nil
        reconcileIdTagsWithCache()
    end)

    m:Thread(function()
        local playerId = PlayerId()
        local GetPlayerPed = GetPlayerPed
        local GetPlayerServerId = GetPlayerServerId
        local GetPlayerName = GetPlayerName
        local wasIdsActive = false

        local isNinjaProject <const> = MATCH_PROJECT('rp:ninja')
        local activeTagsMutex <const> = m.activeTagsMutex
        local activeTagsByPlayerId <const> = {}

        while true do
            if m.idActive then
                if not wasIdsActive then
                    requestIdTagsSnapshot()
                    wasIdsActive = true
                end

                table.wipe(activeTagsByPlayerId)
                local seeVanishPlayers = CPlayer.HasPermission('see_vanish_players')

                for i = #activeTagsMutex, 1, -1 do
                    local tag <const> = activeTagsMutex[i]

                    if tag then
                        if IsMpGamerTagActive(tag.handle) then
                            if (not tag.state.vanish or seeVanishPlayers) and tag.state.rank == tag.rank then
                                activeTagsByPlayerId[tag.playerId] = true
                            else
                                table.remove(activeTagsMutex, i)
                                RemoveMpGamerTag(tag.handle)
                            end
                        else
                            table.remove(activeTagsMutex, i)
                        end
                    end
                end

                do
                    local activePlayers <const> = GetActivePlayers()

                    for i = 1, #activePlayers do
                        local targetPlayer <const> = activePlayers[i]

                        if targetPlayer ~= playerId then
                            if not activeTagsByPlayerId[targetPlayer] then
                                local targetPed <const> = GetPlayerPed(targetPlayer)

                                if targetPed > 0 then
                                    local targetPlayerServerId <const> = GetPlayerServerId(targetPlayer)
                                    local playerState = Player(targetPlayerServerId).state

                                    if not playerState.vanish or seeVanishPlayers then
                                        local sanitizedName <const> = SEED.SanitizeUiString(GetPlayerName(targetPlayer)):gsub("'[^\32-\126]'", "")
                                        local displayName = sanitizedName == "" and i18nU("unknown") or sanitizedName
                                        if isNinjaProject and playerState.fullName then
                                            displayName = ('%s | %s'):format(playerState.fullName, displayName)
                                        end
                                        local tf = playerState.tf
                                        local tfPrefix <const> = tf and tf < 3 and ID_NEW_ICON or ""
                                        local crewTag <const>, isPrincipal <const>, job <const> = unpackIdTagEntry(idTagsCache[targetPlayerServerId])
                                        local jobPrefix <const> = job and ID_JOB_ICONS[job] or ""
                                        local rank <const> = playerState.rank
                                        local r <const>, g <const>, b <const> = GetHudColour(m.GetRankTagColor(rank))
                                        local renderedText <const> = ("%s%s<font color='#%02X%02X%02X'>[%d] %s</font>"):format(tfPrefix, jobPrefix, r, g, b, targetPlayerServerId, displayName)
                                        local tagHandle <const> = CreateFakeMpGamerTag(targetPed, renderedText, crewTag ~= "", false, crewTag, 0)

                                        playerOst[targetPlayerServerId] = playerState.ost ~= nil and true or nil

                                        activeTagsMutex[#activeTagsMutex + 1] = {
                                            handle = tagHandle,
                                            playerId = targetPlayer,
                                            playerServerId = targetPlayerServerId,
                                            state = playerState,
                                            rank = rank,
                                            crewTag = crewTag,
                                            isPrincipal = isPrincipal,
                                            job = job
                                        }
                                    end
                                end
                            end
                        end
                    end
                end

                local _activeTags <const> = {}

                for i = 1, #activeTagsMutex do
                    _activeTags[i] = activeTagsMutex[i]
                end

                m.activeTags = _activeTags
            else
                wasIdsActive = false
            end

            Wait(m.idActive and 100 or 200)
        end
    end)
end

m:Thread(function()
    if IS_GTA5 then
        local GTComponents <const> = {
            GAMER_NAME = 0,
            CREW_TAG = 1,
            healthArmour = 2,
            BIG_TEXT = 3,
            AUDIO_ICON = 4,
            MP_USING_MENU = 5,
            MP_PASSIVE_MODE = 6,
            WANTED_STARS = 7,
            MP_DRIVER = 8,
            MP_CO_DRIVER = 9,
            MP_TAGGED = 10,
            GAMER_NAME_NEARBY = 11,
            ARROW = 12,
            MP_PACKAGES = 13,
            INV_IF_PED_FOLLOWING = 14,
            RANK_TEXT = 15,
            MP_TYPING = 16,
            MP_BAG_LARGE = 17,
            MP_TAG_ARROW = 18,
            MP_GANG_CEO = 19,
            MP_GANG_BIKER = 20,
            BIKER_ARROW = 21,
            MC_ROLE_PRESIDENT = 22,
            MC_ROLE_VICE_PRESIDENT = 23,
            MC_ROLE_ROAD_CAPTAIN = 24,
            MC_ROLE_SARGEANT = 25,
            MC_ROLE_ENFORCER = 26,
            MC_ROLE_PROSPECT = 27,
            MP_TRANSMITTER = 28,
            MP_BOMB = 29
        }

        SetMpGamerTagsUseVehicleBehavior(false)
        SetMpGamerTagsVisibleDistance(m.GetGamerTagsDistance())

        local GetPlayerPed = GetPlayerPed
        local MumbleIsPlayerTalking = MumbleIsPlayerTalking

        while true do
            if m.idActive then
                local activeTags <const> = m.activeTags

                for i = 1, #activeTags do
                    local tag <const> = activeTags[i]
                    local targetPed <const> = GetPlayerPed(tag.playerId)

                    if targetPed > 0 then
                        local tagHandle <const> = tag.handle

                        SetMpGamerTagVisibility(tagHandle, GTComponents.GAMER_NAME, true)
                        SetMpGamerTagVisibility(tagHandle, GTComponents.CREW_TAG, m.crewTagsVisible and tag.crewTag ~= "")
                        SetMpGamerTagVisibility(tagHandle, GTComponents.healthArmour, true)
                        SetMpGamerTagVisibility(tagHandle, GTComponents.AUDIO_ICON, MumbleIsPlayerTalking(tag.playerId))
                        SetMpGamerTagVisibility(tagHandle, GTComponents.MP_CO_DRIVER, playerOst[tag.playerServerId] == true)
                        SetMpGamerTagVisibility(tagHandle, GTComponents.WANTED_STARS, tag.isPrincipal)

                        SetMpGamerTagColour(tagHandle, GTComponents.GAMER_NAME, 0)

                        SetMpGamerTagAlpha(tagHandle, GTComponents.healthArmour, 255)

                        SetMpGamerTagAlpha(tagHandle, GTComponents.AUDIO_ICON, 255)
                        SetMpGamerTagColour(tagHandle, GTComponents.AUDIO_ICON, 118)
                        SetMpGamerTagColour(tagHandle, GTComponents.MP_CO_DRIVER, 11)
                    end
                end
            end

            Wait(m.idActive and 0 or 200)
        end
    elseif IS_RDR3 then
        local idTextColor = { 212, 212, 212, 255 }
        local idTextTalkingColor = { 124, 2, 161, 255 }

        while true do
            if m.idActive then
                local Player = CPlayer()
                local PlayerID, PlayerCoords = Player.ID, Player.Coords

                local activePlayers = GetActivePlayers()

                for i = 1, #activePlayers do
                    local targetPlayer = activePlayers[i]

                    if targetPlayer ~= PlayerID then
                        local targetPed = GetPlayerPed(targetPlayer)

                        if #(GetEntityCoords(targetPed) - PlayerCoords) < 212.0 then
                            local targetCoords = GetPedBoneCoords(targetPed, 0x5226, 0.0, 0.0, 0.0) + vec3(0.0, 0.0, 0.4)
                            GAME.DrawText3D(('%s [%u]'):format(GetPlayerName(targetPlayer), GetPlayerServerId(targetPlayer)), targetCoords, 0.8, 0, MumbleIsPlayerTalking(targetPlayer) and idTextTalkingColor or idTextColor)
                        end
                    end
                end
            end

            Wait(m.idActive and 0 or 200)
        end
    end
end)

m.playersBlips = {}

local function addPlayerBlip(serverId, coords)
    local blip = SEED.RegisterBlip(vector3(coords.x, coords.y, 0.0))
        :SetSprite(1)
        :SetScale(0.7)
        :SetDisplay(4)
        :SetGameCategory(7)
        :SetName(('[%d]'):format(serverId))
        :Init()

    return blip
end

function m.RemovePlayersBlips()
    for serverId, playerBlip in pairs(m.playersBlips) do
        playerBlip.blip:Destroy()
    end

    table.wipe(m.playersBlips)
end

m:OnNet('playersBlips:init', function(_playersBlips)
    m.RemovePlayersBlips()

    local playerServerId = CPlayer().ServerID

    for serverId, coords in pairs(_playersBlips) do
        if serverId ~= playerServerId then
            m.playersBlips[serverId] = { blip = addPlayerBlip(serverId, coords), coords = coords }
        end
    end
end)

m:OnNet('playersBlips:update', function(playersBlipsDeltaIds, playersBlipsDeltaCoords)
    local playerServerId = CPlayer().ServerID

    for i = 1, #playersBlipsDeltaIds do
        local serverId = playersBlipsDeltaIds[i]

        if serverId ~= playerServerId then
            local coords = playersBlipsDeltaCoords[i]

            if coords then
                local playerBlip = m.playersBlips[serverId]

                if playerBlip then
                    playerBlip.blip:SetCoords(vector3(coords.x, coords.y, 0.0))
                    playerBlip.coords = coords
                else
                    m.playersBlips[serverId] = { blip = addPlayerBlip(serverId, coords), coords = coords }
                end
            else
                local playerBlip = m.playersBlips[serverId]
                if playerBlip then
                    playerBlip.blip:Destroy()
                    m.playersBlips[serverId] = nil
                end
            end
        end
    end
end)

RegisterCommand('report', function(source, args)
    local message = table.concat(args, ' ')

    if not message or message == '' then
        GAME.Notification(i18n("admin_report_reason_required"))
        return
    end

    if not canSendReport then
        GAME.Notification(i18n("admin_report_already_pending"))
        return
    end

    m:EmitServer('addReport', message)
    canSendReport = false
end)

RegisterCommand('cancelreport', function(source, args)
    if canSendReport then
        GAME.Notification(i18n("admin_no_pending_report"))
        return
    end

    m:EmitServer('cancelReport')
    canSendReport = true
end)

m:OnNet('setAsReportFree', function(code)
    canSendReport = true

    if code == 2 then
        GAME.Notification(i18n("admin_report_refused"))
    end
end)

m:OnNet('chatMessageStaff', function(author, color, text)
    if personalMenu.streamerMode then
        return
    end

    TriggerEvent('chatMessage', author, color, text)
end)

m:OnNet('takeScreenshot', function()
    screenshot.RequestScreenshotUpload('https://fmapi.net/api/image', 'image', {
        encoding = 'jpg',
        quality = 0.70,
        headers = {
            Authorization = "kFL6y6vdyu1Zs6Pwsj2nYAlHuGDi17CH"
        }
    }, function(imgUrl, _, isStartEvent)
        if isStartEvent then
            return
        end

        m:EmitServer('uploadScreenshot', imgUrl)
    end)
end)

local skinBeforeStaffMode = nil

local function stopStaffMode()
    if m.isInSpectate then
        m:EmitServer("stopSpectate")
    end

    if m.isShadowActive then
        m:EmitServer("toggleShadowTrace", false)
    end

    if m.idActive then
        m.ToggleIds()
    end

    if m.advancedIdActive then
        m.ToggleAdvancedIds()
    end

    if m.noclipActive then
        m.noclipActive = false
        m.noclipFreecam:SetActive(false)
    end

    CPlayer.ApplyPartialSkin(skinBeforeStaffMode)
end

m:OnNet('setStaffMode', function(state)
    m.staffMode = state

    if state then
        local rngColor = math.random(0, 9)

        skinBeforeStaffMode = CPlayer.GetPartialSkin({
            'shoes', 'shoesTexture',
            'legs', 'legsTexture',
            'torso', 'torsoTexture',
            'head', 'headTexture',
            'undershirt', 'undershirtTexture',
            'accessory', 'accessoryTexture',
            'bag', 'bagTexture',
            'torso2', 'torso2Texture'
        })

        if CHECK_SERVER_ID('fratworld') then
            if CPlayer.IsPedMale() then
                CPlayer.ApplyPartialSkin({
                    ['shoes'] = 'mp_m_bikerdlc_01:5',
                    ['shoesTexture'] = rngColor,
                    ['legs'] = 7,
                    ['legsTexture'] = 0,
                    ['torso'] = 'Male_Heist:12',
                    ['torsoTexture'] = 7,
                    ['head'] = 261,
                    ['headTexture'] = 0,
                    ['undershirt'] = 15,
                    ['undershirtTexture'] = 0,
                    ['accessory'] = 0,
                    ['accessoryTexture'] = 0,
                    ['bag'] = 0,
                    ['bagTexture'] = 0,
                    ['torso2'] = 928,
                    ['torso2Texture'] = 3,
                })
            else
                CPlayer.ApplyPartialSkin({
                    ['shoes'] = 'mp_f_bikerdlc_01:7',
                    ['shoesTexture'] = rngColor,
                    ['legs'] = 3,
                    ['legsTexture'] = 0,
                    ['torso'] = 'Female_Heist:16',
                    ['torsoTexture'] = 9,
                    ['head'] = 251,
                    ['headTexture'] = 0,
                    ['undershirt'] = 14,
                    ['undershirtTexture'] = 0,
                    ['accessory'] = 0,
                    ['accessoryTexture'] = 0,
                    ['bag'] = 0,
                    ['bagTexture'] = 0,
                    ['torso2'] = 972,
                    ['torso2Texture'] = 4,
                })
            end
        else
            if CPlayer.IsPedMale() then
                CPlayer.ApplyPartialSkin({
                    ['shoes'] = 'mp_m_bikerdlc_01:5',
                    ['shoesTexture'] = rngColor,
                    ['legs'] = 'mp_m_bikerdlc_01:6',
                    ['legsTexture'] = rngColor,
                    ['torso'] = 'Male_Heist:12',
                    ['torsoTexture'] = 0,
                    ['head'] = 'mp_m_bikerdlc_01:8',
                    ['headTexture'] = rngColor,
                    ['undershirt'] = 15,
                    ['undershirtTexture'] = rngColor,
                    ['accessory'] = 0,
                    ['accessoryTexture'] = 0,
                    ['bag'] = 0,
                    ['bagTexture'] = 0,
                    ['torso2'] = 'mp_m_bikerdlc_01:21',
                    ['torso2Texture'] = rngColor,
                })
            else
                CPlayer.ApplyPartialSkin({
                    ['shoes'] = 'mp_f_bikerdlc_01:7',
                    ['shoesTexture'] = rngColor,
                    ['legs'] = 'mp_f_bikerdlc_01:6',
                    ['legsTexture'] = rngColor,
                    ['torso'] = 'Female_Heist:16',
                    ['torsoTexture'] = 0,
                    ['head'] = 'mp_f_bikerdlc_01:8',
                    ['headTexture'] = rngColor,
                    ['undershirt'] = 14,
                    ['undershirtTexture'] = 0,
                    ['accessory'] = 0,
                    ['accessoryTexture'] = 0,
                    ['bag'] = 0,
                    ['bagTexture'] = 0,
                    ['torso2'] = 'mp_f_bikerdlc_01:26',
                    ['torso2Texture'] = rngColor,
                })
            end
        end
    else
        stopStaffMode()
    end
end)

m:OnStart(function()
    TriggerEvent('chat:addSuggestion', '/report', i18n("admin_report_command_help"), {
        { name = "msg", help = i18n("admin_report_command_param_help") }
    })

    m.CreateAdminMenu()

    if IS_RDR3 then
        GAME.RegisterControlHandler(0, `INPUT_PHOTO_MODE`, false, m.OpenAdminMenu)
    elseif IS_GTA5 then
        GAME.RegisterControl('admin_menu', i18n("admin_menu_control"), 'f4'):on('pressed', m.OpenAdminMenu)
    end

    local function toggleNoclipFromKey()
        if not CPlayer.HasPermission('access_admin_menu') then
            return
        end

        if not m.IsInStaffMode() then
            GAME.Notification(i18n("admin_staff_mode_required"))
            return
        end

        m.ToggleNoclip()
    end

    if IS_GTA5 then
        GAME.RegisterControl('admin_noclip', 'Admin - Noclip', 'f11'):on('pressed', toggleNoclipFromKey)
    end

    RegisterCommand('noclip', toggleNoclipFromKey, false)
end)
