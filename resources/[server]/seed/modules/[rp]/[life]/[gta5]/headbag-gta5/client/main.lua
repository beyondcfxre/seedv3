local m = iAm("headbag-gta5")
local CFG = m:CFG()

local target <const> = Modules.Get("target")

local environment = Modules.Get('environment')

local inventory = Modules.Get('inventory')

local ui = Modules.Get('ui')

local TOGGLE_DICT <const> = 'mp_ped_interaction'
local TOGGLE_ANIM <const> = 'kisses_guy_a'
local TOGGLE_ANIM_DURATION <const> = 1200

local frame = nil

SEED.On('nui:ready', function()
    frame = SEED.AddFrame("headbag-gta5", ("%s/web/index.html"):format(m:GetCfxNuiPath()), false)
    frame:Show()
end)

local function toggleHeadbag(targetServerId)
    local playerPed = CPlayer().Ped

    local freeAnimDict = GAME.RequestAnimDict(TOGGLE_DICT)
    TaskPlayAnim(playerPed, TOGGLE_DICT, TOGGLE_ANIM, 8.0, -8.0, -1, rageE.AF.UPPERBODY | rageE.AF.SECONDARY)
    freeAnimDict()

    Wait(TOGGLE_ANIM_DURATION)
    StopAnimTask(playerPed, TOGGLE_DICT, TOGGLE_ANIM, 1.0)

    m:EmitServer("toggleHeadbag", targetServerId)
end

m:OnStart(function()
    inventory.RegisterHandContext('headbag', function()
        return {
            label = 'Mettre le sac',
            distance = 2.0,
            canTarget = function(_, serverId)
                return not Player(serverId).state.headbag
            end,
            onInteract = function(serverId)
                if environment.IsInSafezone() then
                    GAME.Notification('~r~Action impossible~s~ : Vous ne pouvez pas effectuer cette action dans une SafeZone !')
                    return false
                end

                toggleHeadbag(serverId)

                return true
            end
        }
    end)
end)

target.Player({ distance = 2.5 })
    :AddOption("Retirer le sac de la tête", "ghost")
    :ShowWhen(function(ctx)
        return Player(GetPlayerServerId(NetworkGetPlayerIndexFromPed(ctx.entity))).state.headbag == true
    end)
    :on("select", function(ctx)
        toggleHeadbag(GetPlayerServerId(NetworkGetPlayerIndexFromPed(ctx.entity)))
    end)

local baggedPeds = {}

local function setHeadBag(ped, state)
    if baggedPeds[ped] then
        return
    end

    baggedPeds[ped] = true

    if ped == CPlayer().Ped then
        ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)
        frame:SendMessage({
            type = "show",
            value = true,
        })
    end

    local pos = GetEntityCoords(ped)
    local bag = GAME.SpawnObject(CFG.propModel, pos, false, false, false)
    if not bag or not DoesEntityExist(bag) then
        baggedPeds[ped] = nil
        return
    end

    AttachEntityToEntity(bag, ped, GetPedBoneIndex(ped, 12844), 0.0, 0.0, 0.0, 180.0, 270.0, 0.0, true, true, false, true, 0, true)

    local lastStateCheck = 0

    while ped == CPlayer().Ped or DoesEntityExist(ped) do
        if GetGameTimer() > lastStateCheck + 500 then
            lastStateCheck = GetGameTimer()

            if not state.headbag then
                break
            end
        end

        if CFG.shouldHideHead then
            SetPedResetFlag(ped, 166, true)
        end
        Wait(0)
    end

    if ped == CPlayer().Ped then
        ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)
        frame:SendMessage({
            type = "show",
            value = false,
        })
    end

    if DoesEntityExist(bag) then
        GAME.DeleteEntity(bag)
    end

    baggedPeds[ped] = nil
end

AddStateBagChangeHandler("headbag", nil, function(bagName, key, value, _, replicated)
    if value ~= true then return end

    Wait(0)

    local playerServerId = GAME.GetPlayerServerIdFromStateBagName(bagName)
    if playerServerId == 0 then return end

    local player = GetPlayerFromServerId(playerServerId)
    if player == -1 then return end

    local playerPed = GetPlayerPed(player)
    if not DoesEntityExist(playerPed) then return end

    setHeadBag(playerPed, Player(playerServerId).state)
end)

m:OnNet("printConsole", function(sourceServerId, isPuttingOn)
    local actionText = isPuttingOn and "mis un sac sur la tête" or "retirer le sac de la tête"
    print(("L'id %s vous a %s !"):format(sourceServerId, actionText))
end)

SEED.On('playerSpawned', function(spawn, firstSpawn)
    if not firstSpawn then
        return
    end

    while not frame or not ui.ready do
        Wait(0)
    end

    if LocalPlayer.state.headbag then
        setHeadBag(CPlayer().Ped, LocalPlayer.state)
    end
end)
