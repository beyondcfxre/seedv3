--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm("illegal-market-gta5")

local CFG <const> = m:CFG()

local inventory <const> = Modules.Get("inventory")

local target <const> = Modules.Get("target")

local worldEditorMod <const> = Modules.Get('world-editor')

local phone <const> = Modules.Get("phone-gta5")

local netEvents <const> = Modules.Get("net-event")

local IDENTIFIER <const> = "illegal-market-gta5"

local products = {}
local activeOrder = nil
local activeCart = {}

local function getActiveOrdersData()
    if not activeOrder then
        return {}
    end

    local elapsed = GetGameTimer() - activeOrder.createdAt
    return {
        {
            id = activeOrder.id,
            items = activeOrder.items,
            processingDelay = math.max(0, activeOrder.processingDelay - elapsed),
            droneDelay = math.max(0, activeOrder.droneDelay - elapsed),
            dropZoneCoords = activeOrder.dropZoneCoords
        }
    }
end
local function initApp()
    phone.AddCustomApp({
        identifier = IDENTIFIER,
        name = "Dark Market",
        description = "Marché clandestin de drogues et paquets illicites",
        defaultApp = true,
        keepOpen = true,
        icon = "https://i.ibb.co/fVnRZYtB/camel-ios-icon.png",
    })
end

if phone then
    m:Thread(initApp)
end

local VENDORS = {
    "GazMaster_V3",
    "SilentFartz_OG",
    "BoomBox_FZ",
    "Fr4gr4nc3_Corp",
    "VaultDweller_99",
    "Anon_Dealer",
    "DarkShift_X",
    "ShadowMule_7",
}

