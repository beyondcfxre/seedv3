--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("properties-gta5")
local CFG = m:CFG()

local ui = Modules.Get('ui')

local targetSelection = Modules.Get('target-selection')

m.Freecam = SEED.Classes.FreeCamera()

local function isInside(coords)
    local linkedToInterior = m.currentProperty.interiorCfg.linkedToInterior
    if linkedToInterior and not m.currentProperty.interiorCfg.useCustomBounds then
        local interiorIdAtCoords = GetInteriorAtCoords(coords.x, coords.y, coords.z)

        local manageCoords = m.currentProperty.interiorCfg.zones[m.PropertyZone.MANAGE]
        local interiorIdAtManage = GetInteriorAtCoords(manageCoords.x, manageCoords.y, manageCoords.z)

        return interiorIdAtCoords == interiorIdAtManage
    end

    local extent = m.Modeler.shellMinMax

    local isX = coords.x >= extent.min.x and coords.x <= extent.max.x
    local isY = coords.y >= extent.min.y and coords.y <= extent.max.y
    local isZ = coords.z >= extent.min.z and coords.z <= extent.max.z
    if isX and isY and isZ then
        return true
    end

    return false
end

local function getMinMax(shellPos, shellMin, shellMax)
    return { min = shellPos + shellMin, max = shellPos + shellMax }
end

local function sendUi(action, data)
    if not ui.vueUi then
        return
    end

    ui.vueUi:SendMessage({
        action = ('roomEditor_%s'):format(action),
        data = data
    })
end

local function sendInterfaceData(data)
    if not ui.vueUi then
        return
    end

    ui.vueUi:SendMessage({
        action = 'roomEditor_setInterfaceData',
        interfaceId = 'roomEditor',
        data = data
    })
end

local furnituresPayload = nil
local furnituresSent = false

local invalidateFurnitures = m.InvalidateFurnitures
function m.InvalidateFurnitures()
    furnituresPayload = nil
    furnituresSent = false
    invalidateFurnitures()
end

local function getFurnituresPayload()
    if furnituresPayload then
        return furnituresPayload
    end

    furnituresPayload = {}

    local furnitures = m.GetFurnitures()

    for i = 1, #furnitures do
        local category = furnitures[i]
        local items = {}

        for j = 1, #category.items do
            local item = category.items[j]
            if IsModelInCdimage(item.object) then
                items[#items + 1] = {
                    object = item.object,
                    model = item.model,
                    price = item.price,
                    label = item.label,
                    type = item.type,
                    max = item.max
                }
            end
        end

        if #items > 0 then
            furnituresPayload[#furnituresPayload + 1] = {
                category = category.category,
                items = items
            }
        end
    end

    return furnituresPayload
end

local function getCameraPayload()
    local pos = m.Freecam:GetCoords() or GetFinalRenderedCamCoord()
    local rot = m.Freecam:GetRotation() or GetFinalRenderedCamRot(2)
    local fov = m.Freecam:GetFov() or GetFinalRenderedCamFov()
    return {
        x = pos.x,
        y = pos.y,
        z = pos.z,
        pitch = rot.x,
        roll = rot.y,
        yaw = rot.z,
        fov = fov,
        aspect = GetAspectRatio(false),
    }
end

local function getEntityBounds(entity)
    if not entity or not DoesEntityExist(entity) then
        return {
            min = { x = -0.45, y = -0.45, z = -0.45 },
            max = { x = 0.45, y = 0.45, z = 0.45 },
        }
    end
    local mn, mx = GetModelDimensions(GetEntityModel(entity))
    return {
        min = { x = mn.x, y = mn.y, z = mn.z },
        max = { x = mx.x, y = mx.y, z = mx.z },
    }
end

local function clampScaleAxis(value)
    local n = tonumber(value) or 1.0
    if n < 0.25 then return 0.25 end
    if n > 2.0 then return 2.0 end
    return n + 0.0
end

local function CamThread()
    m:Thread(function()
        while m.Modeler.IsFreecamMode and not m.Modeler.IsRmbFlyMode do
            local leave = IsDisabledControlJustPressed(0, rageE.Controls.INPUT_FRONTEND_PAUSE_ALTERNATE)
                or IsDisabledControlJustPressed(0, rageE.Controls.INPUT_LOOK_BEHIND) or IsControlPressed(0, rageE.Controls.INPUT_LOOK_BEHIND)

            if leave then
                m.Modeler:FreecamMode(false)
                break
            end

            Wait(0)
        end
    end)
end

