--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('photomatons-gta5')
local CFG = m:CFG()

local STREAMING_DISTANCE <const> = 100.0

local worldEditorMod = Modules.Get('world-editor')

local entityStreamer = Modules.Get('entity-streamer')

local target = Modules.Get('target')

local PROMPT_TEXT <const> = i18n('photomatons_use')

local PublicPhotomaton = m.PublicPhotomaton

function PublicPhotomaton.New(baseNode, coords, blip)
    local self = PublicPhotomaton:Adopt(baseNode)
    self.coords = coords
    self.blip = blip

    self:Spawn()

    return self
end

function PublicPhotomaton:Spawn()
    local booth <const> = self.coords

    if CFG.SpawnProps then
        self.streamableEntity = entityStreamer.StreamableEntity(rageE.EntityType.Object, CFG.PropModel, booth.xyz)
        self.streamableEntity:SetStreamingDistance(STREAMING_DISTANCE)

        self.streamableEntity.noOffset = true

        self.streamableEntity:on('streamedIn', function(object)
            SetEntityHeading(object, booth.w)
            FreezeEntityPosition(object, true)
        end)
    end

    self.zone = target.Circle({
        coords = m.OffsetFromBooth(booth, CFG.InteractionOffset),
        radius = CFG.InteractionDistance
    }, { mode = 'prompt' })

    self.zone:ShowWhen(function()
        return CPlayer().OnFoot
    end)

    self.zone:AddOption(PROMPT_TEXT):on('select', function()
        m:ThreadNow(function()
            m.UsePhotomaton(self)
        end)
    end)
end

function PublicPhotomaton:Destroy()
    PublicPhotomaton.Super.Destroy(self)

    if self.streamableEntity then
        self.streamableEntity:Delete()
        self.streamableEntity = nil
    end

    if self.zone then
        self.zone:Destroy()
        self.zone = nil
    end
end

function PublicPhotomaton.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local coords = clData.coords
    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil

    return PublicPhotomaton.New(baseNode, vector4(coords.x, coords.y, coords.z, coords.w or 0.0), blip)
end