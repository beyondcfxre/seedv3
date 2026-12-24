--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("contracts-gta5")

local ui = Modules.Get("ui")
local pauseMenu = Modules.Get("pausemenu")
local admin = Modules.Get("admin")

local activeContract = false

local isMarker = false

local mutedIds = {}
local watching = false

local HISTORY_SIZE <const> = 30
local KEPT_RECENT <const> = 10
local PROMPT_DELAY <const> = 15000

local history, stats
local nextPrompts = {}

local function setActiveContract(contract, marker)
    activeContract, isMarker = contract, marker == true

    if contract then
        if not contract.accepting then
            SetNewWaypoint(contract.x, contract.y)
        end

        SEED.MissionText(contract.objective, contract.remaining or 60000, contract.steps or nil, 1)
    else
        SetWaypointOff()

        SEED.ClearMissionText()
    end

    ui.SendHud({ action = "pauseContracts_setActive", active = activeContract })
end

local function fillFromSettings(contract)
    local from = contract.settings
    local cfg = Modules.Get(from.id):CFG()

    if from.list then
        for _, entry in ipairs(cfg[from.list]) do
            if entry[from.key] == from.value then
                cfg = entry
                break
            end
        end
    end

    contract.name = cfg[from.nameField or "ContractName"]
    contract.description = cfg.ContractDescription
    contract.rating = cfg.ContractRating
    contract.image = cfg.ContractImage ~= "" and cfg.ContractImage or false
end

local function fillContracts(contracts)
    local listedByGroup = {}

    for _, contract in ipairs(contracts) do
        if contract.listed then
            fillFromSettings(contract)

            listedByGroup[contract.group] = contract
        end
    end

    for _, contract in ipairs(contracts) do
        if not contract.listed then
            contract.listed = false

            for key, value in pairs(listedByGroup[contract.group]) do
                if contract[key] == nil then
                    contract[key] = value
                end
            end
        end
    end

    return contracts
end

local function sendContracts(data)
    ui.SendHud({ action = "pauseContracts_setContracts", contracts = fillContracts(data.contracts), crewAvailable = data.crewAvailable })
end

local function loadHistory()
    if history then
        return
    end

    local savedHistory = GetResourceKvpString(CPlayer.GetCharacterExclusiveKvpKey("contracts:history"))
    local savedStats = GetResourceKvpString(CPlayer.GetCharacterExclusiveKvpKey("contracts:stats"))
    history = savedHistory and json.decode(savedHistory) or {}
    stats = savedStats and json.decode(savedStats) or {}
end

local function sendHistory()
    loadHistory()

    ui.SendHud({ action = "pauseContracts_setHistory", history = history, stats = stats })
end

local function isWorthLess(entry, other)
    if entry.outcome ~= other.outcome then
        return entry.outcome == "failed"
    end

    if entry.reward ~= other.reward then
        return entry.reward < other.reward
    end

    return entry.at < other.at
end

local function dropLeastWorth()
    local dropIndex

    for i = KEPT_RECENT + 1, #history do
        if not dropIndex or isWorthLess(history[i], history[dropIndex]) then
            dropIndex = i
        end
    end

    table.remove(history, dropIndex)
end

local function addHistory(entry)
    loadHistory()

    table.insert(history, 1, entry)

    if #history > HISTORY_SIZE then
        dropLeastWorth()
    end

    stats[entry.outcome] = (stats[entry.outcome] or 0) + 1
    stats.earned = (stats.earned or 0) + entry.reward
    stats.time = (stats.time or 0) + entry.duration

    if entry.reward > 0 and entry.reward > (stats.best and stats.best.reward or 0) then
        stats.best = entry
    end

    SetResourceKvp(CPlayer.GetCharacterExclusiveKvpKey("contracts:history"), json.encode(history))
    SetResourceKvp(CPlayer.GetCharacterExclusiveKvpKey("contracts:stats"), json.encode(stats))

    sendHistory()
end

function m.Open(id)
    ui.SendHud({ action = "pauseContracts_open", id = id })
    ui.SendHud({ action = "pauseMenu_setPage", page = "map" })

    pauseMenu.ToggleMenu(true)
end

function m.IsMuted(id)
    return mutedIds[id] == true
end

function m.HasActive()
    return activeContract ~= false
end

