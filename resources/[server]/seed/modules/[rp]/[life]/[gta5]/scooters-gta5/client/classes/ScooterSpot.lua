--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not CHECK_SERVER(eServerType.UNITY) then
    return
end

local m = iAm('scooters-gta5')

local CFG <const> = m:CFG()

local worldEditorMod = Modules.Get('world-editor')

local ScooterSpot = m.ScooterSpot

m.spots = {}

local ALWAYS <const> = { 'base', 'body' }
local SEQUENCE <const> = { 'door', 'railA', 'railB', 'tray' }
local PIECES <const> = { 'base', 'body', 'door', 'railA', 'railB', 'tray' }

local IDLE_POSE <const> = m.GetPose(0.0)

local warnedModels = {}

function ScooterSpot.New(baseNode, name, coords, blip)
    local self = ScooterSpot:Adopt(baseNode)
    self.name = name
    self.coords = coords
    self.blip = blip
    self.objects = nil
    self.spawning = false
    self.sequence = nil
    self.scooterNetId = nil
    self.destroyed = false

    m.spots[self] = true

    return self
end

function ScooterSpot:GetCurrentPose()
    return self.sequence and m.GetPose((GetGameTimer() - self.sequence) / 1000.0) or IDLE_POSE
end

function ScooterSpot:Apply(pose)
    local objects <const> = self.objects

    if not objects then
        return
    end

    local anim <const> = CFG.Anim
    local sunk <const> = -anim.BaseSink

    local height <const> = {
        base = 0.0,
        body = pose.body,
        door = pose.body + pose.door,
        railA = pose.body,
        railB = pose.body,
        tray = pose.body
    }

    local slide <const> = {
        base = 0.0,
        body = 0.0,
        door = 0.0,
        railA = -pose.arm * anim.RailARatio,
        railB = -pose.arm * anim.RailBRatio,
        tray = -pose.arm
    }

    self.placed = self.placed or {}

    for i = 1, #PIECES do
        local piece <const> = PIECES[i]
        local object <const> = objects[piece]

        if object and (self.placed[piece] ~= slide[piece] or self.placed[piece .. 'z'] ~= height[piece]) then
            self.placed[piece] = slide[piece]
            self.placed[piece .. 'z'] = height[piece]

            local x <const>, y <const>, z <const> = m.ToWorld(self.coords, slide[piece], 0.0, sunk + height[piece])
            SetEntityCoordsNoOffset(object, x, y, z, false, false, false)
        end
    end
end

function ScooterSpot:Ensure()
    if self.spawning or self.destroyed then
        return
    end

    local seqGen <const> = self._seqGen
    local propsGen <const> = self._propsGen or 0
    local wanted <const> = self.sequence and PIECES or ALWAYS
    local objects <const> = self.objects or {}
    local heading <const> = m.GetPropHeading(self.coords.w)

    self.spawning = true

    for i = 1, #wanted do
        local piece <const> = wanted[i]
        local isSeqPiece <const> = piece ~= 'base' and piece ~= 'body'
        local model <const> = CFG.Props[piece]

        if isSeqPiece and (not self.sequence or self._seqGen ~= seqGen) then
            break
        end

        if not objects[piece] then
            if not IsModelInCdimage(model) then
                if not warnedModels[piece] then
                    warnedModels[piece] = true
                    IO.Warn(('scooters-gta5: the prop %s is not in the game (misc_gta5 / misc_gta5g9, stream/scooter_station)'):format(piece))
                end
            else
                local object <const> = GAME.SpawnObject(model, self.coords.xyz, false, false, true, true)
                if self.destroyed or (self._propsGen or 0) ~= propsGen or (isSeqPiece and (not self.sequence or self._seqGen ~= seqGen)) then
                    if object and object ~= 0 and DoesEntityExist(object) then
                        GAME.DeleteEntity(object)
                    end
                    break
                end

                if object and object ~= 0 and DoesEntityExist(object) then
                    SetEntityHeading(object, heading)
                    FreezeEntityPosition(object, true)
                    SetEntityLodDist(object, 200)

                    objects[piece] = object

                    if self.placed then
                        self.placed[piece] = nil
                        self.placed[piece .. 'z'] = nil
                    end

                    self.objects = objects
                    self:Apply(self:GetCurrentPose())
                end
            end
        end
    end

    self.spawning = false

    if self.destroyed or (self._propsGen or 0) ~= propsGen then
        for _, object in pairs(objects) do
            if object and object ~= 0 and DoesEntityExist(object) then
                GAME.DeleteEntity(object)
            end
        end
        if self.destroyed then
            self.objects = nil
            self.placed = nil
        end

        return
    end

    self.objects = next(objects) ~= nil and objects or nil
    if not self.sequence then
        self:DeleteSequencePieces()
        if self.objects and next(self.objects) == nil then
            self.objects = nil
        end
    end
    if self.objects then
        self:Apply(self:GetCurrentPose())
    end
end

function ScooterSpot:DeleteSequencePieces()
    for i = 1, #SEQUENCE do
        local piece <const> = SEQUENCE[i]
        local object <const> = self.objects and self.objects[piece]

        if object then
            GAME.DeleteEntity(object)
            self.objects[piece] = nil
            if self.placed then
                self.placed[piece] = nil
                self.placed[piece .. 'z'] = nil
            end
        end
    end
end

function ScooterSpot:DeleteProps()
    self._propsGen = (self._propsGen or 0) + 1
    local objects <const> = self.objects

    self.objects = nil
    self.placed = nil

    for _, object in pairs(objects or {}) do
        GAME.DeleteEntity(object)
    end
