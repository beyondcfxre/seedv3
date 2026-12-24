--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not DEV then
    return
end

local m = iAm('target')

local Eye = m.core.eye
local Resolve = m.core.resolve
local Validate = m.core.validate
Validate.Own()

local inspecting = false
local last = nil

local COLOURS <const> = {
    title = { 255, 214, 10 },
    shown = { 120, 255, 140 },
    locked = { 255, 190, 80 },
    hidden = { 255, 110, 110 },
    text = { 235, 235, 235 }
}

local function line(text, y, colour)
    SetTextFont(0)
    SetTextScale(0.0, 0.3)
    SetTextColour(colour[1], colour[2], colour[3], 255)
    SetTextOutline()
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(0.02, y)
end

local function describe(target)
    local what = target.kind

    if target.kind == 'type' then
        what = target.typeName
    elseif target.kind == 'zone' then
        what = target.shape.kind
    end

    return ('%s #%d, distance %.1f, mode %s'):format(what, target.seq, target.distance, target.mode)
end

local function inspect()
    local coords, distance, entity, entityType = Eye.Raycast(0.5, 0.5)
    local targets, bone, aimEntity = Eye.Gather(entity, entityType, coords)
    local trace = {}
    local entries = Resolve.Run(targets, Eye.MakeContext(entity, coords, distance, bone), trace)

    local model = entity ~= 0 and GetEntityModel(entity) or nil

    last = { entity = entity, entityType = entityType, model = model, targets = table.clone(targets) }

    local y = 0.2
    line(('target inspect | entity %d (type %d) model %s | %.1f m | bone %s | %d target(s)'):format(entity, entityType, model and ('0x%X'):format(model) or '-', distance, tostring(bone), #targets), y, COLOURS.title)

    for i = 1, #targets do
        y = y + 0.02
        line(describe(targets[i]), y, COLOURS.text)
    end

    for i = 1, #entries do
        local entry = entries[i]

        y = y + 0.018
        line(('%s%s%s'):format(('  '):rep(entry.level + 1), entry.label, entry.locked and (' [locked: %s]'):format(entry.reason or '?') or ''), y, entry.locked and COLOURS.locked or COLOURS.shown)
    end

    for i = 1, #trace do
        y = y + 0.018
        line(('  x %s: %s'):format(tostring(trace[i].owner), trace[i].why), y, COLOURS.hidden)
    end
end

RegisterCommand('target', function(_, args)
    local action = args[1]

    if action == 'inspect' then
        inspecting = not inspecting

        if inspecting then
            m:Thread(function()
                while inspecting do
                    inspect()
                    Wait(0)
                end
            end)
        end

        print(('target: inspect %s'):format(inspecting and 'on' or 'off'))
    elseif action == 'probe' then
        local vehicle = SEED.GetClosestEntity(SEED.GetVehicles(), CPlayer().Coords)

        if not vehicle or vehicle <= 0 then
            print('target: no vehicle around')
            return
        end

        local bone = args[2]
        local boneIndex = bone and GetEntityBoneIndexByName(vehicle, bone) or nil

        print(('target: probe on vehicle %d | networked=%s population=%s | bone %s index %s world %s'):format(
            vehicle, tostring(NetworkGetEntityIsNetworked(vehicle)), tostring(GetEntityPopulationType(vehicle)), tostring(bone), tostring(boneIndex),
            boneIndex and boneIndex ~= -1 and tostring(GetWorldPositionOfEntityBone(vehicle, boneIndex)) or '-'
        ))

        local probe = m.Entity(vehicle, { mode = 'prompt', distance = 3.5, hintDistance = 8.0, promptBone = bone })
        probe:AddOption('PROBE', 'rotate-cw'):on('select', function()
            print('target: probe selected')
        end)

        m:Thread(function()
            for second = 1, 6 do
                Wait(1000)
                print(('target: probe %d | module paused=%s | focused=%s | player %s | vehicle %s'):format(second, tostring(m.IsPaused()), tostring(m.HasPrompt()), tostring(CPlayer().Coords), tostring(GetEntityCoords(vehicle))))

                for _, line in ipairs(m.core.prompt.Describe(vehicle)) do
                    print('  ' .. line)
                end
            end

            probe:Destroy()
        end)
    elseif action == 'snippet' then
        if not last or last.entity == 0 then
            print('target: aim at an entity with /target inspect first')
            return
        end

        print(('target.Model(0x%X, { distance = 2.0 }):AddOption(\'Label\', \'icon\'):on(\'select\', function(ctx) end)  -- entity %d, type %d'):format(last.model, last.entity, last.entityType))
    else
        print('target: /target inspect | /target snippet | /target probe')
    end
end, false)