local UiReceivers <const> = {
    ["pauseContracts_watch"] = function(data, cb)
        local shouldWatch = data.state == true

        if shouldWatch == watching then
            return cb({})
        end

        watching = shouldWatch

        if shouldWatch and CPlayer.GetCharacterIdentifier() then
            sendHistory()
        end

        m:EmitServerCb("watch", function(contractsData)
            if contractsData then
                sendContracts(contractsData)
            end
        end, shouldWatch)

        cb({})
    end,

    ["pauseContracts_accept"] = function(data, cb)
        m:EmitServerCb("accept", function(err, marker)
            if err then
                GAME.Notification(err)
            elseif marker then
                setActiveContract(marker, true)
            end

            cb({ ok = not err })
        end, data.id)
    end,

    ["pauseContracts_cancel"] = function(_, cb)
        if isMarker then
            setActiveContract(false)
            m:EmitServer("cancelMarker")

            return cb({})
        end

        m:EmitServerCb("cancel", function(err)
            if err then
                GAME.Notification(err)
            end
        end)

        cb({})
    end,

    ["pauseContracts_route"] = function(_, cb)
        if activeContract then
            SetNewWaypoint(activeContract.x, activeContract.y)
        end

        cb({})
    end,

    ["pauseContracts_setNotify"] = function(data, cb)
        mutedIds[data.id] = not data.state or nil

        SetResourceKvp(CPlayer.GetCharacterExclusiveKvpKey("contracts:muted"), json.encode(mutedIds))
        ui.SendHud({ action = "pauseContracts_setMuted", muted = mutedIds })

        cb({})
    end
}

m:OnNet("setActive", setActiveContract)

m:OnNet("addHistory", addHistory)

m:OnNet("crewAccepted", function(id, acceptedBy, contractName, acceptedCount, minPlayers, joined)
    local message = i18n("contracts_crew_accepted", acceptedBy, contractName, acceptedCount, minPlayers)

    PlaySoundFrontend(-1, "Mission_Pass_Notify", "DLC_HEISTS_GENERAL_FRONTEND_SOUNDS", false)

    if joined then
        return GAME.Notification(message)
    end

    GAME.ChoiceNotification(i18n("contracts"), "~y~" .. contractName, message .. " " .. i18n("contracts_join_prompt"), nil, nil, function()
        m.Open(id)
    end, function()
    end, i18n("contracts_view"))
end)

m:OnNet("acceptPrompt", function(id, contractName, message)
    message = message or i18n("contracts_accept_first")

    local promptKey = id .. message
    local gameTimer = GetGameTimer()
    if gameTimer < (nextPrompts[promptKey] or 0) then
        return
    end

    nextPrompts[promptKey] = gameTimer + PROMPT_DELAY

    GAME.ChoiceNotification(i18n("contracts"), "~y~" .. contractName, message, nil, nil, function()
        m.Open(id)
    end, function()
    end, i18n("contracts_view"))
end)

m:OnNet("setContracts", function(contractsData)
    if watching then
        sendContracts(contractsData)
    end
end)

m:OnNet("setContractGroup", function(group, data)
    if watching then
        ui.SendHud({ action = "pauseContracts_setGroup", group = group, contracts = fillContracts(data.contracts), crewAvailable = data.crewAvailable })
    end
end)

SEED.On("playerSpawned", function(_, firstSpawn)
    if not firstSpawn then
        return
    end

    local savedMutedIds = GetResourceKvpString(CPlayer.GetCharacterExclusiveKvpKey("contracts:muted"))
    mutedIds = savedMutedIds and json.decode(savedMutedIds) or {}

    ui.SendHud({ action = "pauseContracts_setMuted", muted = mutedIds })
end)

local function getZoneName(coords)
    local zone <const> = GetNameOfZone(coords.x, coords.y, coords.z)

    return zone == "OCEANA" and GAME.GetStreetLabelAtCoord(coords.xyz) or GAME.GetLabelText(zone)
end

local function getEntryLabel(entry)
    local zone <const> = entry.coords and getZoneName(entry.coords)

    if zone and zone ~= "" and entry.label:find("%(%-?[%d.]+, %-?[%d.]+%)$") then
        return i18n("contracts_admin_bank_label", zone)
    end

    return entry.label
end

local function resetContract(id, spotId, doneMessage, onDone)
    m:EmitServerCb("reset", function(success)
        GAME.Notification(success and i18n(doneMessage) or i18nU("not_enough_perms"))

        if success and onDone then
            onDone()
        end
    end, id, spotId)
end

local function getStateLabel(state)
    if state.running then
        return i18n("contracts_admin_state_running")
    end

    if state.reserved then
        return i18n("contracts_admin_state_reserved")
    end

    if state.cooldown then
        return i18n("contracts_admin_state_cooldown", math.ceil(state.cooldown / 60000))
    end

    return i18n("contracts_admin_state_available")
