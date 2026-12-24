--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("illegal-core-gta5")

m:LoadConfigs({
    CrewInvitationPolicy = m.CrewInvitationPolicy
})

local CFG = m:CFG()

m.CrewsMode = CFG.CrewsMode

if m.CrewsMode ~= 'organization' and m.CrewsMode ~= 'simple-crews' then
    IO.Warn(("illegal-core-gta5: unknown CrewsMode '%s', falling back to 'organization'"):format(tostring(m.CrewsMode)))
    m.CrewsMode = 'organization'
end

local eco = Modules.Get('economy')

m.LOCKPICK_PROOF_LEVEL = 4
m.ADVANCED_LOCKPICK_KIT = 'advanced_lockpick'

local NO_PROTECTION_LOCKPICK <const> = { maxAttempts = 3, baits = 0, baitingChance = 3, gap = 10 }

function m.GetAntiLockpickLevel(installedLevel, proofUntil, now)
    if proofUntil and proofUntil > now then
        return m.LOCKPICK_PROOF_LEVEL
    end

    return installedLevel or 0
end

function m.GetLockpickParams(level)
    if level <= 0 then
        return NO_PROTECTION_LOCKPICK
    end

    if level >= m.LOCKPICK_PROOF_LEVEL then
        return nil
    end

    return CFG.AntiLockpickLevels[level]
end

if IS_SERVER then
    function m.GetStolenVehicleSalePrice(vehicleModel)
        local vehicleValue = eco.SA(Modules.Get('vehicle').GetVehicleModelMonetaryValue(vehicleModel), eco.AT.MIXED)

        return math.min(math.floor(vehicleValue * CFG.VehicleBuyer.PayRate), CFG.VehicleBuyer.MaxPay)
    end
end

if m.CrewsMode ~= 'organization' then
    return
end

local colours = Modules.Get("colours")

m.factions = {}

for i = 1, #CFG.Factions do
    local factionCfg <const> = CFG.Factions[i]
    local faction <const> = m.Faction(factionCfg.id, factionCfg.label, factionCfg.influence)
    m.factions[faction:GetId()] = faction
end

function m.GetLabelCrewTag(label)
    if type(label) ~= 'string' then
        return 'CREW'
    end

    local normalized = label:upper():gsub('[^%w]', '')
    if normalized == '' then
        return 'CREW'
    end

    return normalized:sub(1, 4)
end

local function ensurePositions(orgDataPositions)
    for i = 1, #CFG.Positions do
        local cfgPosition <const> = CFG.Positions[i]
        if cfgPosition.isMandatory and not orgDataPositions[cfgPosition.id] then
            return false
        end
    end

    return true
end

function m.GetCrewCreationCost(factionInfluence)
    local crewBaseCreationCost = eco.SA(CFG.CrewBaseCreationCost, eco.AT.MIXED)
    return math.floor(crewBaseCreationCost * factionInfluence)
end

function m.GetIndependentCreationCost()
    return math.floor(CFG.IndependentCreationCost or 1600000)
end

function m.IsLabelValid(str)
    if not str or str == '' then return false end
    return (str:find("[%wéèàÉ]+")) ~= nil and (str:find("^[%wéèàÉ_' ]+$")) ~= nil
end

function m.IsOrgDataInvalid(orgData)
    if not orgData.label then
        return 0x1
    end

    if not orgData.capacity or orgData.capacity < 0 then
        return 0x2
    end

    if not orgData.label or not m.IsLabelValid(orgData.label) then
        return 0x3
    end

    if #orgData.label > CFG.OrgMaxLabelLength then
        return 0x4
    end

    if not ensurePositions(orgData.positions) then
        return 0x5
    end

    if not orgData.colourIndex or not colours.GetColour(orgData.colourIndex) then
        return 0x9
    end

    if not orgData.recruiterModel then
        return 0xA
    end

    if not IS_SERVER then
        local recruiterHash = GetHashKey(orgData.recruiterModel)
        if not IsModelValid(recruiterHash) or not IsModelAPed(recruiterHash) then
            return 0xA
        end
    end

    if IS_SERVER then
        local factionCfg <const> = CFG.Factions[orgData.factionIndex]
        if not factionCfg then
            return 0x6
        end
    end
end 