end

function ScooterSpot:GetScooter()
    local netId <const> = self.scooterNetId

    if not netId or not NetworkDoesNetworkIdExist(netId) then
        return nil
    end

    local vehicle <const> = NetToVeh(netId)

    if vehicle == 0 or not DoesEntityExist(vehicle) then
        return nil
    end

    return vehicle
end

function ScooterSpot:GetMovableScooter()
    local vehicle <const> = self:GetScooter()

    if not vehicle then
        return nil
    end

    if not NetworkHasControlOfEntity(vehicle) then
        if self.mine and GetGameTimer() >= (self.nextControlRequest or 0) then
            self.nextControlRequest = GetGameTimer() + 500
            NetworkRequestControlOfEntity(vehicle)
        end

        return nil
    end

    return vehicle
end

function ScooterSpot:MoveScooter(t, pose)
    local at <const> = m.GetTimes()
    local vehicle <const> = t < at.back and self:GetMovableScooter() or nil

    if not vehicle then
        return
    end

    if Entity(vehicle).state.scooterSpot == nil then
        return
    end

    local anim <const> = CFG.Anim
    local riseReady <const> = t >= (at.door - anim.SpawnAhead)

    local zOffset = anim.FloorZ - anim.BaseSink + anim.SpawnLift - (riseReady and 0.0 or 2.0)
    local x <const>, y <const>, z <const> = m.ToWorld(self.coords, pose.scooter, 0.0, zOffset)

    if not IsEntityPositionFrozen(vehicle) then
        FreezeEntityPosition(vehicle, true)
    end

    SetEntityCoordsNoOffset(vehicle, x, y, z, false, false, false)
    SetEntityHeading(vehicle, self.coords.w)
    SetVehicleEngineOn(vehicle, false, true, true)
end

function ScooterSpot:ReleaseScooter()
    local localVehicle <const> = self:GetScooter()
    if localVehicle then
        SetEntityCollision(localVehicle, true, true)
    end

    local vehicle <const> = self:GetMovableScooter()

    if vehicle and Entity(vehicle).state.scooterSpot ~= nil then
        FreezeEntityPosition(vehicle, false)
        SetVehicleOnGroundProperly(vehicle)
    end
end

function ScooterSpot:Play(requester, scooterNetId, elapsedS)
    if self.destroyed then
        return
    end
    if self.sequence and self.scooterNetId == scooterNetId then
        return
    end

    local at <const> = m.GetTimes()
    local anim <const> = CFG.Anim
    local elapsed <const> = math.max(0.0, tonumber(elapsedS) or 0.0)
    if elapsed >= at.back then
        return
    end

    local startedAt <const> = GetGameTimer() - math.floor(elapsed * 1000.0)
    local seqGen <const> = (self._seqGen or 0) + 1
    self._seqGen = seqGen

    self.sequence = startedAt
    self.scooterNetId = scooterNetId
    self.mine = requester == GetPlayerServerId(PlayerId())

    if elapsed < at.door then
        m:Thread(function()
            while not self.destroyed and self._seqGen == seqGen and GetGameTimer() - startedAt < at.door * 1000 do
                local vehicle <const> = self:GetScooter()

                if vehicle then
                    SetEntityLocallyInvisible(vehicle)
                end

                Wait(0)
            end
        end)
    end

    m:Thread(function()
        local released = false
        local collisionDisabled = false
        local riseReadyAt <const> = at.door - anim.SpawnAhead

        while not self.destroyed and self._seqGen == seqGen do
            local t <const> = (GetGameTimer() - startedAt) / 1000.0

            if t >= at.total then
                break
            end

            local pose <const> = m.GetPose(t)

            if self.objects then
                self:Ensure()
            end

            local localScooter = self:GetScooter()
            if localScooter then
                local wantCollision = t >= riseReadyAt or Entity(localScooter).state.scooterSpot == nil
                if not wantCollision and not collisionDisabled then
                    SetEntityCollision(localScooter, false, false)
                    collisionDisabled = true
                elseif wantCollision and collisionDisabled then
                    SetEntityCollision(localScooter, true, true)
                    collisionDisabled = false
                end
            end

            self:Apply(pose)
            self:MoveScooter(t, pose)

            if not released and t >= at.back then
                released = true
                self:ReleaseScooter()
                collisionDisabled = false
            end

            Wait(self.objects and 0 or 250)
        end

        if collisionDisabled then
            local prevNetId = scooterNetId
            local localScooter = prevNetId and NetworkDoesEntityExistWithNetworkId(prevNetId) and NetToVeh(prevNetId) or nil
            if localScooter and localScooter ~= 0 and DoesEntityExist(localScooter) then
                SetEntityCollision(localScooter, true, true)
            end
        end

        if self._seqGen ~= seqGen then
            return
        end

        self.sequence = nil
        self.scooterNetId = nil
        self.mine = nil

        self:DeleteSequencePieces()
        self:Apply(IDLE_POSE)
    end)
end

function ScooterSpot:Destroy()
    ScooterSpot.Super.Destroy(self)

    self.destroyed = true
    m.spots[self] = nil

    self:DeleteProps()
end

function ScooterSpot.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local coords <const> = clData.coords
    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil

    return ScooterSpot.New(baseNode, clData.name, vector4(coords.x, coords.y, coords.z, coords.w or 0.0), blip)
end

m.ScooterSpot = ScooterSpot
