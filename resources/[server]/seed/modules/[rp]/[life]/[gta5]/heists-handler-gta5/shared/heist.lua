--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('heists-handler-gta5')
local CFG = m:CFG()

local contracts = Modules.Get("contracts-gta5")

local Heist = {}
local __instance = {
    __index = Heist,
    __type = 'Heist'
}

m.heists = {}

if IS_SERVER then
    function Heist:RegisterContract(cfg)
        local contract = contracts.WithConfig(self.contractDefaults, cfg)

        contract.influence = cfg.InfluencePoints

        self.itemsNeeded = contract.items
        self.contract = contract

        contracts.Register(contract)
    end
end

function Heist.New(name, label, blip, interactions, nextLaunchDelay, minCopsToStart, itemsNeeded, contract, contractCfg)
    if IS_SERVER and m.heists[name] then
        IO.Warn('Heist has already been registered', name)
        return nil
    end

    local self = setmetatable(EventBase(), __instance)

    self.name = name
    self.label = label
    self.blip = blip
    self.interactions = interactions
    self.nextLaunchDelay = nextLaunchDelay
    self.nextLaunchTimer = -1
    self.minCopsToStart = not DEV and minCopsToStart or 0
    self.itemsNeeded = itemsNeeded or {}

    if IS_SERVER then
        self:on('shouldRegenerate', function()
            self:StopNotify()
        end)

        if contract then
            contract.id, contract.name, contract.kind = name, contract.name or label, "heist"
            contract.items, contract.reservable = self.itemsNeeded, true
            contract.minCops = function() return self.minCopsToStart end
            contract.adminLabel = label
            contract.reset = function() m.ResetHeist(name) end
            contract.coords = function()
                local coords = self.interactions["start"].ped.coords
                return coords and { coords.xyz } or {}
            end
            self.contractDefaults = contract

            self:RegisterContract(contractCfg)
        end
    end

    m:Emit('heistAdded', self)
    m.heists[self.name] = self

    return self
end

function Heist:Destroy()
    self:emit('destroyed')

    if m.heists[self.name] == self then
        m.heists[self.name] = nil
    end
end

if IS_SERVER then
    function Heist:StopNotify()
        local officers = self.notifiedPoliceOfficers
        if not officers then return end

        m:EmitClients('stopHeistNotify', officers, self.name)
        self.notifiedPoliceOfficers = nil
    end
end

setmetatable(Heist, {
    __index = EventBase,
    __call = function(self, ...)
        return Heist.New(...)
    end
})

m.Heist = Heist