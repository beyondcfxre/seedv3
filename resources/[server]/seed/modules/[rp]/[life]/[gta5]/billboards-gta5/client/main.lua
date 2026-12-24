--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('billboards-gta5')

local CFG = m:CFG()

local ui = Modules.Get('ui')
local WorldSync = Modules.Get('world-sync')

local VISIBILITY_TICK_MS <const> = 250
local MAINTENANCE_INTERVAL_MS <const> = 2000
local IMAGE_RETRY_INTERVAL_MS <const> = 10000
local DRAW_ENTER_DIST <const> = CFG.drawDistance or 400.0
local DRAW_EXIT_DIST <const> = DRAW_ENTER_DIST + 20.0
local DRAW_ENTER_DIST_SQ <const> = DRAW_ENTER_DIST * DRAW_ENTER_DIST
local DRAW_EXIT_DIST_SQ <const> = DRAW_EXIT_DIST * DRAW_EXIT_DIST
local ALWAYS_VISIBLE_DIST_SQ <const> = 60.0 * 60.0
local VIEW_ENTER_COS <const> = math.cos(math.rad(85.0))
local VIEW_EXIT_COS <const> = math.cos(math.rad(95.0))
local MAX_DISPLAYED_ASSETS <const> = 8
local MAX_DISPLAYED_BILLBOARDS <const> = 16

local LOD_OFFSETS <const> = {
    vec3(0.0, 0.0, 0.0),
    vec3(0.0, 0.1, 0.0),
    vec3(0.0, -0.1, 0.0),
    vec3(0.0, 0.2, 0.0),
    vec3(0.0, -0.2, 0.0)
}

m.billboards = {}
local catalogLoaded = false
local moduleStopped = false
local catalogLoading = false
local pendingCatalogCallbacks = {}
local catalogById = {}
local uiOpen = false
local catalogSessionToken = 0

function m.IsStopped()
    return moduleStopped
end

local currentJob = nil

local metaByNetId = {}

local urlAssets = {}

local shownBillboards = {}

local function getBillboardMeta(netId, rec)
    local meta = metaByNetId[netId]
    if meta and meta.url == rec.url and meta.model == rec.model then
        return meta
    end

    local modelCfg = CFG.models[rec.model]
    if not modelCfg or not modelCfg.faces or not modelCfg.faces[1] then
        return nil
    end

    local texW = math.floor(modelCfg.size.w * CFG.textureQualityFactor)
    local texH = math.floor(modelCfg.size.h * CFG.textureQualityFactor)
    local offset = modelCfg.faces[1].offsetPos
    local anchor = rec.pos + Utils.Math.RotateVector(offset, rec.heading)

    meta = {
        url = rec.url,
        model = rec.model,
        anchor = anchor,
        texW = texW,
        texH = texH,
        assetKey = ('%s|%dx%d'):format(rec.url, texW, texH),
        modelCfg = modelCfg,
    }
    metaByNetId[netId] = meta
    return meta
end

local function createBillboardFaceDecals(decalManager, netId, faceIdx, rec, face)
    local handles, len = {}, 0
    local decalSize = m.DUI_BASE_SIZE / CFG.textureQualityFactor
    local surfaceNormal = Utils.Math.RotateVector(face.offsetNormal, rec.heading)
    local faceTag = netId * 16 + faceIdx

    for j = 1, #LOD_OFFSETS do
        local offsetPos = face.offsetPos + LOD_OFFSETS[j]
        local pos = rec.pos + Utils.Math.RotateVector(offsetPos, rec.heading)
        local handle = decalManager:CreateDecal(pos, surfaceNormal, decalSize, faceTag)
        if type(handle) == 'number' and handle ~= 0 then
            len = len + 1
            handles[len] = handle
        end
    end

    return handles
end

local function createBillboardDecals(decalManager, netId, rec, modelCfg)
    local handlesByFace = {}
    local faces = modelCfg.faces

    decalManager:BeginBatch()
    for i = 1, #faces do
        handlesByFace[i] = createBillboardFaceDecals(decalManager, netId, i, rec, faces[i])
    end
    decalManager:EndBatch()

    return handlesByFace
end

