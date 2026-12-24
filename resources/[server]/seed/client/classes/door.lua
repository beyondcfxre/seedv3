--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CDoor = {
    List = {},
    States = { Unlocked = 0, Locked = 1 }
}

local __instance = {
    __index = CDoor,
    __type = 'CDoor'
}

CDoor.NewInstance = function()
    return setmetatable(EventBase(), __instance)
end

function CDoor.New(doorHash)
    local self = CDoor.NewInstance()

    self.doorHash = doorHash
    CDoor.Init(self)

    return self
end

function CDoor.Init(door)
    CDoor.List[door.doorHash] = door
end

function CDoor.CreatePrompt()
    if CDoor.Prompt then
        return
    end

    CDoor.Prompt = SEED.Classes.Prompt('hold', 'Ouvrir/Fermer la porte', `INPUT_INTERACT_OPTION1`)
    PromptSetPriority(CDoor.Prompt.handle, 0)

    CDoor.Prompt:on('completed', function()
        local door = CDoor.NearestDoor

        if not door then
            return
        end

        SEED.EmitServer('askForDoorStateChange', door.doorHash, not door:IsLocked())
    end)
end

function CDoor.DeletePrompt()
    if not CDoor.Prompt then
        return
    end

    CDoor.Prompt:Delete()
    CDoor.Prompt = nil
end

function CDoor:IsLocked()
    return DoorSystemGetDoorState(self.doorHash) == CDoor.States.Locked
end

function CDoor:Lock()
    IO.Debug(self.doorHash, 'locked')
    DoorSystemSetDoorState(self.doorHash, CDoor.States.Locked)
    DoorSystemSetOpenRatio(self.doorHash, 0.0, true)

    self:emit('locked')
end

function CDoor:Unlock()
    IO.Debug(self.doorHash, 'unlocked')
    DoorSystemSetDoorState(self.doorHash, CDoor.States.Unlocked)

    self:emit('unlocked')
end

setmetatable(CDoor, {
    __index = EventBase,
    __call = function(self, ...)
        return CDoor.New(...)
    end
})

SEED.Classes.CDoor = CDoor
