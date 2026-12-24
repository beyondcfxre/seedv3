local m = iAm("polyzone")

local function handleInput(radius, center)
    local delta = 0.05
    DisableControlAction(0, 36, true)
    DisableControlAction(0, 81, true)
    if IsDisabledControlPressed(0, 36) then
        delta = 0.01
    end

    if IsDisabledControlJustPressed(0, 81) then
        if IsControlPressed(0, 19) then
            return radius, vec3(center.x, center.y, center.z - delta)
        end
        return math.max(0.0, radius - delta), center
    end

    DisableControlAction(0, 99, true)
    if IsDisabledControlJustPressed(0, 99) then
        if IsControlPressed(0, 19) then
            return radius, vec3(center.x, center.y, center.z + delta)
        end
        return radius + delta, center
    end

    local rot = GetGameplayCamRot(2)
    center = m.HandleArrowInput(center, rot.z)

    return radius, center
end

function m.SphereStart(name, radius)
    local center = CPlayer().Coords
    m.createdZone = m.SphereZone:Create(center, radius, { name = tostring(name), debugPoly = true })

    m:Thread(function()
        while m.createdZone do
            radius, center = handleInput(radius, center)
            m.createdZone:setRadius(radius)
            m.createdZone:setCenter(center)
            Wait(0)
        end
    end)
end

function m.SphereFinish()
    m:EmitServer("printSphere", { name = m.createdZone.name, center = m.createdZone.center, radius = m.createdZone.radius })
end