local function removeBillboardDecals(decalManager, netId, handlesByFace)
    if type(handlesByFace) ~= 'table' then
        return
    end

    for faceIdx, handles in pairs(handlesByFace) do
        if type(handles) == 'table' then
            local faceTag = netId * 16 + faceIdx
            for i = 1, #handles do
                decalManager:RemoveDecal(handles[i], faceTag)
            end
        end
    end
end

local function activateUrlAsset(asset, base64)
    if moduleStopped or next(asset.billboards) == nil then
        urlAssets[asset.assetKey] = nil
        return
    end

    local slot, dictName = m.PrepareSlotWithBase64(asset.assetKey, base64, asset.texW, asset.texH)
    if not slot or not dictName then
        m.EvictCachedBase64(asset.assetKey)
        IO.Warn(('[billboards] no texture for %s'):format(asset.url))
        asset.state = 'failed'
        asset.retryAt = GetGameTimer() + IMAGE_RETRY_INTERVAL_MS
        return
    end

    m.PutCachedBase64(asset.assetKey, base64)

    local decalManager = SEED.Classes.DecalManager(dictName, slot.name, asset.texW, asset.texH, false)
    asset.slot = slot
    asset.decalManager = decalManager
    asset.state = 'ready'
    asset.retryAt = nil

    decalManager:BeginBatch()
    for netId in pairs(asset.billboards) do
        local rec = m.BillboardsSync:Get(netId)
        local meta = rec and getBillboardMeta(netId, rec)
        if rec and meta then
            asset.billboards[netId] = createBillboardDecals(decalManager, netId, rec, meta.modelCfg)
        else
            asset.billboards[netId] = nil
            shownBillboards[netId] = nil
        end
    end
    decalManager:EndBatch()

    if next(asset.billboards) == nil then
        decalManager:RemoveAll()
        asset.decalManager = nil
        m.ReleaseTextureSlot(slot)
        asset.slot = nil
        urlAssets[asset.assetKey] = nil
    end
end

local function startUrlAssetLoad(asset)
    asset.state = 'loading'
    asset.retryAt = nil

    local cached = m.GetCachedBase64(asset.assetKey)
    if cached then
        activateUrlAsset(asset, cached)
        return
    end

    SEED.ImageToBase64(asset.url, function(err, base64)
        local currentAsset = urlAssets[asset.assetKey]
        if currentAsset ~= asset then
            return
        end

        if err or not base64 then
            IO.Warn(('Failed to load billboard image %s: %s'):format(asset.url, tostring(err)))
            asset.state = 'failed'
            asset.retryAt = GetGameTimer() + IMAGE_RETRY_INTERVAL_MS
            return
        end

        activateUrlAsset(asset, base64)
    end, asset.texW, asset.texH, 0.6)
end

local function attachBillboardDecals(netId, rec, meta)
    local prevKey = shownBillboards[netId]
    if prevKey == meta.assetKey then
        return
    end

    if prevKey then
        local oldAsset = urlAssets[prevKey]
        if oldAsset then
            local handles = oldAsset.billboards[netId]
            oldAsset.billboards[netId] = nil
            if oldAsset.decalManager then
                removeBillboardDecals(oldAsset.decalManager, netId, handles)
            end
            if next(oldAsset.billboards) == nil then
                if oldAsset.decalManager then
                    oldAsset.decalManager:RemoveAll()
                    oldAsset.decalManager = nil
                end
                if oldAsset.slot then
                    m.ReleaseTextureSlot(oldAsset.slot)
                    oldAsset.slot = nil
                end
                urlAssets[prevKey] = nil
            end
        end
    end

    shownBillboards[netId] = meta.assetKey

    local asset = urlAssets[meta.assetKey]
    if not asset then
        asset = {
            assetKey = meta.assetKey,
            url = rec.url,
            texW = meta.texW,
            texH = meta.texH,
            state = 'loading',
            retryAt = nil,
            slot = nil,
            decalManager = nil,
            billboards = { [netId] = true }
        }
        urlAssets[meta.assetKey] = asset
        startUrlAssetLoad(asset)
        return
    end

    if asset.state == 'ready' and asset.decalManager then
        asset.billboards[netId] = createBillboardDecals(asset.decalManager, netId, rec, meta.modelCfg)
    else
        asset.billboards[netId] = true
    end
end

