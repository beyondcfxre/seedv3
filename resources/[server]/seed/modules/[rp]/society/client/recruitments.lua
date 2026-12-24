--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('society')

local phone = Modules.Get('phone-gta5')

local RECRUITMENTS_REQUEST_TIMEOUT = 10000

local lastRecruitmentsTimeRequests = {}
local cachedRecruitments = {}

function m.GetLastRecruitments(currentSocietyId)
    local currentTimer = GetGameTimer()
    local lastRequest = lastRecruitmentsTimeRequests[currentSocietyId] or 0

    if lastRequest == 0 or (currentTimer - lastRequest) > RECRUITMENTS_REQUEST_TIMEOUT then
        local p = promise.new()

        IO.Debug('Refresh recruitments time from server', currentSocietyId)
        lastRecruitmentsTimeRequests[currentSocietyId] = currentTimer
        m:TriggerServerCallback('getSocietyRecruitments', function(recruitments)
            local phoneNumbers = {}
            local recruitmentByPhoneNumberIdx = {}

            for i = 1, #recruitments do
                local recruitment = recruitments[i]

                if recruitment.phoneNumber then
                    if not recruitment.phoneNumber:find('-') then
                        local phoneNumberIdx = #phoneNumbers + 1
                        phoneNumbers[phoneNumberIdx] = recruitment.phoneNumber
                        recruitmentByPhoneNumberIdx[phoneNumberIdx] = recruitment
                    else
                        recruitment.phoneNumberFormatted = recruitment.phoneNumber
                        recruitment.phoneNumber = recruitment.phoneNumber:gsub('-', '')
                    end
                end
            end

            local phoneNumbersFormatted = phone and phone.FormatNumber(phoneNumbers) or phoneNumbers

            for i = 1, #phoneNumbers do
                local phoneNumber = phoneNumbers[i]
                local recruitment = recruitmentByPhoneNumberIdx[i]

                if recruitment then
                    recruitment.phoneNumberFormatted = phoneNumbersFormatted[i]
                end
            end

            cachedRecruitments[currentSocietyId] = recruitments
            p:resolve()
        end, currentSocietyId)

        Citizen.Await(p)
    end

    return cachedRecruitments[currentSocietyId] or {}
end

function m.ForgetRecruitment(societyId, recruitmentId)
    local recruitments = cachedRecruitments[societyId]
    if not recruitments then
        return
    end

    for i = #recruitments, 1, -1 do
        if recruitments[i].id == recruitmentId then
            table.remove(recruitments, i)
            break
        end
    end
end

local READ_RECRUITMENTS_KVP_KEY = "societyReadRecruitments"
function m.GetReadRecruitmentIds()
    local kvpKey = CPlayer.GetCharacterExclusiveKvpKey(READ_RECRUITMENTS_KVP_KEY)
    if not kvpKey then
        return {}
    end

    local raw = GetResourceKvpString(kvpKey)
    return raw and json.decode(raw) or {}
end

function m.MarkRecruitmentAsRead(recruitmentId)
    local kvpKey = CPlayer.GetCharacterExclusiveKvpKey(READ_RECRUITMENTS_KVP_KEY)
    if not kvpKey then
        return
    end

    local readIds = m.GetReadRecruitmentIds()
    for i = 1, #readIds do
        if readIds[i] == recruitmentId then
            return
        end
    end

    readIds[#readIds + 1] = recruitmentId
    SetResourceKvp(kvpKey, json.encode(readIds))
end

function m.MarkRecruitmentAsUnread(recruitmentId)
    local kvpKey = CPlayer.GetCharacterExclusiveKvpKey(READ_RECRUITMENTS_KVP_KEY)
    if not kvpKey then
        return
    end

    local readIds = m.GetReadRecruitmentIds()
    for i = #readIds, 1, -1 do
        if readIds[i] == recruitmentId then
            table.remove(readIds, i)
            SetResourceKvp(kvpKey, json.encode(readIds))
            return
        end
    end
end