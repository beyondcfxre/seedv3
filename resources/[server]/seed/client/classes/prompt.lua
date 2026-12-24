--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not IS_RDR3 then
    return
end

local Prompt = { list = {}, toRemove = {} }
local __instance = {
    __index = Prompt,
    __type = 'Prompt'
}

function Prompt.New(type, text, control, linkedEntity)
    local self = setmetatable(EventBase(), __instance)

    self.type = type
    self.handle = -1
    self.text = text
    self.control = control
    self.group = -1
    self.visible = true
    self.enabled = true

    if self.type == 'hold' then
        self.holdDuration = 1000
    elseif self.type == 'mash' then
        self.mashes = 2
        self.resistance = 0.0
    end

    if not linkedEntity then
        self:Create()
    else
        self.linkedEntity = linkedEntity
    end

    self.promptId = #Prompt.list + 1
    Prompt.list[self.promptId] = self

    return self
end

function Prompt:Create()
    self.handle = PromptRegisterBegin()
    IO.Debug(('Prompt created (handle: %s)'):format(self.handle))

    PromptSetText(self.handle, CreateVarString(10, 'LITERAL_STRING', self.text))
    PromptSetControlAction(self.handle, self.control)

    if self.type == 'standard' then
        PromptSetStandardMode(self.handle, true)
        PromptSetPriority(self.handle, 2)
    elseif self.type == 'hold' then
        PromptSetHoldMode(self.handle, self.holdDuration)
    elseif self.type == 'mash' then
        PromptSetMashMode(self.handle, self.mashes)
    end

    if self.linkedEntity then
        local groupId = PromptGetGroupIdForTargetEntity(self.linkedEntity)
        self:SetGroup(groupId)
    end

    PromptSetEnabled(self.handle, self.enabled)
    PromptSetVisible(self.handle, self.visible)

    if self.group ~= -1 then
        PromptSetGroup(self.handle, self.group)
    end

    if self.type == 'hold' then
        PromptSetHoldMode(self.handle, self.holdDuration)
    elseif self.type == 'mash' then
        if not self.resistance then
            PromptSetMashMode(self.handle, self.mashes)
        else
            PromptSetMashWithResistanceMode(self.handle, self.mashes, self.resistance, 0.0)
        end
    end

    if self.urgentPulsing then
        PromptSetUrgentPulsingEnabled(self.handle, true)
    end

    PromptRegisterEnd(self.handle)
end

function Prompt:SetEnabled(enabled)
    self.enabled = enabled

    if self.handle ~= -1 then
        PromptSetEnabled(self.handle, enabled)
    end
end

function Prompt:SetVisible(visible)
    self.visible = visible

    if self.handle ~= -1 then
        PromptSetVisible(self.handle, visible)
    end
end

function Prompt:SetText(text)
    self.text = text

    if self.handle ~= -1 then
        PromptSetText(self.handle, CreateVarString(10, 'LITERAL_STRING', self.text))
    end
end

function Prompt:SetGroup(group)
    self.group = group

    if self.handle ~= -1 then
        PromptSetGroup(self.handle, group)
    end
end

function Prompt:SetHoldDuration(duration)
    if self.type ~= 'hold' or duration == self.holdDuration then
        return
    end

    self.holdDuration = duration

    if self.handle ~= -1 then
        PromptSetHoldMode(self.handle, self.holdDuration)
    end
end

function Prompt:SetMashModeMashes(mashes, resistance)
    if self.type ~= 'mash' or mashes == self.mashes then
        return
    end

    self.mashes = mashes
    self.resistance = resistance

    if self.handle ~= -1 then
        if not resistance then
            PromptSetMashMode(self.handle, self.mashes)
        else
            PromptSetMashWithResistanceMode(self.handle, self.mashes, resistance, 0.0)
        end
    end
end

function Prompt:SetUrgentPulsing(enabled)
    self.urgentPulsing = enabled

    if self.handle ~= -1 then
        PromptSetUrgentPulsingEnabled(self.handle, self.urgentPulsing)
    end
end

function Prompt:Delete(temporary)
    if self.handle ~= -1 then
        PromptDelete(self.handle)
        IO.Debug(('Prompt deleted (handle: %s)'):format(self.handle))
        self.handle = -1
    end

    if not temporary then
        Prompt.toRemove[#Prompt.toRemove + 1] = self.promptId
    end
end

function Prompt:IsCompleted()
    if self.handle == -1 then
        return false
    end

    local completed = false

    if self.type == 'standard' then
        completed = PromptHasStandardModeCompleted(self.handle, 0)
    elseif self.type == 'hold' then
        completed = PromptHasHoldModeCompleted(self.handle)
    elseif self.type == 'mash' then
        completed = PromptHasMashModeCompleted(self.handle)
    end

    return completed
end

SEED.Thread(function()
    local ignoreCompleteEvent = {}

    while true do
        Wait(0)

        for _, prompt in pairs(Prompt.list) do
            if prompt.handle ~= -1 and not ignoreCompleteEvent[prompt.handle] and prompt:IsCompleted() then
                ignoreCompleteEvent[prompt.handle] = true

                SEED.Thread(function()
                    prompt:emit('completed')

                    while prompt:IsCompleted() do
                        Wait(0)
                    end

                    ignoreCompleteEvent[prompt.handle] = false
                end)
            end
        end

        for i = 1, #Prompt.toRemove do
            local promptId = Prompt.toRemove[i]

            if Prompt.list[promptId] then
                Prompt.list[promptId] = nil
            end

            Prompt.toRemove[i] = nil
        end
    end
end)

SEED.Thread(function()
    while true do
        Wait(2000)

        local playerCoords = CPlayer().Coords

        for _, prompt in pairs(Prompt.list) do
            if prompt.linkedEntity then
                local entityCoords = GetEntityCoords(prompt.linkedEntity)
                local entityDistanceValid = #(playerCoords - entityCoords) <= 20.0

                if prompt.handle == -1 then
                    if entityDistanceValid then
                        prompt:Create()
                    end
                elseif not entityDistanceValid then
                    prompt:Delete(true)
                end
            end
        end
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= CURRENT_RESOURCE then
        return
    end

    for _, prompt in pairs(Prompt.list) do
        prompt:Delete()
    end
end)

setmetatable(Prompt, {
    __index = EventBase,
    __call = function(self, ...)
        return Prompt.New(...)
    end
})

SEED.Classes.Prompt = Prompt
