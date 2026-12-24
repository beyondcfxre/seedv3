--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("npcs")

local target = Modules.Get("target")
local entityStreamer = Modules.Get("entity-streamer")

local NAME_LABEL_DISTANCE <const> = 10.0
local NAME_LABEL_HEIGHT <const> = 2.05

local worldEditorMod = Modules.Get("world-editor")

local WorldNpc = m.WorldNpc

function WorldNpc.New(uniqueId, model, coords, heading, name, animation, expression, interactions, components, interactionDistance)
    local self = WorldNpc:Adopt(worldEditorMod.WorldNode.New(uniqueId))

    self.uniqueId = uniqueId
    self.model = model
    self.coords = coords
    self.heading = heading or 0.0
    self.name = name
    self.interactions = interactions
    self.isFocused = false
    self.animation = animation
    self.expression = expression
    self.components = components or {}
    self.interactionDistance = interactionDistance or 2.5

    return self
end

function WorldNpc:IsFromServer()
    return self._fromWorldSync == true or (type(self.uniqueId) == 'number' and self.uniqueId > 0xFFFF)
end

function WorldNpc:GetEditorEntity()
    return self.pedHandle
end

function WorldNpc:TakeEditorEntity(previous)
    if self.vehicleData or previous.vehicleData or previous.model ~= self.model or previous.skin ~= self.skin or previous.weapon ~= self.weapon or json.encode(previous.props) ~= json.encode(self.props) then
        return
    end

    if self.streamablePed:TakeEntity(previous.streamablePed) then
        SetEntityCoords(self.pedHandle, self.coords.x, self.coords.y, self.coords.z, false, false, false, false)
        SetEntityHeading(self.pedHandle, self.heading)

        if not self.animation and not self.animDict then
            ClearPedTasks(self.pedHandle)
        end

        if self.aiming then
            self:AimForward(self.pedHandle)
        end
    end
end

function WorldNpc:StopAnimation()
    self._animGen = (self._animGen or 0) + 1
    if self.stopAnimation then
        self.stopAnimation()
        self.stopAnimation = nil
    end
end

function WorldNpc:PlayAnimation()
    local pedHandle = self.pedHandle
    if not pedHandle then
        return
    end

    self:StopAnimation()
    local animGen = self._animGen

    if self.animation then
        local stopFn = m.PlayNpcAnimation(pedHandle, self.animation, function()
            return self._animGen == animGen and self.pedHandle == pedHandle
        end)
        if stopFn then
            if self._animGen == animGen and self.pedHandle == pedHandle then
                self.stopAnimation = stopFn
            else
                stopFn()
            end
        end
    else
        ClearPedTasks(pedHandle)
    end
end

function WorldNpc:PlayExpression()
    if not self.pedHandle then
        return
    end

    if self.expression then
        m.PlayNpcExpression(self.pedHandle, self.expression)
    else
        ClearFacialIdleAnimOverride(self.pedHandle)
    end
end

function WorldNpc:MoveEditorEntity(clData)
    if clData.model ~= self.model or (clData.skin or "") ~= (self.skin or "") or clData.name ~= self.name or clData.animDict ~= self.animDict or clData.animName ~= self.animName or json.encode(clData.vehicle) ~= json.encode(self.vehicleData) or clData.seat ~= self.seat or clData.weapon ~= self.weapon or clData.aiming ~= self.aiming or json.encode(clData.props) ~= json.encode(self.props) then
        return false
    end

    self.coords = vector3(clData.coords.x, clData.coords.y, clData.coords.z)
    self.heading = clData.coords.w or 0.0
    self.streamablePed.coords = vec4(self.coords.x, self.coords.y, self.coords.z, self.heading)

    if self.pedHandle then
        SetEntityCoords(self.pedHandle, self.coords.x, self.coords.y, self.coords.z, false, false, false, false)
        SetEntityHeading(self.pedHandle, self.heading)

        if self.aiming then
            self:AimForward(self.pedHandle)
        end
    end

    if clData.animation ~= self.animation then
        self.animation = clData.animation
        m:Thread(function()
            self:PlayAnimation()
        end)
    end

    if clData.expression ~= self.expression then
        self.expression = clData.expression
        self:PlayExpression()
    end

    return true
end

function WorldNpc:AimForward(pedHandle)
    local target <const> = GetOffsetFromEntityInWorldCoords(pedHandle, 0.0, 10.0, 0.0)
    TaskAimGunAtCoord(pedHandle, target.x, target.y, target.z, -1, false, false)
end

function WorldNpc:GetVehicleEntity()
    local vehicle <const> = self.vehicle:GetEditorEntity()

    return vehicle and DoesEntityExist(vehicle) and vehicle or nil
end

function WorldNpc:SeatInVehicle()
    local vehicle <const> = self:GetVehicleEntity()

    if not self.pedHandle or not vehicle then
        return
    end

    SetPedIntoVehicle(self.pedHandle, vehicle, math.tointeger(self.seat or -1))
