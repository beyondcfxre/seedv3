--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local glm = require("glm")

local quat = quat
local glm_abs = glm.abs
local glm_dot = glm.dot
local glm_approx = glm.approx

local glm_up = glm.up()
local glm_right = glm.right()

local DECAL_TYPE_START = 10000
local DECAL_POOL_SIZE = 32
local decalTypeSlots = {}
local handleOwner = {}
local handleTag = {}

local function initDecalPool()
    if #decalTypeSlots > 0 then
        return
    end

    for i = 1, DECAL_POOL_SIZE do
        decalTypeSlots[i] = { used = false, releaseTime = 0 }
    end
end

local function acquireDecalType()
    initDecalPool()

    local oldestIndex = nil
    local oldestTime = math.huge

    for i = 1, DECAL_POOL_SIZE do
        local slot = decalTypeSlots[i]
        if not slot.used and slot.releaseTime < oldestTime then
            oldestTime = slot.releaseTime
            oldestIndex = i
        end
    end

    if oldestIndex then
        local slot = decalTypeSlots[oldestIndex]
        slot.used = true
        return DECAL_TYPE_START + oldestIndex - 1
    end

    return nil
end

local function releaseDecalType(decalType)
    if not decalType then
        return
    end

    local index = decalType - DECAL_TYPE_START + 1
    if index >= 1 and index <= DECAL_POOL_SIZE and decalTypeSlots[index] and decalTypeSlots[index].used then
        UnpatchDecalDiffuseMap(decalType)
        decalTypeSlots[index].used = false
        decalTypeSlots[index].releaseTime = GetGameTimer()
    end
end

local DecalManager = {}

local __instance = {
    __index = DecalManager,
    __type = "DecalManager"
}

function DecalManager.New(dictName, txtName, width, height, debug)
    local self = setmetatable(EventBase(), __instance)

    self.decalType = nil
    self.decals = {}
    self._batchDepth = 0
    self.dictName = dictName
    self.txtName = txtName
    self.width = width
    self.height = height
    self.debug = debug or false

    return self
end

function DecalManager:CreateDecal(pos, surface, size, ownerTag)
    if type(pos) ~= 'vector3' or type(surface) ~= 'vector3' or type(size) ~= 'number' then
        return nil
    end

    local decalEps = 1E-2
    local decalTimeout = -1.0
    local decalForward = -surface
    local decalRight = glm.perpendicular(surface, -glm_up, glm_right)

    local dot_up = glm_dot(surface, glm_up)
    if glm_approx(glm_abs(dot_up), 1.0, decalEps) then
        local camRot = GetFinalRenderedCamRot(2)
        decalRight = quat(camRot.z, glm_up) * glm_right
    end

    local width = self.width * size
    local height = self.height * size

    if not self.decalType then
        self.decalType = acquireDecalType()
        if not self.decalType then
            print("^1[DECALS] Error: No available decal types in pool (max " .. DECAL_POOL_SIZE .. ")^0")
            return nil
        end

        PatchDecalDiffuseMap(self.decalType, self.dictName, self.txtName)

        if self.debug then
            IO.Debug(('Decal acquired decalType %d'):format(self.decalType))
        end
    end

    local decal = AddDecal(self.decalType,
        pos.x, pos.y, pos.z,
        decalForward.x, decalForward.y, decalForward.z,
        decalRight.x, decalRight.y, decalRight.z,
        width, height,
        1.0, 1.0, 1.0, 1.0,
        decalTimeout, true, false, true
    )

    if not decal or decal == 0 then
        if (self._batchDepth or 0) == 0 and #self.decals == 0 and self.decalType then
            releaseDecalType(self.decalType)
            self.decalType = nil
        end
        return nil
    end

    local prevOwner = handleOwner[decal]
    if prevOwner and prevOwner ~= self then
        prevOwner:PruneDeadDecal(decal)
    end
    handleOwner[decal] = self
    handleTag[decal] = ownerTag

    for i = #self.decals, 1, -1 do
        if self.decals[i] == decal then
            table.remove(self.decals, i)
        end
    end
    self.decals[#self.decals + 1] = decal

    if self.debug then
        IO.Debug(('Decal #%d created at %s (type %d)'):format(#self.decals, pos, self.decalType))
    end

    return decal
end

function DecalManager:BeginBatch()
    self._batchDepth = (self._batchDepth or 0) + 1
end

function DecalManager:EndBatch()
    local depth = (self._batchDepth or 1) - 1
    if depth < 0 then
        depth = 0
    end
    self._batchDepth = depth

    if depth == 0 and #self.decals == 0 and self.decalType then
        releaseDecalType(self.decalType)
        self.decalType = nil
    end
end

function DecalManager:IsDecalAlive(decalId, ownerTag)
    if type(decalId) ~= 'number' or decalId == 0 then
        return false
    end
    if handleOwner[decalId] ~= self then
        return false
    end
    if ownerTag ~= nil and handleTag[decalId] ~= ownerTag then
        return false
    end
    local alive = IsDecalAlive(decalId)
    return alive == true or alive == 1
end

function DecalManager:PruneDeadDecal(decalId, ownerTag)
    if handleOwner[decalId] == self then
        if ownerTag ~= nil and handleTag[decalId] ~= ownerTag then
            return
        end
        handleOwner[decalId] = nil
        handleTag[decalId] = nil
    end

    for i = #self.decals, 1, -1 do
        if self.decals[i] == decalId then
            table.remove(self.decals, i)
            break
        end
    end

    if (self._batchDepth or 0) == 0 and #self.decals == 0 and self.decalType then
        releaseDecalType(self.decalType)
        self.decalType = nil
    end
end

function DecalManager:RemoveDecal(decalId, ownerTag)
    local isOwned = handleOwner[decalId] == self
    if isOwned and ownerTag ~= nil and handleTag[decalId] ~= ownerTag then
        return
    end

    for i = #self.decals, 1, -1 do
        if self.decals[i] == decalId then
            if isOwned then
                RemoveDecal(self.decals[i])
                handleOwner[decalId] = nil
                handleTag[decalId] = nil
            end
            table.remove(self.decals, i)

            if self.debug then
                IO.Debug(('Decal #%d removed'):format(decalId))
            end

            break
        end
    end

    if (self._batchDepth or 0) == 0 and #self.decals == 0 and self.decalType then
        if self.debug then
            IO.Debug(('Decal released decalType %d (no more decals)'):format(self.decalType))
        end
        releaseDecalType(self.decalType)
        self.decalType = nil
    end
end

function DecalManager:RemoveAll()
    for i = 1, #self.decals do
        local decalId = self.decals[i]
        if handleOwner[decalId] == self then
            RemoveDecal(decalId)
            handleOwner[decalId] = nil
            handleTag[decalId] = nil
        end
    end

    if self.debug and #self.decals > 0 then
        IO.Debug(('All %d decals removed'):format(#self.decals))
    end

    self.decals = {}
    self._batchDepth = 0

    if self.decalType then
        if self.debug then
            IO.Debug(('Decal released decalType %d'):format(self.decalType))
        end

        releaseDecalType(self.decalType)
        self.decalType = nil
    end
end

setmetatable(DecalManager, {
    __index = EventBase,
    __call = function(self, ...)
        return DecalManager.New(...)
    end
})

SEED.Classes.DecalManager = DecalManager
