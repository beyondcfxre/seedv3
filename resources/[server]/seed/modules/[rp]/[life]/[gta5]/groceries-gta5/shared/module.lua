--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('groceries-gta5')

local worldEditorMod = Modules.Get('world-editor')

m.GrocerySyncDistance = 40.0
m.StoreAlarmDuration = 30

m.ClerkStates = {
    IDLE = "idle",
    HELD_UP = "heldUp",
    ATTACKING = "attacking",
    FLED = "fled",
    DEAD = "dead",
}

m.TillHitsNeeded = 5
m.TillMaxMisses = 3
m.TillGameMinTime = 3000
m.TillLootMinTime = 9000

m.StrikeKinds = {
    HIT = "hit",
    SMASH = "smash",
    MISS = "miss",
}

function m.GroceryNetEventId(groceryId)
    return ('grocery:%s'):format(groceryId)
end

function m.GetGroceryById(id)
    local manager = IS_SERVER and worldEditorMod.WorldRoot:GetNodeManager('groceries') or worldEditorMod.GetNodeManager('groceries')
    return manager and manager:GetNode(id) or nil
end