local btcRate = math.random(58000, 63000)
local function enrichProduct(p)
    p.btc = string.format("%.7f", p.price / btcRate)
    p.rating = math.floor(math.random(30, 50)) / 10
    p.votes = math.random(10, 400)
    p.vendor = VENDORS[math.random(#VENDORS)]
end

function m.OnProductLoaded(product)
    local data = {
        _id = product.id,
        id = product.itemId,
        name = product.name,
        weight = product.weight,
        price = product.price,
        description = product.description,
        preset = product.preset,
        chemistIndex = product.chemistIndex,
    }

    enrichProduct(data)

    products[product.id] = data

    if phone then
        phone.SendCustomAppMessage(IDENTIFIER, { type = "productAdded", id = product.id, product = data })
    end
end

function m.OnProductRemoved(id)
    products[id] = nil

    if phone then
        phone.SendCustomAppMessage(IDENTIFIER, { type = "productRemoved", id = id })
    end
end

RegisterNuiCallback("illegal-market-gta5:fetchProducts", function(_, cb)
    m:EmitServerCb("getCashAmount", function(cashAmount)
        cb({
            products = products,
            maxWeight = CFG.MaxOrderWeight,
            btcBalance = string.format("%.4f", cashAmount / btcRate),
            orders = getActiveOrdersData(),
            cart = activeCart
        })
    end)
end)

local droneRendering = false
local subscribedZone = nil
local droneEntity = 0
local packageEntity = 0
local packageTarget = nil
local dropped = false
local droneStart = nil

local function getDeliveryInventoryId()
    return ("illegal_market_delivery_%s"):format(GetPlayerServerId(PlayerId()))
end

local function removePackageTarget()
    if packageTarget then
        packageTarget:Destroy()
    end

    packageTarget = nil
end

function m.OnDropZoneEntered(zone)
    subscribedZone = zone
end

function m.OnDropZoneExited()
    subscribedZone = nil
    droneRendering = false
    inventory.CloseInventory(getDeliveryInventoryId())
end

function m.OnDropZoneDestroyed(zone)
    if subscribedZone == zone then
        subscribedZone = nil
        droneRendering = false
    end
end

local function interpolateDronePosition(startPos, elapsed, now)
    local zone <const> = subscribedZone

    local visibleElapsed = elapsed - CFG.Drone.approachDuration
    if visibleElapsed < CFG.Drone.visibleApproachDuration then
        local t = visibleElapsed / CFG.Drone.visibleApproachDuration
        local atX = startPos.x + (zone.coords.x - startPos.x) * t
        local atY = startPos.y + (zone.coords.y - startPos.y) * t
        local atZ = startPos.z + math.sin(now / CFG.Drone.hoverFrequency) * CFG.Drone.hoverAmplitude
        SetEntityCoords(droneEntity, atX, atY, atZ, false, false, false, false)
    elseif visibleElapsed < CFG.Drone.visibleApproachDuration + CFG.Drone.hoverDuration then
        if not dropped then
            dropped = true

            DetachEntity(packageEntity, false, true)
            ActivatePhysics(packageEntity)
        end

        local atZ = startPos.z + math.sin(now / CFG.Drone.hoverFrequency) * CFG.Drone.hoverAmplitude
        SetEntityCoords(droneEntity, zone.coords.x, zone.coords.y, atZ, false, false, false, false)
    else
        local t = math.min((visibleElapsed - CFG.Drone.visibleApproachDuration - CFG.Drone.hoverDuration) / CFG.Drone.visibleApproachDuration, 1.0)
        local atX = zone.coords.x + (startPos.x - zone.coords.x) * t
        local atY = zone.coords.y + (startPos.y - zone.coords.y) * t
        local atZ = startPos.z + math.sin(now / CFG.Drone.hoverFrequency) * CFG.Drone.hoverAmplitude
        SetEntityCoords(droneEntity, atX, atY, atZ, false, false, false, false)

        if t >= 1.0 then
            if droneEntity and DoesEntityExist(droneEntity) then
                DeleteObject(droneEntity)
            end

            droneEntity = 0
        end
    end
end

local function openPackageInventory()
    if not packageEntity or not DoesEntityExist(packageEntity) then return end

    local Player = CPlayer()
    if #(Player.Coords - GetEntityCoords(packageEntity)) > CFG.ClaimAnim.radius then return end
    if IsEntityPlayingAnim(Player.Ped, CFG.ClaimAnim.dict, CFG.ClaimAnim.clip, 3) then return end

    local freeDict = GAME.RequestAnimDict(CFG.ClaimAnim.dict)
    TaskPlayAnim(Player.Ped, CFG.ClaimAnim.dict, CFG.ClaimAnim.clip, 8.0, -8.0, -1, 0, 0, false, false, false)
    freeDict()

    local timeout = GetGameTimer() + CFG.ClaimAnim.timeout
    while IsEntityPlayingAnim(Player.Ped, CFG.ClaimAnim.dict, CFG.ClaimAnim.clip, 3) and GetGameTimer() < timeout do
        Wait(0)
    end

    ClearPedTasks(Player.Ped)

    inventory.OpenInventory({
        target = {
            id = getDeliveryInventoryId(),
            name = "Colis de livraison"
        },
        hooks = {
            ["removeTargetItem"] = function(data, cb)
                m:EmitServer("getOrderInventoryItem", data.name, data.amount, data.uniqueId, data.toSlot, data.fromSlot)
                cb()
            end,
            ["closed"] = function()
                m:EmitServer("closeOrderInventory")
            end
        }
    })
end

local function addPackageTarget()
    if packageTarget or not packageEntity or not DoesEntityExist(packageEntity) then return end

    packageTarget = target.Entity(packageEntity, { distance = CFG.ClaimAnim.radius, mode = 'prompt' })
    packageTarget:AddOption("Ouvrir le colis", "package-open"):on('select', function()
        m:EmitServer("claimOrder")
        openPackageInventory()
    end)
end

local function renderDrone(isOwner)
    if droneRendering then return end

    m:Thread(function()
        droneRendering = true

        local zone <const> = subscribedZone
        local startPos = zone.startPos
        local visibleStart = CFG.Drone.approachDuration
        local arrivalTime = CFG.Drone.approachDuration + CFG.Drone.visibleApproachDuration
        local totalDroneFlight = CFG.Drone.approachDuration + CFG.Drone.visibleApproachDuration * 2 + CFG.Drone.hoverDuration
        local initialElapsed = GetGameTimer() - droneStart
        local droneVisible = initialElapsed >= visibleStart and initialElapsed < totalDroneFlight
        if droneVisible then
            local freeDroneModel = GAME.RequestModel(CFG.DroneProp)
            droneEntity = CreateObject(GetHashKey(CFG.DroneProp), startPos.x, startPos.y, startPos.z, false, false, false)
            SetEntityLodDist(droneEntity, 10000.0)

            freeDroneModel()
        end

        if droneVisible and initialElapsed < arrivalTime then
            local freePackageModel = GAME.RequestModel(CFG.DeliveryProp)
            packageEntity = CreateObject(GetHashKey(CFG.DeliveryProp), startPos.x, startPos.y, startPos.z, false, false, false)
            SetEntityLodDist(packageEntity, 10000.0)
            freePackageModel()

            local off = CFG.Drone.packageOffset
            AttachEntityToEntity(packageEntity, droneEntity, 0, off.x, off.y, off.z, 0.0, 0.0, 0.0, false, false, false, false, 0, true)

            dropped = false
        elseif initialElapsed >= arrivalTime then
            local freePackageModel = GAME.RequestModel(CFG.DeliveryProp)
            packageEntity = CreateObject(GetHashKey(CFG.DeliveryProp), zone.coords.x, zone.coords.y, zone.coords.z, false, false, false)
            SetEntityLodDist(packageEntity, 10000.0)
            freePackageModel()

            dropped = true
            PlaceObjectOnGroundProperly(packageEntity)
        end

        if isOwner and dropped then
            addPackageTarget()
        end

        while droneRendering do
            local now = GetGameTimer()
            local elapsed = now - droneStart
            if droneVisible then
                if elapsed >= totalDroneFlight then
                    droneVisible = false
                    if droneEntity and DoesEntityExist(droneEntity) then
                        DeleteObject(droneEntity)
                    end

                    droneEntity = 0
                else
                    interpolateDronePosition(startPos, elapsed, now)
                end
            elseif elapsed >= visibleStart and elapsed < totalDroneFlight then
                droneVisible = true

                local freeDroneModel = GAME.RequestModel(CFG.DroneProp)
                droneEntity = CreateObject(GetHashKey(CFG.DroneProp), startPos.x, startPos.y, startPos.z, false, false, false)
                SetEntityLodDist(droneEntity, 10000.0)
                freeDroneModel()

                if not packageEntity or not DoesEntityExist(packageEntity) then
                    local freePackageModel = GAME.RequestModel(CFG.DeliveryProp)
                    packageEntity = CreateObject(GetHashKey(CFG.DeliveryProp), startPos.x, startPos.y, startPos.z, false, false, false)
                    SetEntityLodDist(packageEntity, 10000.0)
                    freePackageModel()
                    dropped = false
                end

                if not dropped then
                    local off = CFG.Drone.packageOffset
                    AttachEntityToEntity(packageEntity, droneEntity, 0, off.x, off.y, off.z, 0.0, 0.0, 0.0, false, false, false, false, 0, true)
                end
            end

            if isOwner and dropped then
                addPackageTarget()
            end

            Wait(0)
        end

        if droneEntity and DoesEntityExist(droneEntity) then
            DeleteObject(droneEntity)
        end

        if packageEntity and DoesEntityExist(packageEntity) then
            removePackageTarget()
            DeleteObject(packageEntity)
        end

        droneEntity = 0
        packageEntity = 0
        droneRendering = false
    end)
end

netEvents:OnNet("illegalMarket:droneState", function(elapsedSinceStart, ownerId)
    droneStart = GetGameTimer() - elapsedSinceStart

    renderDrone(ownerId == CPlayer().ServerID)
end)

m:OnNet("drone:dispatched", function()
    if not phone then
        return
    end

    phone.SendNotification({
        app = IDENTIFIER,
        title = "Drone en route vers le point de livraison."
    })
end)

netEvents:OnNet("illegalMarket:droneClear", function()
    inventory.CloseInventory(getDeliveryInventoryId())
    droneRendering = false
end)

m:OnNet("delivery:expired", function()
    activeOrder = nil

    if not phone then
        return
    end

    phone.SendCustomAppMessage(IDENTIFIER, { type = "orderExpired" })
    phone.SendNotification({
        app = IDENTIFIER,
        title = "J'ai annulé ta commande, trop tard loser tu vas me faire chopper par les flics"
    })
end)

netEvents:OnNet("illegalMarket:droneClaimed", function(ownerId)
    if ownerId == CPlayer().ServerID then
        activeOrder = nil
        if phone then
            phone.SendCustomAppMessage(IDENTIFIER, { type = "orderClaimed" })
        end
    end

    inventory.CloseInventory(getDeliveryInventoryId())

    if packageEntity and DoesEntityExist(packageEntity) then
        removePackageTarget()
        DeleteObject(packageEntity)
    end

    packageEntity = 0
    droneRendering = false
end)

RegisterNuiCallback("illegal-market-gta5:placeOrder", function(data, cb)
    m:EmitServerCb("placeOrder", function(res)
        if res and res.success then
            activeCart = {}
            local now = GetGameTimer()
            local processingDelay = CFG.Drone.processingDelay
            local droneDelay = processingDelay + CFG.Drone.approachDuration + CFG.Drone.visibleApproachDuration
            local orderItems = {}

            for i = 1, #data.items do
                local item = data.items[i]
                local product = products[item.id]
                if product then
                    orderItems[#orderItems + 1] = {
                        _id = product._id,
                        id = product.id,
                        name = product.name,
                        price = product.price,
                        weight = product.weight,
                        qty = item.qty
                    }
                end
            end

            activeOrder = {
                id = ("#SR-%06X"):format(math.random(0, 0xFFFFFF)),
                items = orderItems,
                processingDelay = processingDelay,
                droneDelay = droneDelay,
                createdAt = now,
                dropZoneCoords = { x = res.coords.x, y = res.coords.y }
            }

            cb({
                success = true,
                order = activeOrder,
                processingDelay = processingDelay,
                approachDuration = CFG.Drone.approachDuration,
                visibleApproachDuration = CFG.Drone.visibleApproachDuration,
                dropZoneCoords = { x = res.coords.x, y = res.coords.y },
            })
        else
            cb({
                success = false,
                error = res and res.error or "unknown"
            })
        end
    end, data.items)
end)

RegisterNuiCallback("illegal-market-gta5:syncCart", function(data, cb)
    activeCart = data.items or {}
    cb({})
end)

RegisterNuiCallback("illegal-market-gta5:setWaypoint", function(data, cb)
    SetNewWaypoint(data.x, data.y)

    cb({})
end)


local function refreshDropZones()
    local manager = worldEditorMod.GetNodeManager('illegal-market-drop-zones')
    if not manager then
        return
    end

    for _, dropZone in pairs(manager:GetAllNodes() ) do
        dropZone.netEvent.syncDistance = CFG.DropZoneRadius
    end
end

m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'DropZoneRadius') then
        refreshDropZones()
    end
end)