m.Freecam:on('tick', function()
    if m.Modeler.IsMenuActive and GAME.DisableAllAddonControlActions then
        GAME.DisableAllAddonControlActions()
    end

    if not m.Modeler.IsFreecamMode then
        return
    end

    local update = true
    local lookAt = m.Freecam:GetTarget(5.0)
    local camPos = m.Freecam:GetCoords()
    local camRot = m.Freecam:GetRotation()

    if m.Modeler.CurrentCameraPosition and m.Modeler.CurrentCameraRotation then
        local samePos = m.Modeler.CurrentCameraPosition.x == camPos.x
            and m.Modeler.CurrentCameraPosition.y == camPos.y
            and m.Modeler.CurrentCameraPosition.z == camPos.z
        local sameRot = m.Modeler.CurrentCameraRotation.x == camRot.x
            and m.Modeler.CurrentCameraRotation.y == camRot.y
            and m.Modeler.CurrentCameraRotation.z == camRot.z

        if samePos and sameRot then
            return
        end
    end

    if m.Modeler.CurrentCameraPosition and not isInside(camPos) then
        m.Freecam:SetCoords(m.Modeler.CurrentCameraPosition)
        update = false
    end

    if update then
        m.Modeler.CurrentCameraLookAt = lookAt
        m.Modeler.CurrentCameraPosition = camPos
        m.Modeler.CurrentCameraRotation = camRot
    end

    sendUi('updateCamera', {
        camera = getCameraPayload(),
        lookAt = m.Modeler.CurrentCameraLookAt,
    })
end)

