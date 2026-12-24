local m = iAm('aircraft-radar-gta5')

local CFG = m:CFG()

local ui = Modules.Get('ui')

local HOTKEYS <const> = {
    ToggleRadar = { 'keyboard', 'F5' },
    SetImmatriculation = { 'keyboard', 'SEMICOLON' },
}

local hasRadarOn = false

local function isAuthorizedModel(model)
    for _, name in ipairs(CFG.AuthorizedModels or {}) do
        if model == GetHashKey(name) then
            return true
        end
    end

    return false
end

ui:On('ready', function()
    local function showRadar(show)
        hasRadarOn = show
        m:EmitServer('aircraft-radar:toggle', show)
        if show then
            ui.vueUi:SendMessage({
                action = "sonar_setInterfaceData",
                interfaceId = 'sonar',
                name = 'Sonar',
                data = {
                    visible = true,
                },
                settings = {
                    range = CFG.DetectionRange,
                    timeForFullSweep = CFG.SweepTotalTime,
                },
            })
        else
            ui.vueUi:SendMessage({
                action = "sonar_setInterfaceData",
                interfaceId = 'sonar',
                name = 'Sonar',
                data = {
                    visible = false,
                }
            })
        end
    end

    m:OnNet("aircraft-radar:updateData", function(aircraftData)
        ui.vueUi:SendMessage({
            action = "sonar_setInterfaceData",
            interfaceId = 'sonar',
            name = 'Sonar',
            data = {
                aircrafts = aircraftData,
            }
        })
    end)

    local function toggleRadar()
        local veh = GetVehiclePedIsIn(PlayerPedId(), false)
        if not veh or veh == 0 then return end

        if not isAuthorizedModel(GetEntityModel(veh)) then return end

        if hasRadarOn then
            hasRadarOn = false
            return
        end

        showRadar(true)

        local playerPosition = { x = 0.0, y = 0.0, z = 0.0, heading = 0.0 }
        local positionMessage = {
            action = "sonar_setInterfaceData",
            interfaceId = 'sonar',
            name = 'Sonar',
            data = {
                playerPosition = playerPosition,
            }
        }

        while GetVehiclePedIsIn(PlayerPedId(), false) == veh and hasRadarOn do
            local pos = GetEntityCoords(PlayerPedId())
            local heading = GetEntityHeading(PlayerPedId())
            local camHeading = GetGameplayCamRelativeHeading()

            local headingAdjusted = heading + camHeading
            playerPosition.x, playerPosition.y, playerPosition.z, playerPosition.heading = pos.x, pos.y, pos.z, headingAdjusted
            ui.vueUi:SendMessage(positionMessage)

            Wait(0)
        end

        showRadar(false)
    end
    GAME.RegisterControl('aircraftradar', 'Radar aérien', HOTKEYS.ToggleRadar):on('pressed', toggleRadar)

    local function setImmat()
        local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
        if not vehicle or vehicle == 0 then return end

        local model = GetEntityModel(vehicle)
        local isAuthorizedClass = IsThisModelAPlane(model) or IsThisModelAHeli(model)
        if not isAuthorizedClass then return end

        local immatriculationBox = SEED.Classes.InputBox("Immatriculation", { type = "text" })
        immatriculationBox:on("confirmed", function(immatriculation)
            immatriculationBox:Close()

            if immatriculation then
                if type(immatriculation) ~= 'string' or not immatriculation:match('^%w%w%w%w$') then
                    GAME.Notification("~r~Immatriculation invalide. Elle doit contenir 4 caractères alphanumériques.")
                    return
                end
                m:EmitServer('aircraft-radar:setImmatriculation', immatriculation)
            end
        end)
    end
    GAME.RegisterControl('aircraftimmat', 'Definir identifiant appareil', HOTKEYS.SetImmatriculation):on('pressed', setImmat)
end)