end

function WorldNpc:SpawnNameLabel()
    if type(self.name) ~= 'string' or #self.name == 0 then
        return
    end

    local coords <const> = vec3(self.coords.x, self.coords.y, self.coords.z)
    self.nameZone = target.Circle({
        coords = coords,
        radius = NAME_LABEL_DISTANCE,
        z = { -NAME_LABEL_DISTANCE, NAME_LABEL_DISTANCE }
    }, {
        text3D = {
            text = self.name,
            coords = coords + vec3(0.0, 0.0, NAME_LABEL_HEIGHT),
        },
    }):ShowWhen(function()
        return self.pedHandle ~= nil
    end)
end

function WorldNpc:AttachInteractions()
    if not self.pedHandle or self.interactionTarget then
        return
    end

    local interactions = self.interactions
    if not interactions or #interactions == 0 then
        return
    end

    local interactionTarget <const> = target.Entity(self.pedHandle, {
        distance = self.interactionDistance,
        hintDistance = self.hintDistance,
        mode = #interactions == 1 and 'prompt' or 'both',
        title = self.interactionTitle
    })

    interactionTarget:AddOptions(interactions, { icon = 'hand' })

    self.interactionTarget = interactionTarget
end

function WorldNpc:DetachInteractions()
    if not self.pedHandle or not self.interactionTarget then
        return
    end

    self.interactionTarget:Destroy()
    self.interactionTarget = nil
end

function WorldNpc:SetInteractions(interactions)
    self:DetachInteractions()
    self.interactions = interactions
    self:AttachInteractions()
end

function WorldNpc:CreateStreamablePed()
    local streamablePed <const> = entityStreamer.StreamableEntity(rageE.EntityType.Ped, self.model, vec4(self.coords.x, self.coords.y, self.coords.z, self.heading))
    self.streamablePed = streamablePed

    if self.vehicle then
        self.vehicle:on('streamedIn', function()
            self:SeatInVehicle()
        end)
    end

    streamablePed:on("streamedIn", function(pedHandle)
        self.pedHandle = pedHandle

        SetPedDefaultComponentVariation(pedHandle)
        for i = 0, #self.components do
            local component <const> = self.components[i]
			if component ~= nil then
				SetPedComponentVariation(pedHandle, i, component[1], component[2], component[3])
			end
        end

        if self.skin then
            GAME.ApplyPedSkin(pedHandle, json.decode(self.skin))
        end

        for _, prop in ipairs(self.props or {}) do
            SetPedPropIndex(pedHandle, math.floor(prop.anchor), math.floor(prop.drawable), math.floor(prop.texture or 0), true)
        end

        SetBlockingOfNonTemporaryEvents(pedHandle, true)
        SetEntityInvincible(pedHandle, true)
        FreezeEntityPosition(pedHandle, not self.vehicle)
        SetPedCanBeTargetted(pedHandle, false)

        if self.weapon then
            local weaponHash <const> = joaat(self.weapon)
            local freeWeaponAsset <const> = SEED.RequestWeaponAsset(weaponHash)
            if self.pedHandle ~= pedHandle or not DoesEntityExist(pedHandle) then
                freeWeaponAsset()
                return
            end
            GiveWeaponToPed(pedHandle, weaponHash, 0, false, true)
            SetCurrentPedWeapon(pedHandle, weaponHash, true)
            freeWeaponAsset()
        end

        if self.expression then
            self:PlayExpression()
        end

        self:AttachInteractions()
        self:emit('streamedIn', pedHandle)

        if self.vehicle then
            self:SeatInVehicle()
        elseif self.weapon and self.aiming then
            self:AimForward(pedHandle)
        elseif self.animation then
            m:Thread(function()
                if self.pedHandle == pedHandle then
                    self:PlayAnimation()
                end
            end)
        elseif self.animDict and self.animName then
            local animGen = (self._animGen or 0) + 1
            self._animGen = animGen
            local dict, name = self.animDict, self.animName
            m:Thread(function()
                if self.pedHandle == pedHandle then
                    m.PlayNpcAnimation(pedHandle, { dict = dict, name = name, flag = 1 }, function()
                        return self._animGen == animGen and self.pedHandle == pedHandle
                    end)
                end
            end)
        end
    end)

    streamablePed:on("streamedOut", function()
        self:StopAnimation()
        self:DetachInteractions()

        self.pedHandle = nil
        self:emit('streamedOut')
    end)
end

function WorldNpc:Destroy()
    WorldNpc.Super.Destroy(self)
    self:StopAnimation()
    self.streamablePed:Delete()

    if self.vehicle then
        self.vehicle:Destroy()
    end

    if self.nameZone then
        self.nameZone:Destroy()
        self.nameZone = nil
    end

    if m.Npcs[self.uniqueId] == self then
        m.Npcs[self.uniqueId] = nil
    end
