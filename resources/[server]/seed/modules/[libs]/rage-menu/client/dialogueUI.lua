--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('rage-menu')

local DialogueUI = {}
local __instance = {
    __index = DialogueUI,
    __type = "DialogueUI"
}

function DialogueUI.New(dialogues)
    local self = setmetatable({}, __instance)

    self.inProgress = false
    self.dialogues = dialogues
    self.dialogueId = 1
    self.vars = {}

    local screenResX, screenResY = GetActiveScreenResolution()
    local menu = m.CreateMenu('', '', (screenResX * 0.5) - 239, screenResY * 0.85, 'server_assets', 'banner', 255, 255, 255, 255)
        :CanClose(false)
        :DisplayHeader(false)
        :DisplayGlare(false)
        :DisplaySubtitle(false)
        :DisplayNavigation(false)

    menu.CB['UIButton'].onSelected = function(id)
        local introDialogue = self.dialogues[self.dialogueId]
        local introDialogueAnswer = introDialogue.answers[id]

        if introDialogueAnswer.to then
            local to = introDialogueAnswer.to

            if type(to) == 'function' then
                to = to(self)
            end

            for i = 1, #self.dialogues do
                local dialogue = self.dialogues[i]

                if dialogue.id == to then
                    self.dialogueId = i
                end
            end
        elseif introDialogueAnswer.exit then
            local exit = introDialogueAnswer.exit

            if type(exit) == 'function' then
                exit = exit(self)
            end

            self:Stop()
        end
    end

    self.menu = menu

    return self
end

function DialogueUI:SetParent(parentRef)
    self.parent = parentRef
    return self
end

function DialogueUI:Reset()
    self.dialogueId = 1

    if self.pedCam then
        RenderScriptCams(false, true, 3000, true, false, false)
        GAME.DestroyCam(self.pedCam)
        self.pedCam = nil
    end

    return self
end

function DialogueUI:Start(ped)
    if self.inProgress then
        self:Reset()
    else
        self.inProgress = true
    end

    if ped then
        local pedHeadCoords, pedForward = GetPedBoneCoords(ped, 0x796E, 0.0, 0.0, 0.0), GetEntityForwardVector(ped)

        local camCoords = pedHeadCoords + (pedForward * 1.0)
        local cam = GAME.CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', camCoords, vec3(0.0), GetFinalRenderedCamFov(), false, 2)
        PointCamAtPedBone(cam, ped, 0x796E, 0.0, 0.0, 0.0, true)
        SetCamActive(cam, true)
        RenderScriptCams(true, true, 3000, true, false, false)
        self.pedCam = cam
    end

    self.menu:Visible(true)

    CreateThread(function()
        local textColor <const> = { 255, 255, 255, 255 }

        while self.inProgress do
            local introDialogue = self.dialogues[self.dialogueId]
            local _, newLineCount = introDialogue.text:gsub('\n', '')

            GAME.DrawText(introDialogue.text, vec2(0.5, 0.78 - (0.02 * newLineCount)), 0.35, 0, textColor, true)

            m.Draw(function()
                for i = 1, #introDialogue.answers do
                    local introDialogueAnswer = introDialogue.answers[i]
                    m.ButtonItem(i, introDialogueAnswer.text)
                end
            end)

            local pedHeadCoords, pedForward = GetPedBoneCoords(ped, 0x796E, 0.0, 0.0, 0.0), GetEntityForwardVector(ped)
            local camCoords = pedHeadCoords + (pedForward * 1.0)
            SetCamCoord(self.pedCam, camCoords.x, camCoords.y, camCoords.z)

            Wait(0)
        end
    end)

    return self
end

function DialogueUI:Stop()
    self.inProgress = false
    self.menu:Visible(false)
    self:Reset()

    return self
end

function DialogueUI:InProgress()
    return self.inProgress
end

setmetatable(DialogueUI, {
    __call = function(_, ...)
        return DialogueUI.New(...)
    end
})

m.DialogueUI = DialogueUI