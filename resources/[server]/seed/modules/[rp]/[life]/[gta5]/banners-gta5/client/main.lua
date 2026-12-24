--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('banners-gta5')

local CFG = m:CFG()

local target <const> = Modules.Get("target")

local inventory = Modules.Get('inventory')

local items = Modules.Get('items')

local rageMenu = Modules.Get('rage-menu')

local moduleStopped = false

local glm = require("glm")

local TEXTURE_SIZE <const> = 512
local TEXTURE_QUALITY <const> = 0.5
local VISIBILITY_TICK_MS <const> = 250
local MAINTENANCE_INTERVAL_MS <const> = 2000
local IMAGE_RETRY_INTERVAL_MS <const> = 10000
local DUI_DISPLAY_DISTANCE <const> = CFG.DuiDisplayDistance or 100.0
local DUI_EXIT_DISTANCE <const> = DUI_DISPLAY_DISTANCE + 10.0
local DUI_DISPLAY_DIST_SQ <const> = DUI_DISPLAY_DISTANCE * DUI_DISPLAY_DISTANCE
local DUI_EXIT_DIST_SQ <const> = DUI_EXIT_DISTANCE * DUI_EXIT_DISTANCE
local ALWAYS_VISIBLE_DIST_SQ <const> = 4.0 * 4.0
local VIEW_ENTER_COS <const> = math.cos(math.rad(65.0))
local VIEW_EXIT_COS <const> = math.cos(math.rad(80.0))
local TARGET_ENTER_DIST_SQ <const> = 15.0 * 15.0
local TARGET_EXIT_DIST_SQ <const> = 20.0 * 20.0
local MAX_DISPLAYED_URLS <const> = 8
local MAX_DISPLAYED_BANNERS <const> = 20
local BASE64_CACHE_LIMIT <const> = 24

local POOL_TXD_NAME = "seed_banner_pool"
local poolTxd = nil

local textureSlots = {}

local base64Cache = {}
local base64CacheTouch = {}
local base64CacheCount = 0
local base64TouchSeq = 0

local urlAssets = {}

local shownBanners = {}
local bannerTargets = {}

local isPlacingBanner = false

local PREVIEW_TXT_NAME <const> = 'banner_preview'
local previewTexture = nil
local placementToken = 0

local function initPool()
    if poolTxd then return end
    poolTxd = CreateRuntimeTxd(POOL_TXD_NAME)
end

local function getCachedBase64(url)
    local cached = base64Cache[url]
    if cached then
        base64TouchSeq = base64TouchSeq + 1
        base64CacheTouch[url] = base64TouchSeq
    end

    return cached
end

local function putCachedBase64(url, base64)
    if not base64Cache[url] then
        if base64CacheCount >= BASE64_CACHE_LIMIT then
            local oldestUrl = nil
            local oldestTouch = math.huge

            for cachedUrl, touch in pairs(base64CacheTouch) do
                if touch < oldestTouch then
                    oldestTouch = touch
                    oldestUrl = cachedUrl
                end
            end

            if oldestUrl then
                base64Cache[oldestUrl] = nil
                base64CacheTouch[oldestUrl] = nil
                base64CacheCount = base64CacheCount - 1
            end
        end

        base64CacheCount = base64CacheCount + 1
    end

    base64TouchSeq = base64TouchSeq + 1
    base64Cache[url] = base64
    base64CacheTouch[url] = base64TouchSeq
end

local function evictCachedBase64(url)
    if base64Cache[url] ~= nil then
        base64Cache[url] = nil
        base64CacheTouch[url] = nil
        base64CacheCount = math.max(0, base64CacheCount - 1)
    end
end

local function acquireSlotForUrl(url)
    local lruSlot = nil
    local lruTime = math.huge

    for i = 1, #textureSlots do
        local slot = textureSlots[i]
        if not slot.isUsed then
            if slot.txdObject and slot.url == url then
                slot.isUsed = true
                return slot, true
            end

            if slot.lastUsedAt < lruTime then
                lruTime = slot.lastUsedAt
                lruSlot = slot
            end
        end
    end

    if lruSlot then
        lruSlot.isUsed = true
        return lruSlot, false
    end

    local slotId = #textureSlots + 1
    local slot = {
        name = ('banner_txt_%d'):format(slotId),
        txdObject = nil,
        isUsed = true,
        url = nil,
        lastUsedAt = 0
    }

    textureSlots[slotId] = slot
    return slot, false