m.Modeler = {
    IsMenuActive = false,
    IsFreecamMode = false,
    IsRmbFlyMode = false,

    shellPos = nil,
    shellMinMax = nil,

    CurrentObject = nil,
    CurrentCameraPosition = nil,
    CurrentCameraRotation = nil,
    CurrentCameraLookAt = nil,
    CurrentObjectAlpha = 200,
    CurrentObjectRotation = nil,
    CurrentObjectScale = nil,
    PlacementOrigin = nil,

    Cart = {},
    PendingPurchase = nil,

    IsHovering = false,
    HoverObject = nil,
    HoverObjects = {},
    HoverDistance = 5.0,

    OpenMenu = function(self)
        if not ui.vueUi then
            return
        end

        self.IsMenuActive = true

        local interiorCfg = m.currentProperty.interiorCfg
        local shellCoords = m.GetInteriorCenterCoords(interiorCfg)

        self.shellPos = shellCoords

        if interiorCfg.dimensionsMinMax then
            local dimMinMax = interiorCfg.dimensionsMinMax
            self.shellMinMax = getMinMax(self.shellPos, dimMinMax[1], dimMinMax[2])
        else
            local min, max = vec3(-50, -50, -50), vec3(50, 50, 50)
            self.shellMinMax = getMinMax(self.shellPos, min, max)
        end

        self:UpdateFurnitures()

        if not furnituresSent then
            sendUi('setFurnituresData', getFurnituresPayload())
            furnituresSent = true
        end

        self:FreecamActive(true)
        self:SendRoomMates()
        self:SendAccessCode()
        self:SendRental()

        sendInterfaceData({
            visible = true,
            propertyName = interiorCfg.label,
            fov = m.Freecam:GetFov()
        })

        ui.vueUi:Focus(true, true, 'roomEditor')

        ui.ChangeHudComponentVisibility(ui.HudComponent.MINIMAP, false)
        ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)

        self:FreecamMode(false)
    end,

    CloseMenu = function(self, keepCart)
        self.IsMenuActive = false
        self.IsRmbFlyMode = false

        if not keepCart then
            self:ClearCart()
            self.PendingPurchase = nil
        end

        sendUi('setOwnedItems', {})

        sendInterfaceData({
            visible = false
        })

        if ui.vueUi then
            ui.vueUi:Unfocus('roomEditor')
        end

        ui.ChangeHudComponentVisibility(ui.HudComponent.MINIMAP, true)
        ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)

        self:HoverOut()
        self:StopPlacement()
        self:FreecamActive(false)

        Wait(500)

        self.CurrentCameraPosition = nil
        self.CurrentCameraRotation = nil
        self.CurrentCameraLookAt = nil
        self.CurrentObject = nil
    end,

    ForceClose = function(self)
        if self.IsMenuActive then
            self:CancelPlacement()

            m:ThreadNow(function()
                self:CloseMenu()
            end)
        elseif next(self.Cart) then
            self:ClearCart()
            self.PendingPurchase = nil
        end
    end,

    FreecamActive = function(self, bool)
        if bool then
            m.Freecam:SetSpeed(0.1)
            m.Freecam:SetSpeedSettings(0.04, 0.2, 0.005)
            m.Freecam:SetActive(true)
            self.IsFreecamMode = true
        else
            m.Freecam:SetActive(false)
            self.IsFreecamMode = false
        end
    end,

    FreecamMode = function(self, bool)
        self.IsRmbFlyMode = false
        if bool then
            self.IsFreecamMode = true
            CamThread()
            m.Freecam:SetFrozen(false)
            if ui.vueUi then
                ui.vueUi:Unfocus('roomEditor')
            end
            sendUi('flyState', true)
        else
            self.IsFreecamMode = false
            m.Freecam:SetFrozen(true)
            self.CurrentCameraPosition = m.Freecam:GetCoords()
            self.CurrentCameraRotation = m.Freecam:GetRotation()
            self.CurrentCameraLookAt = m.Freecam:GetTarget(5.0)
            if ui.vueUi and self.IsMenuActive then
                ui.vueUi:Focus(true, true, 'roomEditor')
            end
            sendUi('updateCamera', {
                camera = getCameraPayload(),
                lookAt = self.CurrentCameraLookAt,
            })
            sendUi('freecamMode', false)
            sendUi('flyState', false)
        end
    end,

    StartRmbFly = function(self)
        if not self.IsMenuActive or self.IsFreecamMode or self.IsRmbFlyMode then
            return
        end

        self.IsRmbFlyMode = true
        self.IsFreecamMode = true
        m.Freecam:SetFrozen(false)
        if ui.vueUi then
            ui.vueUi:Focus(false, true, 'roomEditor')
        end
        sendUi('flyState', true)

        local flyStartedAt = GetGameTimer()
        m:Thread(function()
            while self.IsRmbFlyMode and self.IsMenuActive do
                local elapsed = GetGameTimer() - flyStartedAt
                local rightHeld = IsDisabledControlPressed(0, 25) or IsControlPressed(0, 25)
                if elapsed >= 200 and not rightHeld then
                    break
                end
                Wait(0)
            end

            if not self.IsRmbFlyMode then
                return
            end

            self.IsRmbFlyMode = false
            self.IsFreecamMode = false
            m.Freecam:SetFrozen(true)

            if self.IsMenuActive then
                self.CurrentCameraPosition = m.Freecam:GetCoords()
                self.CurrentCameraRotation = m.Freecam:GetRotation()
                self.CurrentCameraLookAt = m.Freecam:GetTarget(5.0)
                if ui.vueUi then
                    ui.vueUi:Focus(true, true, 'roomEditor')
                end
                sendUi('updateCamera', {
                    camera = getCameraPayload(),
                    lookAt = self.CurrentCameraLookAt,
                })
                sendUi('flyState', false)
            end
        end)
    end,

    StartPlacement = function(self, data)
        self:HoverOut()
        local hash = data.object
        local curObject
        local objectRot
        local objectPos
        local initialMatrix = nil

        m.Modeler.CurrentCameraLookAt = m.Freecam:GetTarget(5.0)
        m.Modeler.CurrentCameraPosition = m.Freecam:GetCoords()
        m.Modeler.CurrentCameraRotation = m.Freecam:GetRotation()

        if data.entity then
            curObject = data.entity
            local forward, right, up, position = GetEntityMatrix(curObject)
            initialMatrix = { forward = forward, right = right, up = up, position = position }

            objectPos = GetEntityCoords(curObject)
            objectRot = m.GetFurnitureRotation(curObject)
        else
            self:StopPlacement()

            local coords = self.CurrentCameraLookAt
            curObject = GAME.SpawnObject(hash, coords, false, true, true)

            objectRot = m.GetFurnitureRotation(curObject)
            objectPos = self.CurrentCameraLookAt
        end

        FreezeEntityPosition(curObject, true)
        SetEntityCollision(curObject, false, false)
        SetEntityAlpha(curObject, self.CurrentObjectAlpha, false)
        SetEntityDrawOutline(curObject, true)
        SetEntityDrawOutlineColor(255, 255, 255, 255)
        SetEntityDrawOutlineShader(0)

        sendUi('setObjectAlpha', self.CurrentObjectAlpha)

        self.CurrentObject = curObject
        self.CurrentObjectRotation = objectRot
        self:ScaleObject(data.scale or vec3(1.0, 1.0, 1.0))

        self.PlacementOrigin = {
            position = GetEntityCoords(curObject),
            rotation = self.CurrentObjectRotation,
            scale = self.CurrentObjectScale,
            matrix = initialMatrix
        }

        sendUi('setupModel', {
            objectPosition = objectPos,
            objectRotation = self.CurrentObjectRotation,
            objectScale = self.CurrentObjectScale,
            bounds = getEntityBounds(curObject),
            camera = getCameraPayload(),
            lookAt = self.CurrentCameraLookAt,
            entity = data.entity,
        })

        if ui.vueUi then
            ui.vueUi:Focus(true, true, 'roomEditor')
        end
    end,

    TransformObject = function(self, data)
        local entity = self.CurrentObject
        if not entity or not DoesEntityExist(entity) then
            return { ok = false }
        end

        local curPos = GetEntityCoords(entity)
        local nextPos = curPos
        if data.pos then
            local candidate = vec3((tonumber(data.pos.x) or curPos.x) + 0.0, (tonumber(data.pos.y) or curPos.y) + 0.0, (tonumber(data.pos.z) or curPos.z) + 0.0)
            if isInside(candidate) then
                nextPos = candidate
            end
        end

        local curRot = self.CurrentObjectRotation or vec3(0.0, 0.0, 0.0)
        local nextRot = curRot
        if data.rot then
            nextRot = vec3((tonumber(data.rot.x) or curRot.x) + 0.0, (tonumber(data.rot.y) or curRot.y) + 0.0, (tonumber(data.rot.z) or curRot.z) + 0.0)
        end

        local curScale = self.CurrentObjectScale or vec3(1.0, 1.0, 1.0)
        local nextScale = curScale
        if data.scale then
            nextScale = vec3(
                clampScaleAxis(data.scale.x),
                clampScaleAxis(data.scale.y),
                clampScaleAxis(data.scale.z)
            )
        end

        self.CurrentObjectRotation = nextRot
        self.CurrentObjectScale = nextScale
        m.ScaleEntity(entity, nextPos, nextRot, nextScale)

        return {
            ok = true,
            pos = { x = nextPos.x, y = nextPos.y, z = nextPos.z },
            rot = { x = nextRot.x, y = nextRot.y, z = nextRot.z },
            scale = { x = nextScale.x, y = nextScale.y, z = nextScale.z },
        }
    end,

    SurfaceDrag = function(self, data)
        local entity = self.CurrentObject
        if not entity or not DoesEntityExist(entity) then
            return { ok = false }
        end

        local origin, direction
        if data and data.ray and data.ray.origin and data.ray.direction then
            origin = vec3(data.ray.origin.x + 0.0, data.ray.origin.y + 0.0, data.ray.origin.z + 0.0)
            direction = vec3(data.ray.direction.x + 0.0, data.ray.direction.y + 0.0, data.ray.direction.z + 0.0)
        else
            local screenW, screenH = GetActiveScreenResolution()
            local cursorX, cursorY = GetNuiCursorPosition()
            origin, direction = GetWorldCoordFromScreenCoord(cursorX / screenW, cursorY / screenH)
        end

        local destination = origin + direction * 45.0
        local handle = StartExpensiveSynchronousShapeTestLosProbe(
            origin.x, origin.y, origin.z,
            destination.x, destination.y, destination.z,
            rageE.TraceFlags.IntersectWorld | rageE.TraceFlags.IntersectObjects,
            entity,
            rageE.TraceOptionFlags.OptionIgnoreNoCollision
        )

        local _, hit, endCoords = GetShapeTestResult(handle)
        if not (hit == true or hit == 1) then
            return { ok = false }
        end

        local bounds = getEntityBounds(entity)
        local scale = self.CurrentObjectScale or vec3(1.0, 1.0, 1.0)
        local bottomOffset = -bounds.min.z * scale.z
        local nextPos = vec3(endCoords.x, endCoords.y, endCoords.z + bottomOffset)

        if not isInside(vec3(nextPos.x, nextPos.y, endCoords.z + 0.1)) then
            return { ok = false }
        end

        m.ScaleEntity(entity, nextPos, self.CurrentObjectRotation or vec3(0.0, 0.0, 0.0), scale)

        return {
            ok = true,
            pos = { x = nextPos.x, y = nextPos.y, z = nextPos.z },
        }
    end,

    ScaleObject = function(self, data)
        if data then
            self.CurrentObjectScale = vec3(clampScaleAxis(data.x), clampScaleAxis(data.y), clampScaleAxis(data.z))
        end

        local coords = GetEntityCoords(self.CurrentObject)
        m.ScaleEntity(self.CurrentObject, coords, self.CurrentObjectRotation, self.CurrentObjectScale)
    end,

    StopPlacement = function(self, discardChanges)
        if self.CurrentObject == nil then
            return
        end

        local canDelete = true
        for k, _ in pairs(self.Cart) do
            if k == self.CurrentObject then
                canDelete = false
                break
            end
        end

        local ownedfurnitures = m.furnitureObjs
        for i = 1, #ownedfurnitures do
            if ownedfurnitures[i].entity == self.CurrentObject then
                if not discardChanges and self:HasTransformChanged() then
                    self:UpdateFurniture(ownedfurnitures[i])
                end

                canDelete = false
                break
            end
        end

        if canDelete then
            GAME.DeleteEntity(self.CurrentObject)
        end

        SetEntityDrawOutline(self.CurrentObject, false)
        SetEntityAlpha(self.CurrentObject, 255, false)

        SetEntityCollision(self.CurrentObject, true, false)

        self.CurrentObject = nil
        self.PlacementOrigin = nil
    end,

    CancelPlacement = function(self)
        local matrix = self.PlacementOrigin and self.PlacementOrigin.matrix

        local isOwned = false
        local ownedFurnitures = m.furnitureObjs
        for i = 1, #ownedFurnitures do
            if ownedFurnitures[i].entity == self.CurrentObject then
                isOwned = true
                break
            end
        end

        if not matrix or not isOwned then
            self:StopPlacement()
            return
        end

        SetEntityMatrix(self.CurrentObject,
            matrix.forward.x, matrix.forward.y, matrix.forward.z,
            matrix.right.x, matrix.right.y, matrix.right.z,
            matrix.up.x, matrix.up.y, matrix.up.z,
            matrix.position.x, matrix.position.y, matrix.position.z
        )

        self:StopPlacement(true)
    end,

    HasTransformChanged = function(self)
        local origin = self.PlacementOrigin
        if not origin then
            return true
        end

        if #(GetEntityCoords(self.CurrentObject) - origin.position) > 0.001 then
            return true
        end

        local rotation = self.CurrentObjectRotation
        if math.abs(rotation.x - origin.rotation.x) > 0.01
            or math.abs(rotation.y - origin.rotation.y) > 0.01
            or math.abs(rotation.z - origin.rotation.z) > 0.01 then
            return true
        end

        local scale = self.CurrentObjectScale

        return math.abs(scale.x - origin.scale.x) > 0.001
            or math.abs(scale.y - origin.scale.y) > 0.001
            or math.abs(scale.z - origin.scale.z) > 0.001
    end,

    UpdateFurnitures = function(self)
        if not self.IsMenuActive then
            return
        end

        sendUi('setOwnedItems', m.furnitureObjs)
    end,

    UpdateFurniture = function(self, item)
        local newPos = GetEntityCoords(item.entity)
        GAME.DeleteEntity(item.entity)

        item.entity = GAME.SpawnObject(item.object, newPos, false, true, true)

        local newRot = self.CurrentObjectRotation
        SetEntityRotation(item.entity, newRot.x, newRot.y, newRot.z)
        FreezeEntityPosition(item.entity, true)

        local newScale = self.CurrentObjectScale
        m.ScaleEntity(item.entity, newPos, newRot, newScale)

        SetEntityCollision(item.entity, true, false)

        local offsetPos = {
            x = newPos.x - self.shellPos.x,
            y = newPos.y - self.shellPos.y,
            z = newPos.z - self.shellPos.z,
        }

        local newFurniture = {
            id = item.id,
            object = item.object,
            position = vec(offsetPos.x, offsetPos.y, offsetPos.z),
            rotation = newRot,
            scale = newScale
        }

        m:EmitServer("updateFurniture", m.currentProperty.data.id, newFurniture)
    end,

    SetObjectAlpha = function(self, data)
        self.CurrentObjectAlpha = data
        SetEntityAlpha(self.CurrentObject, self.CurrentObjectAlpha, false)
    end,

    PlaceOnGround = function(self)
        local entity = self.CurrentObject
        if not entity or not DoesEntityExist(entity) then
            return
        end

        local coords = GetEntityCoords(entity)
        local bounds = getEntityBounds(entity)
        local scale = self.CurrentObjectScale or vec3(1.0, 1.0, 1.0)
        local probeStartZ = coords.z + math.max(0.25, bounds.max.z * scale.z)

        local handle = StartExpensiveSynchronousShapeTestLosProbe(
            coords.x, coords.y, probeStartZ,
            coords.x, coords.y, coords.z - 50.0,
            rageE.TraceFlags.IntersectWorld | rageE.TraceFlags.IntersectObjects,
            entity,
            rageE.TraceOptionFlags.OptionIgnoreNoCollision
        )

        local _, hit, endCoords = GetShapeTestResult(handle)
        if not (hit == true or hit == 1) or not isInside(vec3(coords.x, coords.y, endCoords.z + 0.1)) then
            return
        end

        local zCoords = endCoords.z - bounds.min.z * scale.z
        local nextPos = vec3(coords.x, coords.y, zCoords)

        m.ScaleEntity(entity, nextPos, self.CurrentObjectRotation or vec3(0.0, 0.0, 0.0), scale)

        sendUi('setPlaceOnGroundCoords', { x = nextPos.x, y = nextPos.y, z = nextPos.z })
    end,

    SelectCartItem = function(self, data)
        self:StopPlacement()

        if data ~= nil then
            self:StartPlacement(data)
        end
    end,

    AddToCart = function(self, data)
        if data == nil then
            return
        end
        if self.CurrentObject == nil then
            return
        end

        local item = {
            label = data.label,
            object = data.object,
            price = data.price,
            entity = self.CurrentObject,
            position = GetEntityCoords(self.CurrentObject),
            rotation = self.CurrentObjectRotation,
            scale = self.CurrentObjectScale
        }

        self.Cart[self.CurrentObject] = item

        sendUi('addToCart', item)

        self:StopPlacement()
        self.CurrentObject = nil
    end,

    RemoveFromCart = function(self, data)
        local item = data

        if item ~= nil then
            GAME.DeleteEntity(item.entity)

            sendUi('removeFromCart', item)

            self.Cart[data.entity] = nil
        end
    end,

    UpdateCartItem = function(self, data)
        local item = self.Cart[data.entity]
        if item == nil then
            return
        end

        local function toVec3(v, fallback)
            if type(v) ~= 'table' then return fallback end
            return vector3((tonumber(v.x) or 0) + 0.0, (tonumber(v.y) or 0) + 0.0, (tonumber(v.z) or 0) + 0.0)
        end

        item.position = DoesEntityExist(item.entity) and GetEntityCoords(item.entity) or toVec3(data.position, item.position)
        item.rotation = toVec3(data.rotation, item.rotation)
        item.scale = toVec3(data.scale, item.scale)
    end,

    ClearCart = function(self)
        for _, v in pairs(self.Cart) do
            GAME.DeleteEntity(v.entity)
        end

        self.Cart = {}
        sendUi('clearCart')
    end,

    BuyCart = function(self, paymentMethod)
        local items = {}
        local entities = {}

        if self.CurrentObject and self.Cart and self.Cart[self.CurrentObject] then
            self:StopPlacement()
        end

        if not self.Cart or self.PendingPurchase then
            return
        end

        for entity, v in pairs(self.Cart) do
            local position = DoesEntityExist(v.entity) and GetEntityCoords(v.entity) or v.position
            local offsetPos = {
                x = position.x - self.shellPos.x,
                y = position.y - self.shellPos.y,
                z = position.z - self.shellPos.z,
            }

            items[#items + 1] = {
                object = v.object,
                position = vec(offsetPos.x, offsetPos.y, offsetPos.z),
                rotation = v.rotation,
                scale = v.scale
            }
            entities[#entities + 1] = entity
        end

        self.PendingPurchase = entities

        m:EmitServerCb("buyFurniture", function(bought)
            if self.PendingPurchase ~= entities then
                return
            end

            self.PendingPurchase = nil

            if not bought then
                return
            end

            for i = 1, #entities do
                local item = self.Cart[entities[i]]
                if item then
                    self:RemoveFromCart(item)
                end
            end
        end, m.currentProperty.data.id, items, paymentMethod)
    end,

    SetHoverDistance = function(self, data)
        self.HoverDistance = data + 0.0
    end,

    HoverIn = function(self, data)
        local hash = data.object or nil
        if hash == nil then
            return
        end

        m.Modeler.CurrentCameraLookAt = m.Freecam:GetTarget(self.HoverDistance)

        local object = GAME.SpawnObject(hash, self.CurrentCameraLookAt, false, true, true)

        self.HoverObjects[#self.HoverObjects + 1] = object
        self.HoverObject = object

        local camRot = m.Freecam:GetRotation()
        FreezeEntityPosition(self.HoverObject, true)
        SetEntityCollision(self.HoverObject, false, false)
        SetEntityRotation(self.HoverObject, 0.0, 0.0, camRot.z)

        self.IsHovering = true
        while self.IsHovering do
            local rot = GetEntityRotation(self.HoverObject)
            SetEntityRotation(self.HoverObject, rot.x, rot.y, rot.z + 0.1)
            Wait(0)
        end
    end,

    HoverOut = function(self)
        for i = 1, #self.HoverObjects do
            GAME.DeleteEntity(self.HoverObjects[i])
        end

        table.wipe(self.HoverObjects)
        self.HoverObject = nil
        self.IsHovering = false
    end,

    SelectOwnedItem = function(self, data)
        self:StopPlacement()
        if data ~= nil then
            self:StartPlacement(data)
        end
    end,

    PickAtCursor = function(self)
        local screenW, screenH = GetActiveScreenResolution()
        local cursorX, cursorY = GetNuiCursorPosition()

        local origin, direction = GetWorldCoordFromScreenCoord(cursorX / screenW, cursorY / screenH)
        local destination = origin + direction * 45.0

        local handle = StartExpensiveSynchronousShapeTestLosProbe(
            origin.x, origin.y, origin.z,
            destination.x, destination.y, destination.z,
            rageE.TraceFlags.IntersectWorld | rageE.TraceFlags.IntersectObjects,
            0,
            rageE.TraceOptionFlags.OptionIgnoreNoCollision
        )

        local _, _, _, _, entity = GetShapeTestResult(handle)

        if entity and entity ~= 0 then
            local cartItem = self.Cart[entity]
            if cartItem then
                self:SelectCartItem(cartItem)
                return
            end

            local ownedFurnitures = m.furnitureObjs
            for i = 1, #ownedFurnitures do
                if ownedFurnitures[i].entity == entity then
                    self:SelectOwnedItem(ownedFurnitures[i])
                    return
                end
            end
        end

        if self.CurrentObject then
            self:StopPlacement()

            sendUi('placementStopped')
        end
    end,

    SendRoomMates = function(self)
        local property = m.currentProperty
        if not property then
            return
        end

        sendUi('setRoomMates', {
            roomMates = property.data.roomMates or {},
            canManage = (property.insidePermission or 0) >= m.PropertyPlayerPermission.OWNER
        })
    end,

    SendAccessCode = function(self)
        local propertyId = m.currentProperty.data.id

        m:TriggerServerCallback("getPropertyPin", function(errorCode, pin)
            if not self.IsMenuActive then
                return
            end

            self:SetAccessCode(not errorCode and pin or nil)
        end, propertyId)
    end,

    SetAccessCode = function(self, pin)
        sendUi('setAccessCode', { code = pin })
    end,

    EditAccessCode = function(self, pin)
        if type(pin) ~= 'string' or #pin < 4 or #pin > 6 or not pin:match('^%d+$') then
            GAME.Notification(i18n('invalid_pin'))
            return
        end

        m:TriggerServerCallback("editPropertyPin", function(errorCode)
            if errorCode then
                GAME.Notification(i18n(m.GetErrorLocale(errorCode)))
                return
            end

            PlaySoundFrontend(-1, "Bomb_Disarmed", "GTAO_Speed_Convoy_Soundset")
            GAME.Notification(i18n('property_pin_edited', pin))
        end, m.currentProperty.data.id, pin)
    end,

    AddRoomMate = function(self)
        local propertyId = m.currentProperty.data.id

        self:CloseMenu(true)

        local function reopen()
            if m.currentProperty and m.currentProperty.data.id == propertyId
                and m.currentProperty.insidePermission >= m.PropertyPlayerPermission.ROOMMATE then
                self:OpenMenu()
                return
            end

            self:ClearCart()
            self.PendingPurchase = nil
        end

        targetSelection.StartSelection(DEV, true, function(_, selectedPlayerServerId)
            m:TriggerServerCallback("addRoomMate", function(errorCode)
                if errorCode then
                    GAME.Notification(i18n(m.GetErrorLocale(errorCode)))
                else
                    GAME.Notification(i18n('roommate_added'))
                end

                reopen()
            end, propertyId, selectedPlayerServerId)
        end, reopen)
    end,

    RemoveRoomMate = function(self, characterId)
        m:TriggerServerCallback("removeRoomMate", function(errorCode)
            if errorCode then
                GAME.Notification(i18n(m.GetErrorLocale(errorCode)))
                return
            end

            GAME.Notification(i18n('roommate_removed'))
        end, m.currentProperty.data.id, characterId)
    end,

    SendRental = function(self)
        local data = m.currentProperty.data
        if not data.readableExpirationDate then
            sendUi('setRental', nil)
            return
        end

        sendUi('setRental', {
            dueDate = data.readableExpirationDate,
            overdueDays = data.expirationDaysRemaining < 0 and -data.expirationDaysRemaining or nil,
            minDays = CFG.RentalMinDays,
            maxDays = CFG.RentalMaxDays - data.expirationDaysRemaining
        })
    end,

    RenewRental = function(self, days)
        local data = m.currentProperty.data
        if not data.readableExpirationDate then
            return
        end

        if days < CFG.RentalMinDays then
            GAME.Notification(i18n('rental_cannot_add_less_than_days', CFG.RentalMinDays))
            return
        end

        local maxDays = CFG.RentalMaxDays - data.expirationDaysRemaining
        if days > maxDays then
            GAME.Notification(i18n('rental_cannot_add_more_than_days', maxDays))
            return
        end

        m:EmitServer('renewPropertyRental', data.id, days)
    end,

    RemoveOwnedItem = function(self, data)
        local item = data

        if item ~= nil then
            sendUi('removeOwnedItem', item)

            if item.entity == self.CurrentObject then
                self:StopPlacement(true)
            end

            m:EmitServer("removeFurniture", m.currentProperty.data.id, item.id)
        end
    end
}

m.UiReceivers = m.UiReceivers or {}

local function guarded(handler)
    return function(data, cb)
        if not m.Modeler.IsMenuActive then
            cb({ success = false })
            return
        end

        handler(data)
        cb({ success = true })
    end
end

m.UiReceivers['roomEditor_hideUI'] = guarded(function()
    m.Modeler:CloseMenu()
end)

m.UiReceivers['roomEditor_previewFurniture'] = guarded(function(data)
    m.Modeler:StartPlacement(data.data)
end)

m.UiReceivers['roomEditor_transformObject'] = function(data, cb)
    if not m.Modeler.IsMenuActive then
        cb({ ok = false })
        return
    end
    cb(m.Modeler:TransformObject(data))
end

m.UiReceivers['roomEditor_surfaceDrag'] = function(data, cb)
    if not m.Modeler.IsMenuActive then
        cb({ ok = false })
        return
    end
    cb(m.Modeler:SurfaceDrag(data))
end

m.UiReceivers['roomEditor_startFly'] = guarded(function()
    m.Modeler:StartRmbFly()
end)

m.UiReceivers['roomEditor_stopPlacement'] = guarded(function()
    m.Modeler:CancelPlacement()
end)

m.UiReceivers['roomEditor_setObjectAlpha'] = guarded(function(data)
    m.Modeler:SetObjectAlpha(data.data)
end)

m.UiReceivers['roomEditor_freecamMode'] = guarded(function(data)
    m.Modeler:FreecamMode(data.data == true)
end)

m.UiReceivers['roomEditor_setFov'] = guarded(function(data)
    local fov = tonumber(data.data)
    if fov then
        m.Freecam:SetFov(fov)
        sendUi('updateCamera', {
            camera = getCameraPayload(),
            lookAt = m.Freecam:GetTarget(5.0),
        })
    end
end)

m.UiReceivers['roomEditor_placeOnGround'] = guarded(function()
    m.Modeler:PlaceOnGround()
end)

m.UiReceivers['roomEditor_selectCartItem'] = guarded(function(data)
    m.Modeler:SelectCartItem(data.data)
end)

m.UiReceivers['roomEditor_addToCart'] = guarded(function(data)
    m.Modeler:AddToCart(data.data)
end)

m.UiReceivers['roomEditor_removeCartItem'] = guarded(function(data)
    m.Modeler:RemoveFromCart(data.data)
end)

m.UiReceivers['roomEditor_updateCartItem'] = guarded(function(data)
    m.Modeler:UpdateCartItem(data.data)
end)

m.UiReceivers['roomEditor_buyCartItems'] = guarded(function(data)
    m.Modeler:BuyCart(data.paymentMethod)
end)

m.UiReceivers['roomEditor_hoverIn'] = guarded(function(data)
    m.Modeler:HoverOut()
    m.Modeler:HoverIn(data.data)
end)

m.UiReceivers['roomEditor_hoverOut'] = guarded(function()
    m.Modeler:HoverOut()
end)

m.UiReceivers['roomEditor_setHoverDistance'] = guarded(function(data)
    local distance = tonumber(data.data)
    if distance then
        m.Modeler:SetHoverDistance(distance)
    end
end)

m.UiReceivers['roomEditor_selectOwnedItem'] = guarded(function(data)
    m.Modeler:SelectOwnedItem(data.data)
end)

m.UiReceivers['roomEditor_pickAtCursor'] = guarded(function()
    m.Modeler:PickAtCursor()
end)

m.UiReceivers['roomEditor_removeOwnedItem'] = guarded(function(data)
    m.Modeler:RemoveOwnedItem(data.data)
end)

m.UiReceivers['roomEditor_addRoomMate'] = guarded(function()
    m:ThreadNow(function()
        m.Modeler:AddRoomMate()
    end)
end)

m.UiReceivers['roomEditor_editAccessCode'] = guarded(function(data)
    m.Modeler:EditAccessCode(data.data)
end)

m.UiReceivers['roomEditor_renewRental'] = guarded(function(data)
    local days = math.tointeger(data.data)
    if days then
        m.Modeler:RenewRental(days)
    end
end)

m.UiReceivers['roomEditor_removeRoomMate'] = guarded(function(data)
    local characterId = data.data
    if type(characterId) == 'string' and characterId ~= '' then
        m.Modeler:RemoveRoomMate(characterId)
    end
end)

m.UiReceivers['roomEditor_showNotification'] = guarded(function(data)
    if data.data and data.data.message then
        GAME.Notification(data.data.message)
    end
end)

m:OnNet('refreshPin', function(pin)
    if m.Modeler.IsMenuActive then
        m.Modeler:SetAccessCode(pin)
    end
end)

ui:On('ready', function()
    if not ui.vueUi then
        return
    end

    ui.vueUi:on('message', function(data, cb)
        local uiMessageCb = m.UiReceivers[data.action]
        if uiMessageCb then
            uiMessageCb(data, cb)
        end
    end)
end)
