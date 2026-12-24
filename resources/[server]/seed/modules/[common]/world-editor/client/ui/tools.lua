--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')
local Editor = m.Editor
local LibraryPreview = m.LibraryPreview
local OutfitPreview = m.OutfitPreview
local PropPlacer = m.PropPlacer
local UiReceivers = Editor.UiReceivers

local adminMod = Modules.Get('admin')

local PARTICLE_PREVIEW_DISTANCE <const> = 2.5

local function libraryReply(lib, items)
    return { success = true, label = m.Fields.Text(lib.label), icon = lib.icon, image = lib.image, items = items }
end

local function isServerOnlyLibrary(lib)
    local manager = lib.nodeType and m.GetNodeManager(lib.nodeType)
    return lib.serverItems or (manager ~= nil and manager.serverOnly)
end

local getServerLibrary = Editor.LatentCbReceiver('getWorldEditorLibrary', 'worldEditorLibrary', {
    args = { 'libraryType' },
    onError = function()
        return { success = false }
    end,
    onSuccess = function(data, items)
        return libraryReply(m.LIBRARIES[data.libraryType], items)
    end,
})

UiReceivers['worldEditor_getLibrary'] = function(data, cb)
    local lib = m.LIBRARIES[data.libraryType]
    if not lib then
        cb({ success = false })
        return
    end

    if isServerOnlyLibrary(lib) then
        getServerLibrary(data, cb)
        return
    end

    local items = type(lib.getItems) == 'function' and lib.getItems(data.context) or {}
    cb(libraryReply(lib, items))
end

UiReceivers['worldEditor_getCurrentLibraryValue'] = function(data, cb)
    local lib = m.LIBRARIES[data.libraryType]
    local current = lib and type(lib.getCurrent) == 'function' and lib.getCurrent() or nil

    cb(current and { success = true, model = current.model, name = current.name } or { success = false })
end

UiReceivers['worldEditor_libraryPreviewStart'] = function(data, cb)
    cb({ success = LibraryPreview.Set(data.libraryType, data.model) })
end

UiReceivers['worldEditor_libraryPreviewStop'] = Editor.WithoutPermission(function(_, cb)
    LibraryPreview.Clear()
    cb({ success = true })
end)

UiReceivers['worldEditor_getParticleEffects'] = function(_, cb)
    if not adminMod.GetParticles or not adminMod.GetParticlesDictOrdered then
        cb({})
        return
    end

    local particlesData = adminMod.GetParticles()
    local orderedDicts = adminMod.GetParticlesDictOrdered()

    local effects = {}
    for i = 1, #orderedDicts do
        local assetName = orderedDicts[i]
        local names = particlesData[assetName]
        if names then
            for j = 1, #names do
                effects[#effects + 1] = { asset = assetName, name = names[j] }
            end
        end
    end

    cb(effects)
end

UiReceivers['worldEditor_previewParticleEffect'] = function(data, cb)
    if adminMod.PreviewParticle then
        local freeCam = m.EditorFreeCam
        local coords = freeCam:GetCoords() + freeCam:GetForwardVector() * PARTICLE_PREVIEW_DISTANCE
        adminMod.PreviewParticle(data.asset, data.name, coords)
    end

    cb({ success = true })
end

UiReceivers['worldEditor_getAnimPostFxList'] = function(_, cb)
    cb(adminMod.GetAnimPostfx and adminMod.GetAnimPostfx() or {})
end

UiReceivers['worldEditor_playAnimPostFx'] = function(data, cb)
    AnimpostfxStopAll()
    AnimpostfxPlay(data.name, 0, true)

    cb({ success = true })
end

UiReceivers['worldEditor_stopAnimPostFx'] = Editor.WithoutPermission(function(_, cb)
    AnimpostfxStopAll()
    cb({ success = true })
end)

local function getPedModelName(model)
    for name, hash in pairs(adminMod.GetPeds()) do
        if hash == model then
            return name
        end
    end

    return model
end

UiReceivers['worldEditor_copyPlayerPed'] = function(_, cb)
    local skin = Utils.Table.DeepClone(CPlayer.GetSkin())

    for id = 0, rageE.PedComponentNUM - 1 do
        skin.components[tostring(id)] = CPlayer.GetPedComponentVariation(id, true)
    end

    table.wipe(skin.props)

    for id = 0, rageE.PedPropNUM - 1 do
        local prop = CPlayer.GetPedPropIndex(id, true)

        if prop and prop.drawable >= 0 then
            prop.attach = true
            skin.props[tostring(id)] = prop
        end
    end

    cb({ model = getPedModelName(skin.model), skin = json.encode(skin) })
end

local FREEMODE_MODEL_NAMES <const> = {
    [`mp_m_freemode_01`] = 'mp_m_freemode_01',
    [`mp_f_freemode_01`] = 'mp_f_freemode_01',
}

UiReceivers['worldEditor_copyPlayerOutfit'] = function(_, cb)
    local ped = PlayerPedId()

    cb({ model = FREEMODE_MODEL_NAMES[GetEntityModel(ped)], outfit = OutfitPreview.ReadPed(ped) })
end

UiReceivers['worldEditor_pedOutfitLimits'] = Editor.WithoutPermission(function(data, cb)
    cb({ limits = OutfitPreview.GetLimits(data.model, data.outfit) })
end)

UiReceivers['worldEditor_propPlacerStart'] = function(_, cb)
    cb({ success = PropPlacer.Start() })
end

UiReceivers['worldEditor_propPlacerStop'] = Editor.WithoutPermission(function(_, cb)
    PropPlacer.Stop()
    cb({ success = true })
end)

UiReceivers['worldEditor_propPlacerSetPedModel'] = function(data, cb)
    cb({ success = PropPlacer.SetPedModel(data.model) })
end

UiReceivers['worldEditor_propPlacerSetObjectModel'] = function(data, cb)
    cb({ success = PropPlacer.SetObjectModel(data.model) })
end

UiReceivers['worldEditor_propPlacerToggleBoneSelect'] = function(_, cb)
    cb({ success = PropPlacer.ToggleBoneSelect() })
end

UiReceivers['worldEditor_propPlacerToggleGizmo'] = function(_, cb)
    cb({ success = PropPlacer.ToggleGizmo() })
end

UiReceivers['worldEditor_propPlacerSetTransform'] = function(data, cb)
    cb({ success = PropPlacer.SetRelativeTransform(data.offset, data.rotation) })
end

UiReceivers['worldEditor_propPlacerFocusProp'] = function(_, cb)
    cb({ success = PropPlacer.FocusProp() })
end

UiReceivers['worldEditor_propPlacerPlayAnim'] = function(data, cb)
    cb({ success = PropPlacer.PlayAnim(data.dict, data.anim) })
end

UiReceivers['worldEditor_propPlacerSetAnimPaused'] = function(data, cb)
    cb({ success = PropPlacer.SetAnimPaused(data.paused) })
end

UiReceivers['worldEditor_propPlacerCopyResult'] = function(_, cb)
    cb({ success = PropPlacer.CopyResult() })
end

UiReceivers['worldEditor_propPlacerImportResult'] = function(data, cb)
    cb({ success = PropPlacer.ImportResult(data.text) })
end