end

local function getSpotsSummary(spots)
    local running, cooling = 0, 0

    for _, spot in ipairs(spots) do
        if spot.state.running then
            running = running + 1
        elseif spot.state.cooldown then
            cooling = cooling + 1
        end
    end

    return i18n("contracts_admin_spots_summary", running, cooling)
end

admin:On("adminMenuCreated", function()
    local resetMenu = SEED.Classes.xMenu("admin_contracts_reset_menu", i18n("contracts_admin_reset_menu"), i18n("available_actions"))
    local spotsMenu = SEED.Classes.xMenu("admin_contracts_reset_spots_menu", i18n("contracts_admin_reset_menu"), i18n("available_actions"))

    local spotsEntry

    resetMenu:SetSearchable(true, i18n("contracts_admin_reset_search"))
    spotsMenu:SetSearchable(true, i18n("contracts_admin_reset_search"))

    spotsMenu:on("beforeOpening", function()
        local entry <const> = spotsEntry

        for _, spot in ipairs(entry.spots) do
            spot.label = GAME.GetStreetLabelAtCoord(spot.coords.xyz) .. " - " .. getZoneName(spot.coords)
        end

        table.sort(entry.spots, function(a, b)
            return a.label < b.label
        end)

        spotsMenu:Reset()

        local spotItems <const> = {}

        spotsMenu:AddButton(i18n("contracts_admin_reset_all")):SetIcon("timer"):on("buttonPress", function()
            resetContract(entry.id, nil, "contracts_admin_reset_done", function()
                for i, spot in ipairs(entry.spots) do
                    spot.state = {}

                    spotItems[i]:SetRightText(getStateLabel(spot.state))
                end
            end)
        end)

        spotsMenu:AddSeparator()

        for i, spot in ipairs(entry.spots) do
            local item <const> = spotsMenu:AddButton(spot.label):SetIcon("timer"):SetRightText(getStateLabel(spot.state))

            spotItems[i] = item

            item:on("buttonPress", function()
                resetContract(entry.id, spot.id, "contracts_admin_reset_done", function()
                    spot.state = {}

                    item:SetRightText(getStateLabel(spot.state))
                end)
            end)
        end

        spotsMenu:Refresh()
    end)

    admin.adminServerManagementMenu
        :AddButton(i18n("contracts_admin_reset_menu"))
        :SetRightText("➤")
        :SetIcon("timer")
        :on("buttonPress", function()
            if not CPlayer.HasPermission("manage_players_cooldowns") then
                GAME.Notification(i18nU("not_enough_perms"))
                return
            end

            admin.adminServerManagementMenu:SwitchTo(resetMenu)
        end)

    resetMenu:on("beforeOpening", function()
        local p = promise.new()

        m:EmitServerCb("getResettable", function(entries)
            p:resolve(entries)
        end)

        local entries = Citizen.Await(p)

        for _, entry in ipairs(entries) do
            entry.label = getEntryLabel(entry)
        end

        table.sort(entries, function(a, b)
            return a.label < b.label
        end)

        resetMenu:Reset()

        local entryItems <const> = {}

        local function showState(i)
            local entry <const>, item <const> = entries[i], entryItems[i]

            if entry.spots then
                item:SetDescription(getSpotsSummary(entry.spots))
            else
                item:SetRightText(getStateLabel(entry.state))
            end
        end

        resetMenu:AddButton(i18n("contracts_admin_reset_all")):SetIcon("timer"):on("buttonPress", function()
            resetContract(nil, nil, "contracts_admin_reset_all_done", function()
                for i, entry in ipairs(entries) do
                    entry.state = {}

                    for _, spot in ipairs(entry.spots or {}) do
                        spot.state = {}
                    end

                    showState(i)
                end
            end)
        end)

        resetMenu:AddSeparator()

        for i, entry in ipairs(entries) do
            local item <const> = resetMenu:AddButton(entry.label):SetIcon("timer")

            entryItems[i] = item

            showState(i)

            if entry.spots then
                item:SetRightText("➤"):on("buttonPress", function()
                    spotsEntry = entry
                    resetMenu:SwitchTo(spotsMenu)
                end)
            else
                item:on("buttonPress", function()
                    resetContract(entry.id, nil, "contracts_admin_reset_done", function()
                        entry.state = {}

                        showState(i)
                    end)
                end)
            end
        end

        resetMenu:Refresh()
    end)
end)

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        local receiver <const> = UiReceivers[data.action]
        if receiver then
            receiver(data, cb)
        end
    end)
end)