end

function WorldNpc:SendNotification(message)
    if not self.pedHandle then
        return
    end

    local headshot, headshotTxd = GAME.GetPedHeadshot(self.pedHandle, true)
    if not headshot then
        return
    end

    GAME.AdvancedNotification("Conversation", ("~y~%s"):format(self.name), message, headshotTxd, 0)
    UnregisterPedheadshot(headshot)
end

function WorldNpc:PlaySpeech(speechName, speechParam)
    if not self.pedHandle then
        return
    end
    PlayPedAmbientSpeechNative(self.pedHandle, speechName, speechParam)
end

function WorldNpc:StartScenario(scenarioName, unkDelay, playEnterAnim)
    if not self.pedHandle then
        return
    end
    TaskStartScenarioInPlace(self.pedHandle, scenarioName, unkDelay, playEnterAnim)
end

function WorldNpc:ClearTasks(immediately)
    if not self.pedHandle then
        return
    end
    if immediately then
        ClearPedTasksImmediately(self.pedHandle)
    else
        ClearPedTasks(self.pedHandle)
    end
end

local function createFocusedCamera(ped)
    local cam <const> = GAME.CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
    SetCamFov(cam, 35.0)
    local camCoords = GetGameplayCamCoord()
    SetCamCoord(cam, camCoords.x, camCoords.y, camCoords.z)
    PointCamAtPedBone(cam, ped, 31086, 0.0, 0.0, 0.0, true)
    RenderScriptCams(true, true, 280, true, true)
    return cam
end

function WorldNpc:SetFocused(toggled)
    if toggled == self.isFocused then
        if toggled then
            RenderScriptCams(true, true, 280, true, true)
        end

        return
    end

    self.isFocused = toggled

    if self.interactionTarget then
        if toggled then
            self.interactionTarget:Pause()
        else
            self.interactionTarget:Resume()
        end
    end

    if toggled then
        self.focusCam = createFocusedCamera(self.pedHandle)
        self:PlaySpeech("GENERIC_HI", "SPEECH_PARAMS_FORCE")
        TaskLookAtEntity(self.pedHandle, CPlayer().Ped, -1, 2048, 3)
    else
        if not self.focusCam then return end
        self:PlaySpeech("GENERIC_BYE", "SPEECH_PARAMS_FORCE")
        TaskClearLookAt(self.pedHandle)
        RenderScriptCams(false, true, 280, true, true)
        GAME.DestroyCam(self.focusCam)
        self.focusCam = false
    end
end

function WorldNpc:OpenFocusedMenu(menuDescription, populateMenu, onClose, disablePlayerControls)
    if not self.pedHandle or not self.name then
        return
    end

    local openedCoords <const> = CPlayer().Coords
    local cam <const> = createFocusedCamera(self.pedHandle)
    self:PlaySpeech("GENERIC_HI", "SPEECH_PARAMS_FORCE")
    TaskLookAtEntity(self.pedHandle, CPlayer().Ped, -1, 2048, 3)

    local menu <const> = SEED.Classes.xMenu(("npc_%s"):format(self.uniqueId), self.name, menuDescription, true, disablePlayerControls)
    populateMenu(menu)

    menu:on("open", function()
        m:Thread(function()
            while menu:IsVisible() do
                local playerCoords <const> = CPlayer().Coords
                if #(playerCoords - openedCoords) > 5.0 then
                    menu:Show(false)
                    break
                end

                Wait(0)
            end
        end)
    end)

    menu:on("close", function(_, goingToMenu)
        if goingToMenu or GAME.IsKeyboardInputVisible() then
            return
        end

        self:PlaySpeech("GENERIC_BYE", "SPEECH_PARAMS_FORCE")
        TaskClearLookAt(self.pedHandle)
        RenderScriptCams(false, true, 280, true, true)
        GAME.DestroyCam(cam)

        if onClose then
            onClose()
        end
    end)

    menu:Show(true)
end

function WorldNpc.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local self = WorldNpc.New(
        baseNode.id,
        clData.model,
        vector3(clData.coords.x, clData.coords.y, clData.coords.z),
        clData.coords.w or 0.0,
        clData.name,
        clData.animation,
        clData.expression
    )

    self.animDict = clData.animDict ~= "" and clData.animDict or nil
    self.animName = clData.animName ~= "" and clData.animName or nil
    self.skin = clData.skin ~= "" and clData.skin or nil
    self.vehicleData = clData.vehicle
    self.vehicle = clData.vehicle and worldEditorMod.WorldVehicle.FromClientData(clData.vehicle)
    self.seat = clData.seat
    self.weapon = clData.weapon
    self.aiming = clData.aiming
    self.props = clData.props
    self:CreateStreamablePed()

    m.Npcs[self.uniqueId] = self

    return self
end
