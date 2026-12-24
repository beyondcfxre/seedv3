--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')
local Editor = m.Editor
local Errors = m.Errors
local UiReceivers = Editor.UiReceivers

local ui = Modules.Get('ui')

local AI_VOICE_MAX_B64_SIZE <const> = 2 * 1024 * 1024
local AI_VOICE_UPLOAD_BPS <const> = 1 * 1000 * 1000

local function buildAiContext(selectedNodeId, voiceMode)
    local ped = CPlayer().Ped
    local pedCoords = GetEntityCoords(ped)
    local context = {
        playerCoords = { x = pedCoords.x, y = pedCoords.y, z = pedCoords.z, w = GetEntityHeading(ped) },
        selectedNodeId = selectedNodeId,
        voiceMode = voiceMode and true or nil,
    }

    if Editor.IsOpen() then
        local freeCam = m.EditorFreeCam
        local heading = (freeCam:GetYaw() + 180.0) % 360
        local target = freeCam:GetTarget(3.0)

        context.cameraTarget = { x = target.x, y = target.y, z = target.z, w = heading }

        local camCoords = freeCam:GetCoords()
        local dest = camCoords + freeCam:GetForwardVector() * 300.0
        local ray = StartExpensiveSynchronousShapeTestLosProbe(camCoords.x, camCoords.y, camCoords.z, dest.x, dest.y, dest.z, -1, 0, 4)
        local _, hit, hitCoords, _, entity = GetShapeTestResult(ray)

        if hit then
            context.cameraHit = { x = hitCoords.x, y = hitCoords.y, z = hitCoords.z, w = heading }
        end

        if hit and entity ~= 0 and GetEntityType(entity) == rageE.EntityType.Object then
            local entityCoords = GetEntityCoords(entity)

            context.cameraObject = { model = GetEntityArchetypeName(entity), x = entityCoords.x, y = entityCoords.y, z = entityCoords.z }
        end
    end

    return context
end

UiReceivers['worldEditor_aiSend'] = function(data, cb)
    if type(data.text) ~= 'string' or #data.text == 0 then
        cb(nil)
        return
    end

    m:EmitServer('worldEditorAiChat', data.text, buildAiContext(data.selectedNodeId))
    cb({ success = true })
end

UiReceivers['worldEditor_aiVoice'] = function(data, cb)
    local audio = data.audio
    if type(audio) ~= 'string' or #audio < 1000 or #audio > AI_VOICE_MAX_B64_SIZE then
        cb(nil)
        return
    end

    m:EmitLatentServer('worldEditorAiVoice', AI_VOICE_UPLOAD_BPS, audio, data.format, buildAiContext(data.selectedNodeId, data.voiceReply))
    cb({ success = true })
end

UiReceivers['worldEditor_aiQuickAction'] = function(data, cb)
    if type(data.action) ~= 'string' or type(data.nodeId) ~= 'string' then
        cb(nil)
        return
    end

    m:EmitServer('worldEditorAiQuickAction', data.action, data.nodeId)
    cb({ success = true })
end

UiReceivers['worldEditor_aiReveal'] = function(data, cb)
    if data.folderId then
        m:EmitServerCb('getWorldEditorFolderReveal', function(err, result)
            cb(not err and result and { folderId = result.folderId, folders = result.folders } or nil)
        end, data.folderId)
    else
        cb(nil)
    end
end

UiReceivers['worldEditor_aiReset'] = function(_, cb)
    m:EmitServer('worldEditorAiReset')
    cb({ success = true })
end

UiReceivers['worldEditor_aiConfirm'] = function(data, cb)
    m:EmitServer('worldEditorAiConfirm', data.decision == 'confirm' and 'confirm' or 'cancel')
    cb({ success = true })
end

UiReceivers['worldEditor_aiUndo'] = function(_, cb)
    m:EmitServer('worldEditorAiUndo')
    cb({ success = true })
end

m:OnNet('worldEditorAiEvent', function(event)
    if not ui.vueUi then
        return
    end

    if event.undo ~= nil then
        event.undo = Errors.Text(event.undo)
    end

    if event.message ~= nil then
        event.message = Errors.Text(event.message)
    end

    ui.vueUi:SendMessage({
        action = 'worldEditor_aiEvent',
        event = event,
    })
end)

local AI_MAX_RAYS <const> = 50

local ENTITY_TYPE_NAMES <const> = {
    [rageE.EntityType.Ped] = "ped",
    [rageE.EntityType.Vehicle] = "vehicle",
    [rageE.EntityType.Object] = "object",
}