local function detachBillboardDecals(netId)
    local assetKey = shownBillboards[netId]
    if not assetKey then
        return
    end

    shownBillboards[netId] = nil

    local asset = urlAssets[assetKey]
    if not asset then
        return
    end

    local handles = asset.billboards[netId]
    asset.billboards[netId] = nil

    if asset.decalManager then
        removeBillboardDecals(asset.decalManager, netId, handles)
    end

    if next(asset.billboards) == nil then
        if asset.decalManager then
            asset.decalManager:RemoveAll()
            asset.decalManager = nil
        end

        if asset.slot then
            m.ReleaseTextureSlot(asset.slot)
            asset.slot = nil
        end

        urlAssets[assetKey] = nil
    end
end

local scratchInView = {}
local scratchDistancesSq = {}
local scratchInFrustum = {}
local scratchDesiredShown = {}
local scratchSelectedAssets = {}
local scratchToDetach = {}
local visibilityLoopRunning = false

local function compareBillboardView(a, b)
    local fa = scratchInFrustum[a]
    local fb = scratchInFrustum[b]
    if fa ~= fb then
        return fa
    end
    return scratchDistancesSq[a] < scratchDistancesSq[b]
end

local function refreshVisibleBillboards()
    local camCoords = GetFinalRenderedCamCoord()
    local camRot = GetFinalRenderedCamRot(2)

    local radZ = math.rad(camRot.z)
    local radX = math.rad(camRot.x)
    local cosX = math.cos(radX)
    local fwdX = -math.sin(radZ) * cosX
    local fwdY = math.cos(radZ) * cosX
    local fwdZ = math.sin(radX)

    table.wipe(scratchInView)
    table.wipe(scratchDistancesSq)
    table.wipe(scratchInFrustum)
    local inViewLen = 0

    for netId, rec in pairs(m.BillboardsSync:GetAll()) do
        local meta = getBillboardMeta(netId, rec)
        if meta then
            local anchor = meta.anchor
            local dx = anchor.x - camCoords.x
            local dy = anchor.y - camCoords.y
            local dz = anchor.z - camCoords.z
            local distSq = dx * dx + dy * dy + dz * dz

            local wasShown = shownBillboards[netId] ~= nil
            local maxDistSq = wasShown and DRAW_EXIT_DIST_SQ or DRAW_ENTER_DIST_SQ

            if distSq <= maxDistSq then
                local inCone = true
                if distSq > 0.0001 then
                    local invDist = 1.0 / math.sqrt(distSq)
                    local dot = (dx * fwdX + dy * fwdY + dz * fwdZ) * invDist
                    inCone = dot >= (wasShown and VIEW_EXIT_COS or VIEW_ENTER_COS)
                end

                if inCone or distSq <= ALWAYS_VISIBLE_DIST_SQ then
                    inViewLen = inViewLen + 1
                    scratchInView[inViewLen] = netId
                    scratchDistancesSq[netId] = distSq
                    scratchInFrustum[netId] = inCone
                end
            end
        end
    end

    if inViewLen == 0 and next(shownBillboards) == nil then
        return
    end

    if inViewLen > 1 then
        table.sort(scratchInView, compareBillboardView)
    end

    table.wipe(scratchDesiredShown)
    table.wipe(scratchSelectedAssets)
    local selectedAssetCount = 0
    local selectedCount = 0

    for i = 1, inViewLen do
        if selectedCount >= MAX_DISPLAYED_BILLBOARDS then
            break
        end

        local netId = scratchInView[i]
        local rec = m.BillboardsSync:Get(netId)
        local meta = rec and getBillboardMeta(netId, rec)
        if meta then
            if scratchSelectedAssets[meta.assetKey] then
                scratchDesiredShown[netId] = meta.assetKey
                selectedCount = selectedCount + 1
            elseif selectedAssetCount < MAX_DISPLAYED_ASSETS then
                scratchSelectedAssets[meta.assetKey] = true
                selectedAssetCount = selectedAssetCount + 1
                scratchDesiredShown[netId] = meta.assetKey
                selectedCount = selectedCount + 1
            end
        end
    end

    table.wipe(scratchToDetach)
    local toDetachLen = 0
    for netId, currentKey in pairs(shownBillboards) do
        local desiredKey = scratchDesiredShown[netId]
        if not desiredKey or desiredKey ~= currentKey then
            toDetachLen = toDetachLen + 1
            scratchToDetach[toDetachLen] = netId
        end
    end

    for i = 1, toDetachLen do
        detachBillboardDecals(scratchToDetach[i])
    end

    for netId in pairs(scratchDesiredShown) do
        if not shownBillboards[netId] then
            local rec = m.BillboardsSync:Get(netId)
            local meta = rec and getBillboardMeta(netId, rec)
            if rec and meta then
                attachBillboardDecals(netId, rec, meta)
            end
        end
    end
