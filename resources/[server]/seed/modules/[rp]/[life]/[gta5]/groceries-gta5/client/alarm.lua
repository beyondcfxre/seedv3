--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("groceries-gta5")

local netEventMod = Modules.Get("net-event")

local PublicGrocery = m.PublicGrocery

function PublicGrocery:StopAlarm()
    if self.alarmSound then
        StopSound(self.alarmSound)
        ReleaseSoundId(self.alarmSound)

        self.alarmSound = nil
    end

    if self.freeAlarmBank then
        self.freeAlarmBank()
        self.freeAlarmBank = nil
    end
end

function PublicGrocery:PlayAlarm(elapsed)
    if self.alarmSound then
        return
    end

    local coords <const> = self.npc.coords
    local sound <const> = GetSoundId()

    self.alarmSound = sound

    m:Thread(function()
        local freeAlarmBank <const> = SEED.RequestAudioBank("Alarms")

        if self.alarmSound ~= sound then
            freeAlarmBank()

            return
        end

        self.freeAlarmBank = freeAlarmBank

        PlaySoundFromCoord(sound, "Burglar_Bell", coords.x, coords.y, coords.z, "Generic_Alarms", false, 0, false)
    end)

    SEED.SetTimeout((m.StoreAlarmDuration - elapsed) * 1000, function()
        if self.alarmSound == sound then
            self:StopAlarm()
        end
    end)
end

netEventMod:OnNet("groceries:storeAlarm", function(groceryId)
    m.GetGroceryById(groceryId):PlayAlarm(0)

    if m.currentRobbingGroceryId == groceryId then
        GAME.Notification(i18n("groceries_robbery_alarm"))
    end
end)
