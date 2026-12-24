--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if (Modules.Get('illegal-core-gta5') or {}).CrewsMode ~= 'organization' then
    return
end

local m = iAm("illegal-core-gta5")
local CFG = m:CFG()

local target = Modules.Get("target")

local inventory = Modules.Get("inventory")

local colours = Modules.Get("colours")

local orgBlips = {}

local orgZones = {}

local function openCurrentCrewInventory(zoneId)
    local currentCrew <const> = m.GetCurrentCrew()

    inventory.OpenInventory({
        target = {
            id = currentCrew.inventoryId,
            name = i18n("illegal_core_crew_chest")
        },
        hooks = {
            ["removeTargetItem"] = function(data, cb)
                m:EmitServer("getCrewChestItem", zoneId, currentCrew.id, data.name, data.amount, data.uniqueId, data.toSlot, data.fromSlot)
                cb()
            end,
            ["addTargetItem"] = function(data, cb)
                m:EmitServer("putCrewChestItem", zoneId, currentCrew.id, data.name, data.amount, data.uniqueId, data.toSlot, data.fromSlot)
                cb()
            end,
            ["dropTargetItem"] = function(data, cb)
                m:EmitServer("dropCrewChestItem", zoneId, currentCrew.id, data.name, data.amount, data.uniqueId, data.fromSlot)
                cb()
            end,
            ["pickupToTarget"] = function(data, cb)
                m:EmitServer("putCrewChestLoot", zoneId, currentCrew.id, data.lootId, data.toSlot)
                cb()
            end
        }
    })
end

function m.InitZones(clCrew, organisation)
    if not organisation then
        return
    end

    local colour <const> = colours.GetColour(organisation.colourIndex)

    for i = 1, #CFG.Positions do
        local cfgPosition <const> = CFG.Positions[i]
        local orgPositionDef <const> = organisation.positions[cfgPosition.id]

        if not orgPositionDef or (cfgPosition.principalOnly and not clCrew.isPrincipal) or (cfgPosition.id == 'recruiter' and not CFG.RecruiterNpcs) then
            goto continue
        end

        local blip = GAME.RegisterBlip(orgPositionDef)
        blip:SetSprite(cfgPosition.blipSprite)
        blip:SetName(("%s - %s"):format(organisation.label, cfgPosition.label))
        blip:SetColour(colour.blipColour)
        blip:Init()
        orgBlips[#orgBlips + 1] = blip

        if not cfgPosition.hasInteraction then
            goto continue
        end

        local zone = target.Circle({ coords = orgPositionDef.xyz, radius = 1.0 }, {
            mode = 'prompt',
            marker = {
                type = 25,
                colour = colour.rgbFormat
            }
        })

        zone:AddOption(cfgPosition.helpText or i18n("interact")):on('select', function()
            m:Emit("interactZone", cfgPosition.id)
        end)

        zone.positionId = cfgPosition.id
        orgZones[#orgZones + 1] = zone

        :: continue ::
    end
end

function m.DeleteZones()
    for i = 1, #orgBlips do
        local orgBlip <const> = orgBlips[i]
        orgBlip:Remove()
    end

    for i = 1, #orgZones do
        local orgZone <const> = orgZones[i]
        orgZone:Destroy()
    end

    table.wipe(orgBlips)
    table.wipe(orgZones)
end

m:On("interactZone", function(zoneId)
    if zoneId == "stash" then
        openCurrentCrewInventory(zoneId)
    end
end)