end

local function retryFailedUrlAssets(now)
    for _, asset in pairs(urlAssets) do
        if asset.state == 'failed' and asset.retryAt and asset.retryAt <= now and next(asset.billboards) ~= nil then
            startUrlAssetLoad(asset)
        end
    end
end

local function restoreLostDecals()
    local toRecreate, toRecreateLen = {}, 0
    local batchedManagers, batchedLen = {}, 0

    for _, asset in pairs(urlAssets) do
        if asset.state == 'ready' and asset.decalManager then
            local decalManager = asset.decalManager
            local assetHasDead = false

            for netId, handlesByFace in pairs(asset.billboards) do
                if type(handlesByFace) ~= 'table' then
                    if not assetHasDead then
                        assetHasDead = true
                        decalManager:BeginBatch()
                        batchedLen = batchedLen + 1
                        batchedManagers[batchedLen] = decalManager
                    end
                    asset.billboards[netId] = false
                    toRecreateLen = toRecreateLen + 1
                    toRecreate[toRecreateLen] = { asset = asset, netId = netId, faceIdx = nil }
                else
                    for faceIdx, handles in pairs(handlesByFace) do
                        local faceTag = netId * 16 + faceIdx
                        local aliveCount = 0
                        if type(handles) == 'table' then
                            for i = #handles, 1, -1 do
                                local h = handles[i]
                                if decalManager:IsDecalAlive(h, faceTag) then
                                    aliveCount = aliveCount + 1
                                else
                                    if not assetHasDead then
                                        assetHasDead = true
                                        decalManager:BeginBatch()
                                        batchedLen = batchedLen + 1
                                        batchedManagers[batchedLen] = decalManager
                                    end
                                    decalManager:PruneDeadDecal(h, faceTag)
                                    handles[i] = handles[#handles]
                                    handles[#handles] = nil
                                end
                            end
                        end

                        if aliveCount == 0 then
                            if not assetHasDead then
                                assetHasDead = true
                                decalManager:BeginBatch()
                                batchedLen = batchedLen + 1
                                batchedManagers[batchedLen] = decalManager
                            end
                            handlesByFace[faceIdx] = {}
                            toRecreateLen = toRecreateLen + 1
                            toRecreate[toRecreateLen] = { asset = asset, netId = netId, faceIdx = faceIdx }
                        end
                    end
                end
            end
        end
    end

    for i = 1, toRecreateLen do
        local entry = toRecreate[i]
        local rec = m.BillboardsSync:Get(entry.netId)
        local meta = rec and getBillboardMeta(entry.netId, rec)
        if rec and meta and entry.asset.decalManager then
            if entry.faceIdx == nil then
                entry.asset.billboards[entry.netId] = createBillboardDecals(entry.asset.decalManager, entry.netId, rec, meta.modelCfg)
            else
                local face = meta.modelCfg.faces[entry.faceIdx]
                local cur = entry.asset.billboards[entry.netId]
                if face and type(cur) == 'table' then
                    cur[entry.faceIdx] = createBillboardFaceDecals(entry.asset.decalManager, entry.netId, entry.faceIdx, rec, face)
                end
            end
        end
    end

    for i = 1, batchedLen do
        batchedManagers[i]:EndBatch()
    end
end

local wakeVisibilityLoop = SEED.WakeThread(function()
    visibilityLoopRunning = true
    local nextMaintenanceAt = 0

    local ok, err = xpcall(function()
        while not moduleStopped and m.BillboardsSync:Count() > 0 do
            refreshVisibleBillboards()

            local now = GetGameTimer()
            if now >= nextMaintenanceAt then
                nextMaintenanceAt = now + MAINTENANCE_INTERVAL_MS
                retryFailedUrlAssets(now)
                restoreLostDecals()
            end

            Wait(VISIBILITY_TICK_MS)
        end
    end, debug.traceback)

    visibilityLoopRunning = false
    if not ok then
        error(err, 0)
    end
end)

local function notifyCatalogAndUi(billboardId, reservation)
    local bb = catalogById[billboardId]
    if bb then
        bb.reservation = reservation
    end

    if uiOpen and ui.vueUi then
        ui.vueUi:SendMessage({
            action = "billboardReservation_updateReservation",
            billboardId = billboardId,
            reservation = reservation
        })
    end
end

local function reservationsEqual(a, b)
    if a == nil and b == nil then
        return true
    end
    if a == nil or b == nil then
        return false
    end
    return a.url == b.url and a.ttl == b.ttl
end

local function reconcileCatalogReservations(pushUi)
    local byBillboardId = {}
    for _, rec in pairs(m.BillboardsSync:GetAll()) do
        byBillboardId[rec.billboardId] = {
            billboardId = rec.billboardId,
            url = rec.url,
            ttl = rec.ttl,
        }
    end

    for billboardId, bb in pairs(catalogById) do
        local prevRes = bb.reservation
        local nextRes = byBillboardId[billboardId]
        if not reservationsEqual(prevRes, nextRes) then
            bb.reservation = nextRes
            if pushUi and uiOpen and ui.vueUi then
                ui.vueUi:SendMessage({
                    action = "billboardReservation_updateReservation",
                    billboardId = billboardId,
                    reservation = nextRes
                })
            end
        end
    end
end

m.BillboardsSync:OnUpsert(function(_, rec, isSnapshot)
    if not isSnapshot then
        local res = {
            billboardId = rec.billboardId,
            url = rec.url,
            ttl = rec.ttl,
        }
        notifyCatalogAndUi(rec.billboardId, res)
    end
end)

m.BillboardsSync:OnRemove(function(netId, oldData)
    detachBillboardDecals(netId)
    metaByNetId[netId] = nil

    if oldData and oldData.billboardId and WorldSync.IsSnapshotApplied() then
        notifyCatalogAndUi(oldData.billboardId, nil)
    end
end)

m.BillboardsSync:OnBatchApplied(function()
    if moduleStopped then
        return
    end

    if m.BillboardsSync:Count() > 0 then
        if visibilityLoopRunning then
            refreshVisibleBillboards()
        else
            wakeVisibilityLoop()
        end
    else
        refreshVisibleBillboards()
    end
end)

WorldSync:On('snapshotApplied', function()
    if not moduleStopped and catalogLoaded then
        reconcileCatalogReservations(true)
    end
end)

function m.EnsureBillboardsCatalog(cb)
    if moduleStopped then
        cb({})
        return
    end

    if catalogLoaded then
        cb(m.billboards)
        return
    end

    pendingCatalogCallbacks[#pendingCatalogCallbacks + 1] = cb
    if catalogLoading then
        return
    end

    catalogLoading = true
    local reqSession = catalogSessionToken

    m:EmitServerCb('getBillboards', function(billboardsFromServer)
        if moduleStopped or reqSession ~= catalogSessionToken then
            return
        end

        catalogLoading = false

        m.billboards = billboardsFromServer or {}
        table.wipe(catalogById)

        for i = 1, #m.billboards do
            local bb = m.billboards[i]
            catalogById[tostring(bb.id)] = bb
        end

        if WorldSync.IsSnapshotApplied() then
            reconcileCatalogReservations(false)
        end

        if #m.billboards > 0 then
            catalogLoaded = true
        end

        local callbacks = pendingCatalogCallbacks
        pendingCatalogCallbacks = {}
        for i = 1, #callbacks do
            callbacks[i](m.billboards)
        end
    end)
end

local function hasJobManageBillboardsPermission(job)
    local gradeIdx, grade = CPlayer.GetCharacterSocietyGrade(job, job.gradeId)
    if gradeIdx == -1 then
        return false
    end

    local perm = E.SGPermissions.MANAGE_BILLBOARDS
    return (grade.permissions & perm) ~= 0
end

m:On("openReservations", function(job)
    if moduleStopped or not ui.vueUi then return end
    currentJob = job

    if not hasJobManageBillboardsPermission(currentJob) then
        GAME.Notification(i18n('billboards_no_permission'))
        return
    end

    local reqSession = catalogSessionToken
    m.EnsureBillboardsCatalog(function(allBillboards)
        if moduleStopped or reqSession ~= catalogSessionToken then
            return
        end
        m:EmitServerCb('getSettings', function(settings)
            if moduleStopped or reqSession ~= catalogSessionToken then
                return
            end
            local pricePerFacePerDay = settings and settings.pricePerFacePerDay or CFG.pricePerFacePerDay
            local maxReservationDays = settings and settings.maxReservationDays or CFG.maxReservationDays

            ui.vueUi:Focus(true, false)

            local billboardsData = {}

            for i = 1, #allBillboards do
                local bb = allBillboards[i]
                if not bb.model or not CFG.models[bb.model] then
                    goto continue
                end

                local streetNameHash = GAME.GetStreetNameAtCoord(bb.pos.xyz)
                local streetName = GAME.GetStreetNameFromHashKey(streetNameHash)
                table.insert(billboardsData, {
                    id = bb.id,
                    name = streetName or "Unknown",
                    pos = bb.pos,
                    reservation = bb.reservation,
                    faces = #CFG.models[bb.model].faces,
                    pricePerDay = pricePerFacePerDay * #CFG.models[bb.model].faces,
                    maxDays = maxReservationDays,
                    width = CFG.models[bb.model].size.w,
                    height = CFG.models[bb.model].size.h,
                    preview = bb.preview
                })
                ::continue::
            end

            local coords = CPlayer().Coords
            uiOpen = true
            ui.vueUi:SendMessage({
                action = "billboardReservation_setInterfaceData",
                interfaceId = 'billboardReservation',
                name = 'BillboardReservation',
                data = {
                    visible = true,
                    billboards = billboardsData,
                    isStaff = CPlayer.HasPermission('staff_remove_billboards'),
                    coords = coords
                }
            })
        end)
    end)
end)

m.UiReceivers = {
    ["billboardReservation_reserve"] = function(data, cb)
        m:EmitServer("reserveBillboard", data.billboardId, data.days, data.imageUrl, currentJob.id)
        cb("ok")
    end,
    ["billboardReservation_delete"] = function(data, cb)
        m:EmitServer("deleteBillboardAsStaff", data.billboardId)
        cb("ok")
    end,
    ["billboardReservation_hideUI"] = function(data, cb)
        uiOpen = false
        ui.vueUi:SendMessage({
            action = "billboardReservation_setInterfaceData",
            interfaceId = 'billboardReservation',
            data = { visible = false }
        })
        ui.vueUi:Unfocus()
        cb("ok")
    end
}

ui:On('ready', function()
    ui.vueUi:on('message', function(data, cb)
        local uiMessageCb = m.UiReceivers[data.action]
        if uiMessageCb then
            uiMessageCb(data, cb)
        end
    end)
end)

m:OnStart(function()
    moduleStopped = false
    if m.BillboardsSync:Count() > 0 then
        if visibilityLoopRunning then
            refreshVisibleBillboards()
        else
            wakeVisibilityLoop()
        end
    end
end)

m:OnStop(function()
    moduleStopped = true
    catalogSessionToken = catalogSessionToken + 1
    if uiOpen and ui.vueUi then
        ui.vueUi:SendMessage({
            action = "billboardReservation_setInterfaceData",
            interfaceId = 'billboardReservation',
            data = { visible = false }
        })
        ui.vueUi:Unfocus()
    end
    uiOpen = false
    catalogLoading = false
    catalogLoaded = false
    local callbacks = pendingCatalogCallbacks
    pendingCatalogCallbacks = {}
    for i = 1, #callbacks do
        callbacks[i]({})
    end
    for assetKey, asset in pairs(urlAssets) do
        if asset.decalManager then
            asset.decalManager:RemoveAll()
            asset.decalManager = nil
        end

        if asset.slot then
            m.ReleaseTextureSlot(asset.slot)
            asset.slot = nil
        end

        urlAssets[assetKey] = nil
    end

    table.wipe(shownBillboards)
    table.wipe(metaByNetId)
end)
