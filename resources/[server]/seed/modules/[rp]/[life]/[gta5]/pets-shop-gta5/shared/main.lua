--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("pets-shop-gta5")
local CFG = m:CFG()

local worldEditorMod = Modules.Get('world-editor')

local function isPetNameValid(str)
    return (str:find("[%wéèàÉ]+")) ~= nil and (str:find("^[%wéèàÉ_' ]+$")) ~= nil
end

function m.RetrievePetCfg(petUid)
    local manager = IS_SERVER and worldEditorMod.WorldRoot:GetNodeManager('pets-shop-pets') or worldEditorMod.GetNodeManager('pets-shop-pets')
    if not manager then
        return nil
    end

    for _, node in pairs(manager:GetAllNodes()) do
        if node.uniqueId == petUid then
            return node
        end
    end

    return nil
end

function m.IsPetModel(model)
    for i = 1, #CFG.Pets do
        if ujoaat(CFG.Pets[i].model) == model then
            return true
        end
    end

    return false
end

function m.ValidatePetName(petNameStr)
    if not petNameStr or #petNameStr <= 0 then
        return false
    end
    if #petNameStr < CFG.MinPetNameLength or #petNameStr > CFG.MaxPetNameLength then
        return false
    end
    if not isPetNameValid(petNameStr) then
        return false
    end
    return true
end