local function round2(value)
    return math.floor(value * 100 + 0.5) / 100
end

local function castRay(ray)
    local from, to = ray.from, ray.to
    local probe = StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, -1, CPlayer().Ped, 4)
    local _, hit, hitCoords, normal, entity = GetShapeTestResult(probe)

    if not hit then
        return { hit = false }
    end

    local result = {
        hit = true,
        x = round2(hitCoords.x),
        y = round2(hitCoords.y),
        z = round2(hitCoords.z),
        distance = round2(#(hitCoords - vec3(from.x, from.y, from.z))),
        normal = { x = round2(normal.x), y = round2(normal.y), z = round2(normal.z) },
    }

    local entityType = entity ~= 0 and ENTITY_TYPE_NAMES[GetEntityType(entity)]

    if entityType then
        local entityCoords = GetEntityCoords(entity)

        result.entity = { type = entityType, model = GetEntityArchetypeName(entity), x = round2(entityCoords.x), y = round2(entityCoords.y), z = round2(entityCoords.z) }
    end

    return result
end

local AI_MAX_OBJECTS <const> = 100
local AI_SCREENSHOT_TIMEOUT_MS <const> = 5000
local AI_SCREENSHOT_UPLOAD_BPS <const> = 1 * 1000 * 1000

local screenshot = Modules.Get('screenshot')

local function listObjects(query)
    local center = vec3(query.x, query.y, query.z)
    local needle = type(query.model) == "string" and query.model:lower() or nil
    local found = {}

    for _, object in ipairs(GetGamePool('CObject')) do
        local coords = GetEntityCoords(object)
        local distance = #(coords - center)
        local model = distance <= query.radius and GetEntityArchetypeName(object) or nil

        if model and (not needle or model:lower():find(needle, 1, true)) then
            local isDoor, doorHash = DoorSystemFindExistingDoor(coords.x, coords.y, coords.z, GetEntityModel(object))

            found[#found + 1] = {
                model = model,
                x = round2(coords.x),
                y = round2(coords.y),
                z = round2(coords.z),
                heading = round2(GetEntityHeading(object)),
                distance = round2(distance),
                scriptSpawned = IsEntityAMissionEntity(object) or nil,
                doorHash = isDoor and doorHash or nil,
            }
        end
    end

    table.sort(found, function(a, b)
        return a.distance < b.distance
    end)

    local limit = math.min(query.limit or 50, AI_MAX_OBJECTS)
    local truncated = #found > limit

    while #found > limit do
        table.remove(found)
    end

    return { objects = found, truncated = truncated }
end

local function captureView()
    local camCoords = GetFinalRenderedCamCoord()
    local camRot = GetFinalRenderedCamRot(2)
    local camera = {
        x = round2(camCoords.x),
        y = round2(camCoords.y),
        z = round2(camCoords.z),
        pitch = round2(camRot.x),
        heading = round2(camRot.z % 360),
        fov = round2(GetFinalRenderedCamFov()),
    }

    local image, done = nil, false

    screenshot.CaptureScreen({ encoding = 'webp', quality = 0.7, width = 1280, height = 720 }, function(dataUrl)
        image, done = dataUrl, true
    end)

    local deadline = GetGameTimer() + AI_SCREENSHOT_TIMEOUT_MS

    while not done and GetGameTimer() < deadline do
        Wait(0)
    end

    return { image = image, camera = camera }
end

m:OnNet('worldEditorAiProbe', function(id, kind, payload)
    if type(payload) ~= "table" then
        return
    end

    local result

    if kind == "rays" then
        result = {}

        for i = 1, math.min(#payload, AI_MAX_RAYS) do
            result[i] = castRay(payload[i])
        end
    elseif kind == "objects" then
        result = listObjects(payload)
    elseif kind == "screenshot" then
        m:EmitLatentServer('worldEditorAiProbeResult', AI_SCREENSHOT_UPLOAD_BPS, id, captureView())
        return
    else
        return
    end

    m:EmitServer('worldEditorAiProbeResult', id, result)
end)

m:OnNet('worldEditorAiClientAction', function(data)
    if type(data) ~= 'table' then
        return
    end

    if data.action == 'camera' and type(data.coords) == 'table' then
        m.EditorFreeCam:SetCoords(vec3(data.coords.x, data.coords.y, data.coords.z + 12.0))
    end
end)