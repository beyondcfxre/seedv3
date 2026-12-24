--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("graphics-pack")

local PACK <const> = "rm_nv_graphics"

local PACK_TIMEOUT <const> = 20000

function m.WaitForPack()
    if GetResourceState(PACK) == "missing" then
        return false
    end

    local deadline <const> = GetGameTimer() + PACK_TIMEOUT

    while GetGameTimer() < deadline do
        if GetResourceState(PACK) == "started" then
            return true
        end

        Wait(50)
    end

    IO.Warn(("graphics-pack: %s did not start in %d ms"):format(PACK, PACK_TIMEOUT))
    return false
end

function m.ReadPackFile(file)
    local raw <const> = LoadResourceFile(PACK, file)
    if not raw then
        IO.Warn(("graphics-pack: %s/%s is missing"):format(PACK, file))
    end

    return raw
end

function m.LoadPackData(file)
    local raw <const> = m.ReadPackFile(file)
    if not raw then
        return nil
    end

    local chunk <const>, err <const> = load(raw, ("@%s/%s"):format(PACK, file))
    if not chunk then
        IO.Warn(("graphics-pack: %s/%s: %s"):format(PACK, file, err))
        return nil
    end

    return chunk()
end
