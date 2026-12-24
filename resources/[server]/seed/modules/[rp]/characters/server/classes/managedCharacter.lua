--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local ManagedCharacter = {}
local __instance = {
    __index = ManagedCharacter,
    __type = 'ManagedCharacter',
}

function ManagedCharacter.New(document)
    return setmetatable({ document = document }, __instance)
end

setmetatable(ManagedCharacter, {
    __call = function(_, ...)
        return ManagedCharacter.New(...)
    end,
})

function ManagedCharacter:GetDocument()
    return self.document
end

function ManagedCharacter:GetId()
    return self.document.id
end

function ManagedCharacter:GetSlot()
    return tonumber(self.document.slot) or 0
end

function ManagedCharacter:GetFullName()
    local fullName = ('%s %s'):format(self.document.firstname or '', self.document.lastname or '')

    return fullName:gsub('^%s+', ''):gsub('%s+$', '')
end

function ManagedCharacter:IsDeleted()
    return self.document.deletedAt ~= nil or self.document.wipe_at ~= nil or self.document.wipeAt ~= nil
end

function ManagedCharacter:IsPlayable()
    return not self:IsDeleted() and self.document.skin ~= nil
end

function ManagedCharacter:GetAge()
    local day, month, year = tostring(self.document.dob or ''):match('^(%d+)/(%d+)/(%d+)$')

    if not day then
        return tonumber(self.document.age) or 0
    end

    local today = os.date('*t')
    local age = today.year - tonumber(year)

    if today.month < tonumber(month) or (today.month == tonumber(month) and today.day < tonumber(day)) then
        age = age - 1
    end

    return math.max(0, age)
end

function ManagedCharacter:GetCurrency(currencyName)
    local currencies = self.document.currencies or {}
    local currency = currencies[currencyName]

    if type(currency) == 'table' then
        return tonumber(currency.amount) or 0
    end

    return tonumber(currency) or 0
end

local function firstSociety(document)
    local societies = document.societies

    if type(societies) ~= 'table' then
        return nil
    end

    local first = societies[1]

    if type(first) == 'table' then
        return first
    end

    for _, society in pairs(societies) do
        if type(society) == 'table' then
            return society
        end
    end

    return nil
end

function ManagedCharacter:GetUnlockedJutsusCount()
    if tonumber(self.document.unlockedJutsusCount) then
        return tonumber(self.document.unlockedJutsusCount)
    end

    local jutsus = self.document.ninjaUnlockedJutsus
    local count = 0

    if type(jutsus) == 'table' then
        for _, unlocked in pairs(jutsus) do
            if unlocked then
                count = count + 1
            end
        end
    end

    return count
end

function ManagedCharacter:ToClientSummary()
    local document = self.document
    local society = firstSociety(document)
    local cash = self:GetCurrency('cash')
    local bank = self:GetCurrency('bank')

    if bank == 0 then
        bank = tonumber(document.bank) or 0
    end

    local job = document.job
    if type(job) ~= 'table' then
        job = society and { label = society.label or society.name or '' } or { label = '' }
    end

    local crew = document.crew
    if type(crew) ~= 'table' then
        crew = { label = document.crewLabel or '' }
    end

    return {
        id = document.id,
        slotId = self:GetSlot(),
        firstname = document.firstname,
        lastname = document.lastname,
        dob = document.dob,
        age = self:GetAge(),
        gender = document.gender,
        height = document.height,
        pob = document.pob,
        skin = document.skin,
        playTime = tonumber(document.playTime) or 0,
        cash = cash,
        bank = bank,
        money = cash + bank,
        job = job,
        crew = crew,
        surgeryAvailable = document.surgeryAvailable == true and document.skin ~= nil,
        clan = document.clan,
        ninjaRank = document.ninjaRank,
        ninjaRankName = document.ninjaRankName,
        unlockedJutsusCount = self:GetUnlockedJutsusCount(),
        skillLevel = document.skillLevel,
        element = document.ninjaMainElement or document.element,
        photoUrl = document.photoUrl,
        wipe_at = document.wipeAt or document.deletedAt,
    }
end

function ManagedCharacter:ToClientCharacter()
    return Utils.Table.DeepClone(self.document)
end

function SEED.GetManagedCharacter(document)
    return ManagedCharacter(document)
end

local m = iAm('characters')

m.ManagedCharacter = ManagedCharacter
