--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('view-cones')

m:OnStart(function()
    local importantViewCones = {}

    local wakeTick = SEED.WakeThread(function()
        while #importantViewCones > 0 do
            local camCoords = GetFinalRenderedCamCoord()
            local camRot = GetFinalRenderedCamRot(rageE.EulerRotOrder.YXZ)

            local camHeadingRad = math.rad(camRot.z)

            for i = 1, #importantViewCones do
                local viewCone = importantViewCones[i]

                if not viewCone.removed and not viewCone.pause then
                    viewCone:Tick(camCoords, camHeadingRad)
                    viewCone:DrawDebug(camCoords, camHeadingRad)
                end
            end

            Wait(0)
        end
    end)

    local backViewCones = {}

    m:Thread(function()
        local viewCones = m.viewCones

        while true do
            local PlayerCoords = CPlayer().Coords
            local _importantViewCones = backViewCones
            table.wipe(_importantViewCones)

            for i = m.viewConesLen, 1, -1 do
                local viewCone = viewCones[i]
                if viewCone.removed or viewCone.pause then
                    goto continue
                end

                local isImportant = false

                if viewCone.isIn then
                    isImportant = true
                elseif #(PlayerCoords - viewCone.targetPos) < viewCone.importantDistance then
                    isImportant = true
                end

                if isImportant then
                    _importantViewCones[#_importantViewCones + 1] = viewCone
                end

                :: continue ::
            end

            importantViewCones, backViewCones = _importantViewCones, importantViewCones

            if #importantViewCones > 0 then
                wakeTick()
            end

            Wait(1000)
        end
    end)
end)

m:OnStop(function()
    local viewCones = m.viewCones
    for i = m.viewConesLen, 1, -1 do
        local viewCone = viewCones[i]
        if viewCone.isIn then
            viewCone.isIn = false
            viewCone:emit('exited')
        end
    end
end)
