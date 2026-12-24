--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('admin')

if not m then
    return
end

local ERR = m.ErrorCodes or {}
local COLLECTION <const> = 'admin_particle_presets'

local MAX_RADIUS <const> = 200.0

local function sanitizeParticle(particle)
    if type(particle) ~= 'table' then
        return nil
    end

    if type(particle.dict) ~= 'string' or particle.dict == '' or #particle.dict > 120 then
        return nil
    end

    if type(particle.name) ~= 'string' or particle.name == '' or #particle.name > 120 then
        return nil
    end

    local coords = particle.coords or particle.position

    if type(coords) ~= 'vector3' and type(coords) ~= 'table' then
        return nil
    end

    if type(coords) == 'table' and (type(coords.x) ~= 'number' or type(coords.y) ~= 'number' or type(coords.z) ~= 'number') then
        return nil
    end

    return {
        dict = particle.dict,
        name = particle.name,
        coords = type(coords) == 'vector3' and coords or vector3(coords.x, coords.y, coords.z),
        rotation = particle.rotation,
        scale = particle.scale or particle.size,
        color = particle.color,
        radius = math.min(MAX_RADIUS, math.max(1.0, tonumber(particle.radius) or 50.0)),
        looped = particle.looped == true,
        entityNetId = particle.entityNetId,
        bone = particle.bone,
        offset = particle.offset,
    }
end

local function broadcastAround(coords, radius, exceptId, eventName, payload)
    for _, player in ipairs(ServerPlayer.GetNearby(coords, radius, exceptId)) do
        m:EmitClient(eventName, player.source, payload)
    end
end

m:OnNet('tryPlayParticle', function(playerId, particle)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'spawn_entities') then
        return
    end

    local sanitized = sanitizeParticle(particle)

    if not sanitized then
        return
    end

    broadcastAround(sanitized.coords, sanitized.radius, nil, 'playParticle', sanitized)
end)

m:OnNet('tryPlayPreset', function(playerId, preset)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'spawn_entities') then
        return
    end

    if type(preset) ~= 'table' then
        return
    end

    local particles = preset.particles or preset.list or { preset }
    local coords = preset.coords or preset.position

    if type(coords) == 'table' then
        coords = vector3(tonumber(coords.x) or 0.0, tonumber(coords.y) or 0.0, tonumber(coords.z) or 0.0)
    end

    if type(coords) ~= 'vector3' then
        coords = caller:GetCoords()
    end

    local payload = {
        id = preset.id,
        label = preset.label or preset.name,
        coords = coords,
        rotation = preset.rotation,
        particles = particles,
    }

    local radius = math.min(MAX_RADIUS, math.max(1.0, tonumber(preset.radius) or 50.0))

    broadcastAround(coords, radius, nil, 'playPreset', payload)

    if caller:HasPermission('manage_particles_presets') and preset.save == true and type(preset.label) == 'string' then
        local id = preset.id or DB.GenerateId()

        DB.Set(COLLECTION, tostring(id), {
            id = id,
            label = preset.label:sub(1, 64),
            particles = particles,
            author = caller:GetName(),
            createdAt = os.time(),
        })
    end
end)

function m.GetParticlePresets()
    local presets = {}

    for _, document in pairs(DB.All(COLLECTION)) do
        presets[#presets + 1] = document
    end

    return presets
end
