--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local Command = {}
local __instance = {
    __index = Command,
    __type = 'Command'
}

function Command.New(name, handler, suggestion, permissions)
    local self = setmetatable({}, __instance)

    self.name = name
    self.handler = handler

    if type(permissions) == 'table' then
        self.permissions = {
            console = toboolean(permissions.console),
            permission = permissions.permission,
            isOwner = toboolean(permissions.isOwner),
            everyone = toboolean(permissions.everyone),
            noStaffMode = toboolean(permissions.noStaffMode)
        }
    else
        if IS_SERVER then
            self.permissions = {
                console = true
            }
        else
            self.permissions = {
                console = true,
                everyone = true
            }
        end
    end

    if type(suggestion) == 'table' then
        self.suggestion = {
            help = type(suggestion.help) == 'string' and suggestion.help or '',
            params = type(suggestion.params) == 'table' and suggestion.params or {},
            rawArgs = toboolean(suggestion.rawArgs)
        }
    end

    return self
end

function Command:GetArgumentsCountNeeded()
    if self.suggestion?.params then
        local count = 0

        for i = 1, #self.suggestion.params do
            local param = self.suggestion.params[i]
            if not param.optional then
                count = count + 1
            end
        end

        return count
    end

    return 0
end

function Command:CheckArguments(argsGiven)
    local argumentsCountNeeded = self:GetArgumentsCountNeeded()

    if argumentsCountNeeded > 0 then
        local argsGivenCount = #argsGiven

        if argsGivenCount < argumentsCountNeeded then
            return false
        end

        if argsGivenCount > argumentsCountNeeded then
            local lastParam = self.suggestion.params[#self.suggestion.params]
            if not lastParam.spaced and not lastParam.optional then
                return false
            end
        end
    end

    return true
end

function Command:CanConsoleRun()
    return self.permissions.console
end

function Command:CanAPlayerRun()
    return self.permissions.everyone or self.permissions.permission ~= nil or self.permissions.isOwner
end

if IS_SERVER then
    function Command:CanPlayerRun(player)
        if self.permissions.everyone then
            return true
        end

        if self.permissions.isOwner and player:IsOwner() then
            return true
        end

        if self.permissions.permission and player:HasPermission(self.permissions.permission) then
            return true
        end

        return false
    end
else
    function Command:CanPlayerRun(player)
        if self.permissions.everyone then
            return true
        end

        if self.permissions.isOwner and player.IsOwner() then
            return true
        end

        if self.permissions.permission and player.HasPermission(self.permissions.permission) then
            return true
        end

        return false
    end
end

function Command:Run(playerId, args, player, reply)
    return self.handler(playerId, args, player, reply)
end

setmetatable(Command, {
    __call = function(self, ...)
        return Command.New(...)
    end
})

SEED.Classes.Command = Command
