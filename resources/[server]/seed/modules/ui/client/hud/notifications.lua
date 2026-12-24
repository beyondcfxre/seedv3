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

local NOTIFICATION_DEFAULT_DURATION <const> = 10000
local notificationsIID = IID.NewFactory()

local heldIds = {}

local function deliver(payload, freeDict)
    local id <const> = payload.id
    heldIds[id] = true

    m.DeliverWhenSpawned(function()
        if heldIds[id] then
            heldIds[id] = nil
            m.SendHud(payload)
        end

        if freeDict then
            freeDict()
        end
    end)
end

---@diagnostic disable-next-line: duplicate-set-field
function SEED.Notification(msg, flash, saveToBrief, hudColorIndex, canBeRepeated, duration)
    local id <const> = notificationsIID:NextId()

    deliver({
        action = "addNotification",
        id = id,
        simple = true,
        description = SEED.TryTranslateFromServer(msg),
        duration = duration or NOTIFICATION_DEFAULT_DURATION,
        canBeRepeated = canBeRepeated
    })

    return id
end

exports("game_Notification", SEED.Notification)

---@diagnostic disable-next-line: duplicate-set-field
function SEED.AdvancedNotification(sender, subject, msg, textureDict, iconType, flash, saveToBrief, hudColorIndex, canBeRepeated, duration, links)
    local id <const> = notificationsIID:NextId()

    local freeDict = nil
    local startsWith = Utils.String.StartsWith

    if
        textureDict and
        not startsWith(textureDict, "http://") and
        not startsWith(textureDict, "https://") and
        not startsWith(textureDict, "data:image/") and
        not startsWith(textureDict, "data:video/")
    then
        freeDict = SEED.RequestStreamedTextureDict(textureDict)
    end

    deliver({
        action = "addNotification",
        id = id,
        title = sender and SEED.TryTranslateFromServer(sender) or i18nU("message"),
        overline = subject and SEED.TryTranslateFromServer(subject) or i18n("general"),
        description = SEED.TryTranslateFromServer(msg),
        duration = duration or NOTIFICATION_DEFAULT_DURATION,
        icon = freeDict and ("https://nui-img/%s/%s"):format(textureDict, textureDict) or textureDict,
        canBeRepeated = canBeRepeated,
        links = links
    }, freeDict)

    return id
end

---@diagnostic disable-next-line: duplicate-set-field
function SEED.RemoveNotification(id)
    if heldIds[id] then
        heldIds[id] = nil
        return
    end

    m.SendHud({ action = "removeNotification", id = id })
end