end

local function releaseSlot(slot)
    if not slot then
        return
    end

    slot.isUsed = false
    slot.lastUsedAt = GetGameTimer()
end

local function prepareSlotWithBase64(url, base64)
    initPool()

    if not poolTxd then
        return nil, 'no runtime txd'
    end

    local slot, alreadyUploaded = acquireSlotForUrl(url)

    if not slot.txdObject then
        slot.txdObject = CreateRuntimeTexture(poolTxd, slot.name, TEXTURE_SIZE, TEXTURE_SIZE)
        if not slot.txdObject then
            slot.url = nil
            releaseSlot(slot)
            return nil, ('no runtime texture %s'):format(slot.name)
        end
        alreadyUploaded = false
    end

    if alreadyUploaded then
        return slot, nil
    end

    local success = SetRuntimeTextureImage(slot.txdObject, base64)
    if success then
        slot.url = url
        return slot, nil
    end

    slot.url = nil
    releaseSlot(slot)
    return nil, ('image refused (%s, %d chars)'):format(base64:sub(1, 23), #base64)
end

local function setPreviewImage(base64)
    initPool()

    if not poolTxd then
        return false
    end

    if not previewTexture then
        previewTexture = CreateRuntimeTexture(poolTxd, PREVIEW_TXT_NAME, TEXTURE_SIZE, TEXTURE_SIZE)
        if not previewTexture then
            return false
        end
    end

    return SetRuntimeTextureImage(previewTexture, base64) and true or false
end

local function activateUrlAsset(asset, base64)
    if moduleStopped or next(asset.banners) == nil then
        urlAssets[asset.url] = nil
        return
    end

    local slot, failure = prepareSlotWithBase64(asset.url, base64)
    if not slot then
        evictCachedBase64(asset.url)
        IO.Warn(('[banners] no texture for %s: %s'):format(asset.url, failure))
        asset.state = 'failed'
        asset.retryAt = GetGameTimer() + IMAGE_RETRY_INTERVAL_MS
        return
    end

    putCachedBase64(asset.url, base64)

    local decalManager = SEED.Classes.DecalManager(POOL_TXD_NAME, slot.name, TEXTURE_SIZE, TEXTURE_SIZE, false)
    asset.slot = slot
    asset.decalManager = decalManager
    asset.state = 'ready'
    asset.retryAt = nil

    decalManager:BeginBatch()
    for bannerId in pairs(asset.banners) do
        local bannerData = m.BannersSync:Get(bannerId)
        if bannerData then
            asset.banners[bannerId] = decalManager:CreateDecal(bannerData.pos, bannerData.normal, bannerData.size, bannerId) or false
        else
            asset.banners[bannerId] = nil
            shownBanners[bannerId] = nil
        end
    end
    decalManager:EndBatch()

    if next(asset.banners) == nil then
        decalManager:RemoveAll()
        asset.decalManager = nil
        releaseSlot(slot)
        asset.slot = nil
        urlAssets[asset.url] = nil
    end
end

local function startUrlAssetLoad(asset)
    asset.state = 'loading'
    asset.retryAt = nil

    local cached = getCachedBase64(asset.url)
    if cached then
        activateUrlAsset(asset, cached)
        return
    end

    SEED.ImageToBase64(asset.url, function(err, base64)
        local currentAsset = urlAssets[asset.url]
        if currentAsset ~= asset then
            return
        end

        if err or not base64 then
            IO.Warn(('Failed to load banner image %s: %s'):format(asset.url, tostring(err)))
            asset.state = 'failed'
            asset.retryAt = GetGameTimer() + IMAGE_RETRY_INTERVAL_MS
            return
        end

        activateUrlAsset(asset, base64)
    end, TEXTURE_SIZE, TEXTURE_SIZE, TEXTURE_QUALITY, nil, true)
end

local function attachBannerDecal(bannerId, bannerData)
    if shownBanners[bannerId] then
        return
    end

    shownBanners[bannerId] = true

    local url = bannerData.url
    local asset = urlAssets[url]

    if not asset then
        asset = {
            url = url,
            state = 'loading',
            retryAt = nil,
            slot = nil,
            decalManager = nil,
            banners = { [bannerId] = true }
        }
        urlAssets[url] = asset
        startUrlAssetLoad(asset)
        return
    end

    if asset.state == 'ready' and asset.decalManager then
        asset.banners[bannerId] = asset.decalManager:CreateDecal(bannerData.pos, bannerData.normal, bannerData.size, bannerId) or false
    else
        asset.banners[bannerId] = true
    end
end

local function detachBannerDecal(bannerId, urlOverride)
    if not shownBanners[bannerId] then
        return
    end

    shownBanners[bannerId] = nil

    local bannerData = not urlOverride and m.BannersSync:Get(bannerId) or nil
    local url = urlOverride or (bannerData and bannerData.url)
    local asset = url and urlAssets[url]

    if not asset then
        return
    end

    local decal = asset.banners[bannerId]
    asset.banners[bannerId] = nil

    if type(decal) == 'number' and asset.decalManager then
        asset.decalManager:RemoveDecal(decal, bannerId)
    end

    if next(asset.banners) == nil then
        if asset.decalManager then
            asset.decalManager:RemoveAll()
            asset.decalManager = nil
        end

        if asset.slot then
            releaseSlot(asset.slot)
            asset.slot = nil
        end

        urlAssets[url] = nil
    end
end

local function ensureBannerTarget(bannerId, bannerData)
    if bannerTargets[bannerId] then
        return
    end

    local ownerCharId = bannerData.characterId
    local bannerTarget = target.Sphere({ coords = bannerData.pos, radius = (1000 * bannerData.size) / 2 })
    bannerTargets[bannerId] = bannerTarget

    bannerTarget:AddOption("Retirer", 'trash')
        :on('select', function()
            m:EmitServer("removeBanner", bannerId)
        end)
        :ShowWhen(function()
            local charId = CPlayer.GetCharacterIdentifier()
            if not charId then
                return false
            end

            return tostring(charId) == ownerCharId or CPlayer.HasPermission('staff_remove_billboards')
        end)

    bannerTarget:AddOption("Informations", 'info')
        :on('select', function()
            m:EmitServer("getBannerOwner", bannerId)
        end)
        :ShowWhen(function()
            return CPlayer.HasPermission('staff_remove_billboards')
        end)
end

local function destroyBannerTarget(bannerId)
    local bannerTarget = bannerTargets[bannerId]
    if bannerTarget then
        bannerTarget:Destroy()
        bannerTargets[bannerId] = nil
    end
end

local scratchInView = {}
local scratchInViewLen = 0
local scratchDistancesSq = {}
local scratchDesiredTargets = {}
local scratchTargetsToDestroy = {}
local scratchDesiredShown = {}
local scratchSelectedUrls = {}
local scratchToDetach = {}
local visibilityLoopRunning = false

local scanPx, scanPy, scanPz = 0.0, 0.0, 0.0
local scanCx, scanCy, scanCz = 0.0, 0.0, 0.0
local scanFwdX, scanFwdY, scanFwdZ = 0.0, 0.0, 0.0

local function compareBannerDist(a, b)
    return scratchDistancesSq[a] < scratchDistancesSq[b]
end

local function collectNearbyBanner(bannerId, bannerData)
    local pos = bannerData.pos

    local pdx = pos.x - scanPx
    local pdy = pos.y - scanPy
    local pdz = pos.z - scanPz
    local playerDistSq = pdx * pdx + pdy * pdy + pdz * pdz

    if bannerTargets[bannerId] then
        if playerDistSq <= TARGET_EXIT_DIST_SQ then
            scratchDesiredTargets[bannerId] = true
        end
    elseif playerDistSq <= TARGET_ENTER_DIST_SQ then
        scratchDesiredTargets[bannerId] = true
    end

    local cdx = pos.x - scanCx
    local cdy = pos.y - scanCy
    local cdz = pos.z - scanCz
    local camDistSq = cdx * cdx + cdy * cdy + cdz * cdz

    local wasShown = shownBanners[bannerId] ~= nil
    local maxDistSq = wasShown and DUI_EXIT_DIST_SQ or DUI_DISPLAY_DIST_SQ

    if camDistSq <= maxDistSq then
        local isVisible = camDistSq <= ALWAYS_VISIBLE_DIST_SQ
        if not isVisible then
            local invDist = 1.0 / math.sqrt(camDistSq)
            local dot = (cdx * scanFwdX + cdy * scanFwdY + cdz * scanFwdZ) * invDist
            isVisible = dot >= (wasShown and VIEW_EXIT_COS or VIEW_ENTER_COS)
        end

        if isVisible then
            scratchInViewLen = scratchInViewLen + 1
            scratchInView[scratchInViewLen] = bannerId
            scratchDistancesSq[bannerId] = camDistSq
        end
    end
end

local function refreshVisibleBanners()
    local playerCoords = CPlayer().Coords
    local camCoords = GetFinalRenderedCamCoord()
    local camRot = GetFinalRenderedCamRot(2)

    local radZ = math.rad(camRot.z)
    local radX = math.rad(camRot.x)
    local cosX = math.cos(radX)

    scanPx, scanPy, scanPz = playerCoords.x, playerCoords.y, playerCoords.z
    scanCx, scanCy, scanCz = camCoords.x, camCoords.y, camCoords.z
    scanFwdX = -math.sin(radZ) * cosX
    scanFwdY = math.cos(radZ) * cosX
    scanFwdZ = math.sin(radX)

    table.wipe(scratchInView)
    table.wipe(scratchDistancesSq)
    table.wipe(scratchDesiredTargets)
    scratchInViewLen = 0

    m.BannersSync:ForEachNearby(playerCoords, collectNearbyBanner)

    if scratchInViewLen == 0 and next(scratchDesiredTargets) == nil and next(bannerTargets) == nil and next(shownBanners) == nil then
        return
    end

    table.wipe(scratchTargetsToDestroy)
    local targetsToDestroyLen = 0
    for bannerId in pairs(bannerTargets) do
        if not scratchDesiredTargets[bannerId] then
            targetsToDestroyLen = targetsToDestroyLen + 1
            scratchTargetsToDestroy[targetsToDestroyLen] = bannerId
        end
    end

    for i = 1, targetsToDestroyLen do
        destroyBannerTarget(scratchTargetsToDestroy[i])
    end

    for bannerId in pairs(scratchDesiredTargets) do
        if not bannerTargets[bannerId] then
            local bannerData = m.BannersSync:Get(bannerId)
            if bannerData then
                ensureBannerTarget(bannerId, bannerData)
            end
        end
    end

    if scratchInViewLen > 1 then
        table.sort(scratchInView, compareBannerDist)
    end

    table.wipe(scratchDesiredShown)
    table.wipe(scratchSelectedUrls)
    local selectedUrlCount = 0
    local selectedCount = 0

    for i = 1, scratchInViewLen do
        if selectedCount >= MAX_DISPLAYED_BANNERS then
            break
        end

        local bannerId = scratchInView[i]
        local bannerData = m.BannersSync:Get(bannerId)
        local url = bannerData and bannerData.url

        if url and url ~= '' then
            if scratchSelectedUrls[url] then
                scratchDesiredShown[bannerId] = true
                selectedCount = selectedCount + 1
            elseif selectedUrlCount < MAX_DISPLAYED_URLS then
                scratchSelectedUrls[url] = true
                selectedUrlCount = selectedUrlCount + 1
                scratchDesiredShown[bannerId] = true
                selectedCount = selectedCount + 1
            end
        end
    end

    table.wipe(scratchToDetach)
    local toDetachLen = 0
    for bannerId in pairs(shownBanners) do
        if not scratchDesiredShown[bannerId] then
            toDetachLen = toDetachLen + 1
            scratchToDetach[toDetachLen] = bannerId
        end
    end

    for i = 1, toDetachLen do
        detachBannerDecal(scratchToDetach[i])
    end

    for bannerId in pairs(scratchDesiredShown) do
        if not shownBanners[bannerId] then
            local bannerData = m.BannersSync:Get(bannerId)
            if bannerData then
                attachBannerDecal(bannerId, bannerData)
            end
        end
    end
end

local function retryFailedUrlAssets(now)
    for _, asset in pairs(urlAssets) do
        if asset.state == 'failed' and asset.retryAt and asset.retryAt <= now and next(asset.banners) ~= nil then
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

            for bannerId, decal in pairs(asset.banners) do
                if type(decal) ~= 'number' or not decalManager:IsDecalAlive(decal, bannerId) then
                    if not assetHasDead then
                        assetHasDead = true
                        decalManager:BeginBatch()
                        batchedLen = batchedLen + 1
                        batchedManagers[batchedLen] = decalManager
                    end
                    if type(decal) == 'number' then
                        decalManager:PruneDeadDecal(decal, bannerId)
                    end
                    asset.banners[bannerId] = false
                    toRecreateLen = toRecreateLen + 1
                    toRecreate[toRecreateLen] = { asset = asset, bannerId = bannerId }
                end
            end
        end
    end

    for i = 1, toRecreateLen do
        local entry = toRecreate[i]
        local bannerData = m.BannersSync:Get(entry.bannerId)
        if bannerData and entry.asset.decalManager then
            entry.asset.banners[entry.bannerId] = entry.asset.decalManager:CreateDecal(bannerData.pos, bannerData.normal, bannerData.size, entry.bannerId) or false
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
        while not moduleStopped and m.BannersSync:Count() > 0 do
            refreshVisibleBanners()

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

m.BannersSync:OnRemove(function(bannerId, oldData)
    detachBannerDecal(bannerId, oldData and oldData.url)
    destroyBannerTarget(bannerId)
end)

m.BannersSync:OnBatchApplied(function()
    if moduleStopped then
        return
    end

    if m.BannersSync:Count() > 0 then
        if visibilityLoopRunning then
            refreshVisibleBanners()
        else
            wakeVisibilityLoop()
        end
    else
        refreshVisibleBanners()
    end
end)

local activePlacementToken = 0

m:OnNet("placeBanner", function(url, stackKey)
    if moduleStopped or isPlacingBanner or type(url) ~= 'string' then
        return
    end

    isPlacingBanner = true
    inventory.CloseInventory()

    placementToken = placementToken + 1
    local token <const> = placementToken
    activePlacementToken = token
    local previewReady = false

    local cachedPreview = getCachedBase64(url)
    if cachedPreview then
        previewReady = setPreviewImage(cachedPreview)
        if not previewReady then
            evictCachedBase64(url)
        end
    end

    if not previewReady then
        SEED.ImageToBase64(url, function(err, base64)
            if moduleStopped or token ~= placementToken or not isPlacingBanner then
                return
            end

            if err or not base64 then
                IO.Warn(('Failed to load banner image: %s'):format(tostring(err)))
                return
            end

            previewReady = setPreviewImage(base64)
            if previewReady then
                putCachedBase64(url, base64)
            end
        end, TEXTURE_SIZE, TEXTURE_SIZE, TEXTURE_QUALITY, nil, true)
    end

    local size = CFG.DuiSize.default
    local player <const> = CPlayer()

    local instructionalButtonsMgr <const> = rageMenu.InstructionalButton.New()

    instructionalButtonsMgr:Add("Modifier la taille", 15)
    instructionalButtonsMgr:Add("Placer", 24)
    instructionalButtonsMgr:Add("Annuler", 25)

    instructionalButtonsMgr:Refresh()
    instructionalButtonsMgr:Visible(true)

    while not moduleStopped and token == placementToken do
        if player.Dead or player.InVehicle or player.KnockedOut or (items ~= nil and items.IsPlayerCuffed()) or IsPedRagdoll(player.Ped) then
            break
        end

        instructionalButtonsMgr:Draw()
        SetMouseCursorActiveThisFrame()
        DisableAllControlActions(0)
        local mx = GetDisabledControlNormal(0, 239)
        local my = GetDisabledControlNormal(0, 240)

        local r_pos, r_dir = GAME.ScreenPositionToCameraRay(mx, my)
        local b = r_pos + 100.0 * r_dir

        local handle = StartExpensiveSynchronousShapeTestLosProbe(r_pos.x, r_pos.y, r_pos.z, b.x, b.y, b.z, 1|8|16|64, PlayerPedId(), 7)
        local _, hit, pos, surface, _ = GetShapeTestResult(handle)

        local canPlace = hit ~= 0 and #(pos - CPlayer().Coords) < CFG.MaxDistancePlacement

        if canPlace then
            surface = glm.normalize(surface)

            if previewReady then
                local _, m_euler = GAME.SurfaceNormalToMarkerRotation(surface)
                local m_pos = pos + surface * 0.1
                SEED.DrawTextureInWorld(POOL_TXD_NAME, PREVIEW_TXT_NAME, TEXTURE_SIZE, TEXTURE_SIZE, m_pos, m_euler, size)
            end
        end

        if IsDisabledControlJustReleased(0, 24) then
            if canPlace then
                m:EmitServer("createBanner", {
                    pos = pos,
                    normal = surface,
                    size = size,
                    stackKey = stackKey
                })
                break
            end
        end

        if IsDisabledControlJustReleased(0, 25) then
            break
        end

        if IsDisabledControlJustReleased(0, 15) then
            size = math.min(CFG.DuiSize.max, size + 0.0001)
        end

        if IsDisabledControlJustReleased(0, 14) then
            size = math.max(CFG.DuiSize.min, size - 0.0001)
        end

        Wait(0)
    end

    instructionalButtonsMgr:Destroy()

    if activePlacementToken == token then
        activePlacementToken = 0
        isPlacingBanner = false
    end
end)

m:OnNet("bannerAnimation", function(pos, surface)
    local anim = {
        dict = "anim@amb@nightclub@poster@",
        clip = "poster_placement"
    }

    local offsetPos = pos + surface * 0.5
    local heading = GetHeadingFromVector_2d(-surface.x, -surface.y)
    TaskGoStraightToCoord(
        CPlayer().Ped,
        offsetPos.x, offsetPos.y, offsetPos.z,
        1.0, 1000, heading, 0.0
    )

    Wait(1000)

    local freeDict = GAME.RequestAnimDict(anim.dict)
    TaskPlayAnimAdvanced(
        CPlayer().Ped,
        anim.dict, anim.clip,
        offsetPos.x, offsetPos.y, offsetPos.z, 0.0, 0.0, heading,
        8.0, 8.0, -1, 48, 0, 2, 0
    )

    freeDict()
end)

m:OnNet("receivedBannerOwnerInfo", function(accountId, firstname, lastname)
    SEED.CopyToClipboard(accountId)
    GAME.Notification(("Propriétaire de la bannière : %s %s\nID de compte copié dans le presse-papier"):format(firstname, lastname))
end)

m:OnStart(function()
    moduleStopped = false
    if m.BannersSync:Count() > 0 then
        if visibilityLoopRunning then
            refreshVisibleBanners()
        else
            wakeVisibilityLoop()
        end
    end
end)

m:OnStop(function()
    moduleStopped = true
    placementToken = placementToken + 1
    for url, asset in pairs(urlAssets) do
        if asset.decalManager then
            asset.decalManager:RemoveAll()
            asset.decalManager = nil
        end

        if asset.slot then
            releaseSlot(asset.slot)
            asset.slot = nil
        end

        urlAssets[url] = nil
    end

    for bannerId in pairs(bannerTargets) do
        destroyBannerTarget(bannerId)
    end

    table.wipe(shownBanners)
end)
