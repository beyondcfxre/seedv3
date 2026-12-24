--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("polyzone")

local rageMenu = Modules.Get('rage-menu')

local function handleInput(useZ, heading, length, width)
    if not useZ then
        local scaleDelta, headingDelta = 0.2, 5

        local ctrlControl <const> = 36
        DisableControlAction(0, ctrlControl, true)

        if IsDisabledControlPressed(0, ctrlControl) then
            scaleDelta, headingDelta = 0.05, 1
        end

        local scrollDownControl <const> = 81
        DisableControlAction(0, scrollDownControl, true)

        if IsDisabledControlJustPressed(0, scrollDownControl) then
            if IsControlPressed(0, 137) then
                return heading, length, math.max(0.0, width - scaleDelta)
            end

            if IsControlPressed(0, 21) then
                return heading, math.max(0.0, length - scaleDelta), width
            end

            return (heading - headingDelta) % 360, length, width
        end

        local scrollUpControl <const> = 99
        DisableControlAction(0, scrollUpControl, true)

        if IsDisabledControlJustPressed(0, scrollUpControl) then
            if IsControlPressed(0, 137) then
                return heading, length, math.max(0.0, width + scaleDelta)
            end

            if IsControlPressed(0, 21) then
                return heading, math.max(0.0, length + scaleDelta), width
            end

            return (heading + headingDelta) % 360, length, width
        end
    end

    return heading, length, width
end

function m.HandleZ(minZ, maxZ)
    local delta = 0.2

    DisableControlAction(0, 36, true)
    if IsDisabledControlPressed(0, 36) then
        delta = 0.05
    end

    DisableControlAction(0, 81, true)
    if IsDisabledControlJustPressed(0, 81) then
        if IsControlPressed(0, 137) then
            return minZ - delta, maxZ
        end

        if IsControlPressed(0, 21) then
            return minZ, maxZ - delta
        end

        return minZ - delta, maxZ - delta
    end

    DisableControlAction(0, 99, true)
    if IsDisabledControlJustPressed(0, 99) then
        if IsControlPressed(0, 137) then
            return minZ + delta, maxZ
        end

        if IsControlPressed(0, 21) then
            return minZ, maxZ + delta
        end

        return minZ + delta, maxZ + delta
    end

    return minZ, maxZ
end

function m.BoxStart(name, heading, length, width, minHeight, maxHeight)
    local center = CPlayer().Coords
    local stopGizmo = nil

    m.createdZone = m.BoxZone:Create(center, length, width, { name = tostring(name) })

    local useZ, minZ, maxZ = false, center.z - 1.0, center.z + 3.0

    if minHeight then
        minZ = center.z - minHeight
        m.createdZone.minZ = minZ
    end

    if maxHeight then
        maxZ = center.z + maxHeight
        m.createdZone.maxZ = maxZ
    end

    local instructionalButtonsMgr = rageMenu.InstructionalButton.New()

    instructionalButtonsMgr:Add('Terminer', 191)
    instructionalButtonsMgr:Add('Mode déplacement', 51)
    instructionalButtonsMgr:Add('Mode hauteur', 20)
    instructionalButtonsMgr:Add('Rotation', 348)
    instructionalButtonsMgr:Add('Largeur : SHIFT +', 348)
    instructionalButtonsMgr:Add('Longueur : CAPS LOCK +', 348)

    instructionalButtonsMgr:Refresh()
    instructionalButtonsMgr:Visible(true)

    m:Thread(function()
        while m.createdZone do
            if IsControlJustPressed(0, 20) and not stopGizmo then
                useZ = not useZ

                if useZ then
                    m.createdZone.debugColors.walls = { 255, 0, 0 }
                else
                    m.createdZone.debugColors.walls = { 0, 255, 0 }
                end
            end

            if IsControlJustReleased(0, 51) and not useZ then
                if not stopGizmo then
                    stopGizmo = GAME.StartGizmo(center, function(rt, fw, up, at)
                        center = at
                    end)
                else
                    stopGizmo()
                    stopGizmo = nil
                end
            end

            heading, length, width = handleInput(useZ, heading, length, width)

            if useZ then
                minZ, maxZ = m.HandleZ(minZ, maxZ)
                m.createdZone.minZ = minZ
                m.createdZone.maxZ = maxZ
            end

            m.createdZone:setLength(length)
            m.createdZone:setWidth(width)
            m.createdZone:setHeading(heading)
            m.createdZone:setCenter(center)

            instructionalButtonsMgr:Draw()

            Wait(0)
        end

        if stopGizmo then
            stopGizmo()
            stopGizmo = nil
        end

        instructionalButtonsMgr:Destroy()
    end)
end

function m.BoxFinish()
    m:EmitServer("printBox", { name = m.createdZone.name, center = m.createdZone.center, length = m.createdZone.length, width = m.createdZone.width, heading = m.createdZone.offsetRot, minZ = m.createdZone.minZ, maxZ = m.createdZone.maxZ })
end
