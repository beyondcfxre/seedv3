--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')
local Editor = m.Editor
local UiReceivers = Editor.UiReceivers

local screenshot = Modules.Get('screenshot')

UiReceivers['worldEditor_writeBugReport'] = Editor.ServerCbReceiver('writeWorldEditorBugReport', {
    args = { 'description' },
    onError = Editor.UiError,
    onSuccess = function(_, report)
        local Player = CPlayer()
        local coords = GetFinalRenderedCamCoord()
        local street = SEED.GetStreetLabelAtCoord(coords)
        local zone = GetLabelText(GetNameOfZone(coords.x, coords.y, coords.z))

        report.player = ("%s / %d"):format(CPlayer.AccountGetNickname() or Player.Name, Player.ServerID)
        report.location = ("%s, %s (%.2f, %.2f, %.2f)"):format(street, zone, coords.x, coords.y, coords.z)

        return { result = report }
    end,
})

UiReceivers['worldEditor_bugReportTranscribe'] = Editor.ServerCbReceiver('transcribeWorldEditorBugReport', {
    args = { 'audio', 'format' },
    latent = true,
    onError = Editor.UiError,
    onSuccess = function(_, text)
        return { result = text }
    end,
})

UiReceivers['worldEditor_bugReportScreenshot'] = function(_, cb)
    screenshot.UploadScreen({ encoding = 'jpg', quality = 0.85 }, function(url)
        cb({ url = url })
    end)
end
