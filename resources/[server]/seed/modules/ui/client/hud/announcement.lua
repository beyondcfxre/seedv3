--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ui")

if not IS_GTA5 then
    return
end

local DEFAULT_DURATION <const> = 30000
local ANNOUNCEMENT_GAP <const> = 15000

local queue <const> = {}
local isQueueRunning = false
local gpsCoords = nil
local onCropDone = nil

local function attachGpsKey(announcement)
    if announcement.gps then
        announcement.gpsKey = GAME.TranslateControlInstructionalButton(GetControlInstructionalButton(2, GAME.GetControlHashBinding("context_secondary"), true))
        announcement.gps = nil
    end
end

function m.PushAnnouncement(announcement)
    queue[#queue + 1] = announcement

    if isQueueRunning then
        return
    end

    isQueueRunning = true

    m:Thread(function()
        while #queue > 0 do
            local item <const> = table.remove(queue, 1)

            gpsCoords = item.gps
            attachGpsKey(item)

            PlaySoundFrontend(-1, "Event_Start_Text", "GTAO_FM_Events_Soundset", false)
            m.SendHud({ action = "hud_setAnnouncement", announcement = item })

            Wait((item.duration or DEFAULT_DURATION) + ANNOUNCEMENT_GAP)
        end

        gpsCoords = nil
        isQueueRunning = false
    end)
end

local function endCrop(crop)
    local callback <const> = onCropDone

    onCropDone = nil
    m.vueUi:Unfocus("announcement_crop")

    if callback then
        callback(crop)
    end
end

function m.SetAnnouncementPreview(announcement)
    if announcement then
        attachGpsKey(announcement)
    elseif onCropDone then
        endCrop(nil)
    end

    m.SendHud({ action = "hud_setAnnouncementPreview", announcement = announcement })
end

function m.StartAnnouncementCrop(onDone)
    onCropDone = onDone
    m.vueUi:Focus(true, false, "announcement_crop")
end

m:On("ready", function()
    m.vueUi:on("message", function(data, cb)
        if data.action ~= "hud_announcementCropDone" then
            return
        end

        if onCropDone then
            endCrop(data.crop)
        end

        cb({})
    end)
end)

SEED.OnNet("ui:staffAnnouncement", function(message)
    PlaySoundFrontend(-1, "Event_Start_Text", "GTAO_FM_Events_Soundset", false)
    m.SendHud({ action = "hud_setStaffAnnouncement", announcement = { message = message } })
end)

GAME.GetControl("context_secondary"):on("pressed", function()
    if not gpsCoords then
        return
    end

    SetNewWaypoint(gpsCoords.x, gpsCoords.y)
    m.SendHud({ action = "hud_setAnnouncementGpsSet" })
end)

if DEV then
    SEED.AddCommand("announcement", function(_, args)
        m.PushAnnouncement({
            title = #args > 0 and table.concat(args, " ") or "Soirée VIP Exclusive",
            description = "Rejoignez-nous pour une nuit inoubliable.\nConsommations offertes avant minuit.",
            image = m:GetCfxNuiPath("vue-ui/dist/hud/event-vip.png"),
            brand = {
                name = "Vanilla Unicorn",
                logo = m:GetCfxNuiPath("vue-ui/dist/hud/brand-logo.png")
            },
            location = "Strawberry Ave",
            time = "22:00",
            gps = CPlayer().Coords,
            duration = 30000
        })
    end, {
        help = "Affiche une annonce dans le HUD.",
        params = {
            { name = "titre", help = "Titre de l'annonce", optional = true, spaced = true }
        }
    }, { everyone = true })
end
