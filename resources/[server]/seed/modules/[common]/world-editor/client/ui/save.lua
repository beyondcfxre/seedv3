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
local Preview = m.Preview
local UiReceivers = Editor.UiReceivers

local SAVE_LATENT_BYTES <const> = 64 * 1024

local recordsOf = Editor.RecordsOf

local function generateMugshot(modelName)
    local hash = GetHashKey(modelName)
    if not IsModelValid(hash) or not IsModelInCdimage(hash) then
        return nil
    end

    local free = GAME.RequestModel(hash)
    local coords = GetEntityCoords(CPlayer().Ped, true)
    local ped = CreatePed(4, hash, coords.x, coords.y, coords.z, 0.0, false, false)

    SetEntityVisible(ped, false, false)

    local p = promise.new()
    GAME.GetPedHeadshotBase64(ped, true, function(err, mugshot)
        if err then
            IO.Warn(('World editor: mugshot generation failed for %s: %s'):format(modelName, err))
        end

        p:resolve(not err and mugshot or nil)
    end)

    local mugshot = Citizen.Await(p)

    DeleteEntity(ped)
    free()

    return mugshot
end

local function applyRequestedMugshots(nodeType, fields)
    local manager = m.nodeManagers[nodeType]
    if not manager or rawtype(fields) ~= 'table' then
        return
    end

    for _, field in ipairs(manager.nodeClass.GetEditorFields()) do
        local target = field.requestMugshot
        if target and field.type == 'pedModel' and rawtype(fields[field.name]) == 'string' and fields[field.name] ~= '' then
            local mugshot = generateMugshot(fields[field.name])
            if mugshot then
                fields[target] = mugshot
            end
        end
    end
end

local function prepareSaveBatch(data)
    local nodes, creates = recordsOf(data.nodes), recordsOf(data.creates)

    for _, entry in pairs(nodes) do
        for _, edit in pairs(recordsOf(recordsOf(entry).edits)) do
            if rawtype(edit) == 'table' then
                applyRequestedMugshots(edit.nodeType, edit.fields)
                edit.nodeType = nil
            end
        end
    end

    for _, create in ipairs(creates) do
        applyRequestedMugshots(create.nodeType, create.fields)
    end

    return { nodes = nodes, creates = creates, settings = recordsOf(data.settings) }
end

local function saveErrorsToUi(errors, messages)
    local out = {}

    for id, err in pairs(recordsOf(errors)) do
        local stale = err == m.MANAGE_ERRORS.NODE_VERSION_STALE
        local message = Errors.Text(err)

        out[id] = { stale = stale or nil, message = message }

        if not stale then
            messages[#messages + 1] = message
        end
    end

    return out
end

local function saveOutcomeToUi(_, outcome)
    local nodes, creates, settings = recordsOf(outcome.nodes), recordsOf(outcome.creates), recordsOf(outcome.settings)

    for _, saved in pairs(nodes) do
        saved.fieldValues = saved.fieldValues and Editor.ToUiValue(saved.fieldValues) or nil
    end

    for ref, created in pairs(creates) do
        created.fieldValues = created.fieldValues and Editor.ToUiValue(created.fieldValues) or nil
        Preview.Clear(ref)
    end

    for _, saved in pairs(settings) do
        saved.values = Editor.ToUiValue(saved.values or {})
        saved.previous = Editor.ToUiValue(saved.previous or {})
    end

    local errors, messages = recordsOf(outcome.errors), {}
    local result = {
        nodes = nodes,
        creates = creates,
        settings = settings,
        errors = {
            nodes = saveErrorsToUi(errors.nodes, messages),
            creates = saveErrorsToUi(errors.creates, messages),
            settings = saveErrorsToUi(errors.settings, messages),
        },
    }

    Editor.NotifyErrors(messages)

    return result
end

UiReceivers['worldEditor_saveBatch'] = Editor.ServerCbReceiver('saveWorldEditorBatch', {
    args = prepareSaveBatch,
    latent = function(batch)
        return #msgpack.pack(batch) > SAVE_LATENT_BYTES
    end,
    notifyError = true,
    onError = function(message)
        return { failure = message }
    end,
    onSuccess = saveOutcomeToUi,
})