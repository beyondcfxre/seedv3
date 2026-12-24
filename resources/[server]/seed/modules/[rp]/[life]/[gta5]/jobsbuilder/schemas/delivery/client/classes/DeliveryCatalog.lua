--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local DeliveryCatalog = m.DeliveryCatalog

function DeliveryCatalog.New(baseNode, category, items, societies)
    local self = DeliveryCatalog:Adopt(baseNode)
    self.category = category
    self.items = items or {}
    self.societies = societies or {}
    return self
end

function DeliveryCatalog.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    return DeliveryCatalog.New(baseNode, clData.category, clData.items, clData.societies)
end

m.DeliveryCatalog = DeliveryCatalog