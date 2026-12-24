--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')

local rageMenu = Modules.Get('rage-menu')

local SCAN_DELAY <const> = 250
local SCAN_DISTANCE <const> = 80.0
local DEFAULT_RADIUS <const> = 3.0

local function findNodeAround(options)
    local manager = m.GetNodeManager(options.nodeType)
    if not manager then
        return nil
    end

    local ped = CPlayer().Ped
    local playerCoords = GetEntityCoords(ped)
    local playerInterior = GetInteriorFromEntity(ped)

    local nearest, nearestDistance = nil, nil

    for _, node in pairs(manager:GetAllNodes()) do
        local coords = node.coords
        local distance = coords and #(playerCoords - coords) or math.huge

        if distance <= SCAN_DISTANCE then
            local nodeInterior = GetInteriorAtCoords(coords.x, coords.y, coords.z)

            local npcCoords = nodeInterior == 0 and node.npc and node.npc.coords

            if npcCoords then
                nodeInterior = GetInteriorAtCoords(npcCoords.x, npcCoords.y, npcCoords.z)
            end

            local inside

            if not node.forceRadius and nodeInterior ~= 0 and playerInterior ~= 0 then
                inside = nodeInterior == playerInterior
            else
                inside = distance <= (node.radius or options.fallbackRadius or DEFAULT_RADIUS)
            end

            if inside and (not nearestDistance or distance < nearestDistance) then
                nearest, nearestDistance = node, distance
            end
        end
    end

    return nearest
end

local function canActNow()
    if IsNuiFocused() or SEED.Classes.xMenu.IsAnyMenuOpened() then
        return false
    end

    local ped = CPlayer().Ped

    return not CPlayer().Dead and not IsPedInAnyVehicle(ped, false) and not IsPedRagdoll(ped)
end

function m.RegisterInteriorEntry(options)
    local hint = nil
    local hintHasContext = false

    local armed = false
    local requested = nil

    GAME.GetControl('context_primary'):on('pressed', function()
        if armed then
            requested = true
        end
    end)

    for i = 1, #(options.extras or {}) do
        local extra <const> = options.extras[i]
        local extraControl <const> = GAME.GetControl(extra.control)

        assert(extraControl, 'RegisterInteriorEntry: no control ' .. tostring(extra.control))

        extraControl:on('pressed', function()
            if armed then
                requested = extra
            end
        end)
    end

    local function setHint(visible, withContext)
        if not hint then
            if not visible then
                return
            end

            hint = rageMenu.InstructionalButton.New()

            for i = 1, #(options.extras or {}) do
                hint:Add(options.extras[i].label(), options.extras[i].control)
            end

            hintHasContext = false
        end

        if visible and withContext ~= hintHasContext then
            if withContext then
                hint:Add(options.label(), 'context_primary', 1)
            else
                hint:Remove(nil, 'context_primary')
            end

            hintHasContext = withContext == true
        end

        hint:Visible(visible)
    end

    m:Thread(function()
        local node, lastScan, allowed = nil, 0, false

        while true do
            local now = GetGameTimer()

            if now - lastScan >= SCAN_DELAY then
                lastScan = now
                node = findNodeAround(options)
                allowed = node ~= nil and (not options.canUse or options.canUse(node))
            end

            if node and allowed and canActNow() and not (options.isBusy and options.isBusy()) then
                local ownsContext <const> = not GAME.HasFocusedPrompt()

                setHint(true, ownsContext)
                hint:Draw()

                local pressed <const> = requested
                requested = nil
                armed = true

                if pressed == true then
                    if ownsContext then
                        armed = false
                        setHint(false)
                        options.onSelect(node)
                    end
                elseif pressed then
                    armed = false
                    setHint(false)
                    pressed.onSelect(node)
                end

                Wait(0)
            else
                armed = false
                requested = nil
                setHint(false)
                Wait(node and 100 or SCAN_DELAY)
            end
        end
    end)
end
