--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('graffiti-gta5')

local CFG = m:CFG()

local inventory = Modules.Get('inventory')

local items = Modules.Get('items')

local ui = Modules.Get('ui')

local target <const> = Modules.Get('target')

local rageMenu = Modules.Get('rage-menu')

local glm = require('glm')

local DEFAULT_UPLOAD_AUTH = 'kFL6y6vdyu1Zs6Pwsj2nYAlHuGDi17CH'

local TEXTURE_SIZE <const> = 512
local TEXTURE_QUALITY <const> = 0.5
local DEFAULT_TAG_ANIMATION_DURATION_MS <const> = 4500
local DEFAULT_CLEAN_ANIMATION_DURATION_MS <const> = 3000
local WALL_ANIMATION_TARGET_DISTANCE <const> = 0.35
local WALL_ANIMATION_MAX_APPROACH_WAIT_MS <const> = m.ANIMATION.approachMaxWait
local VISIBILITY_TICK_MS <const> = 250
local MAINTENANCE_INTERVAL_MS <const> = 2000
local IMAGE_RETRY_INTERVAL_MS <const> = 10000
local UPLOAD_ENDPOINT <const> = 'https://fmapi.net/api/image'
local UPLOAD_FIELD <const> = 'image'
local UPLOAD_AUTH_CONVAR <const> = 'seed_fmapi_image_api_key'
local DUI_DISPLAY_DISTANCE <const> = 100.0
local DUI_EXIT_DISTANCE <const> = 110.0
local DUI_DISPLAY_DIST_SQ <const> = DUI_DISPLAY_DISTANCE * DUI_DISPLAY_DISTANCE
local DUI_EXIT_DIST_SQ <const> = DUI_EXIT_DISTANCE * DUI_EXIT_DISTANCE
local ALWAYS_VISIBLE_DIST_SQ <const> = 4.0 * 4.0
local VIEW_ENTER_COS <const> = math.cos(math.rad(65.0))
local VIEW_EXIT_COS <const> = math.cos(math.rad(80.0))
local TARGET_ENTER_DIST_SQ <const> = 15.0 * 15.0
local TARGET_EXIT_DIST_SQ <const> = 20.0 * 20.0
local MAX_DISPLAYED_URLS <const> = 12
local MAX_DISPLAYED_GRAFFITIS <const> = 24
local BASE64_CACHE_LIMIT <const> = 24
local TUTORIAL_KVP_KEY <const> = 'graffiti_editor_tutorial'
local RECENT_TAGS_KVP_KEY <const> = 'graffiti_recent_tags'
local MAX_RECENT_TAGS <const> = 10

local POOL_TXD_NAME = 'seed_graffiti_pool'
local poolTxd = nil
local moduleStopped = false

local textureSlots = {}

local base64Cache = {}
local base64CacheTouch = {}
local base64CacheCount = 0
local base64TouchSeq = 0

local urlAssets = {}

local isPlacingGraffiti = false
local isPlacementPending = false

local PREVIEW_TXT_NAME <const> = 'graffiti_preview'
local previewTexture = nil
local placementToken = 0

local editorVisible = false

local currentCrewTags = {}
local canPublishGraffiti = true

local shownGraffitis = {}
local graffitiTargets = {}
local wakeVisibilityLoop = nil

local TOOL_KINDS_BY_GROUP <const> = {
    [`graffiti_tag_tool`] = 'tag',
    [`graffiti_clean_tool`] = 'clean'
}

local activeToolIds = {}

local validUrlCache = {}
local validUrlCacheCount = 0
local VALID_URL_CACHE_LIMIT <const> = 256

local function isValidGraffitiUrl(url)
    if type(url) ~= 'string' then
        return false
    end

    local cached = validUrlCache[url]
    if cached ~= nil then
        return cached
    end

    local valid = false
    if url:len() <= m.IMAGE_URL_MAX_LENGTH and not url:find('[^%w%-%._~/:]') then
        for i = 1, #m.IMAGE_HOSTS do
            local imageHost = m.IMAGE_HOSTS[i]

            if Utils.IsValidUrl(url, 'https', imageHost[1], imageHost[2]) then
                valid = true
                break
            end
        end
    end

    if validUrlCacheCount >= VALID_URL_CACHE_LIMIT then
        table.wipe(validUrlCache)
        validUrlCacheCount = 0
    end

    validUrlCache[url] = valid
    validUrlCacheCount = validUrlCacheCount + 1
    return valid
end

local function isStaticSurface(entity)
    return entity == 0 or not (NetworkGetEntityIsNetworked(entity) or IsEntityAttached(entity))
end

local function hasGraffitiRemoverItem()
    local personalInventory = CPlayer.GetCharacterInventory()
    return personalInventory ~= nil and personalInventory:HasItem(m.REMOVER_ITEM_NAME)
end

local function canRemoveGraffiti()
    return CPlayer.HasPermission(m.STAFF_REMOVE_PERMISSION) or hasGraffitiRemoverItem()
end

local function resolveAnimationData(animationCfg, fallbackDuration)
    if type(animationCfg) ~= 'table' then
        return nil, nil, fallbackDuration
    end

    local dict = type(animationCfg.dict) == 'string' and animationCfg.dict or nil
    local name = type(animationCfg.name) == 'string' and animationCfg.name or nil
    local duration = tonumber(animationCfg.duration) or fallbackDuration

    if duration <= 0 then
        duration = fallbackDuration
    else
        duration = math.floor(duration)
    end

    return dict, name, duration
end

local function waitForPedAtWallPosition(ped, targetPos)
    local startedAt = GetGameTimer()

    while (GetGameTimer() - startedAt) < WALL_ANIMATION_MAX_APPROACH_WAIT_MS do
        if IsEntityDead(ped) then
            return false
        end

        local currentPos = GetEntityCoords(ped)
        if #(currentPos - targetPos) <= WALL_ANIMATION_TARGET_DISTANCE then
            return true
        end

        Wait(0)
    end

    return false
end

local function playWallAnimation(pos, surface, animationCfg, fallbackDuration, fallbackScenario, progressText)
    if type(pos) ~= 'vector3' or type(surface) ~= 'vector3' then
        return
    end

    inventory.ClearHand()

    local ped = CPlayer().Ped

    local wallDistance = tonumber(type(animationCfg) == 'table' and animationCfg.wallDistance) or 0.5
    local offsetPos = pos + surface * wallDistance
    local heading = GetHeadingFromVector_2d(-surface.x, -surface.y)

    TaskGoStraightToCoord(
        ped,
        offsetPos.x, offsetPos.y, offsetPos.z,
        1.0, WALL_ANIMATION_MAX_APPROACH_WAIT_MS, heading, 0.0
    )

    waitForPedAtWallPosition(ped, offsetPos)

    SetEntityHeading(ped, heading)
    ClearPedTasks(ped)

    local animDict, animName, duration = resolveAnimationData(animationCfg, fallbackDuration)

    m:EmitServer('wallAnimationStarted')

    if progressText then
        SEED.Classes.ProgressBar(progressText, duration)
    end

    if animDict and animName then
        local freeAnimDict <const> = GAME.RequestAnimDict(animDict)
        TaskPlayAnim(ped, animDict, animName, 8.0, -8.0, duration, 1, 0.0, false, false, false)
        Wait(duration)
        freeAnimDict()
    elseif fallbackScenario then
        TaskStartScenarioInPlace(ped, fallbackScenario, 0, true)
        Wait(duration)
    else
        Wait(duration)
    end

    ClearPedTasks(ped)
    m:EmitServer('wallAnimationEnded')
end

local function runToolPtfx(tool, animationCfg)
    local ptfxCfg = animationCfg.ptfx
    if type(ptfxCfg) ~= 'table' then
        return
    end

    local toolId = tool.id
    activeToolIds[toolId] = true

    m:Thread(function()
        local animDict, animName = resolveAnimationData(animationCfg, 0)
        local freePtfx = GAME.RequestNamedPtfxAsset(ptfxCfg.asset, 50)
        local offset = ptfxCfg.offset or vec3(0)
        local rotation = ptfxCfg.rotation or vec3(0)
        local ptfx = nil

        while activeToolIds[toolId] and DoesEntityExist(tool.handle) do
            local isAnimating = not (animDict and animName) or IsEntityPlayingAnim(tool.toEntity, animDict, animName, 3)

            if isAnimating and not ptfx then
                UseParticleFxAsset(ptfxCfg.asset)
                ptfx = StartParticleFxLoopedOnEntity(
                    ptfxCfg.name, tool.handle,
                    offset.x, offset.y, offset.z,
                    rotation.x, rotation.y, rotation.z,
                    ptfxCfg.scale or 1.0, false, false, false
                )
            elseif not isAnimating and ptfx then
                StopParticleFxLooped(ptfx, false)
                ptfx = nil
            end

            Wait(100)
        end

        if ptfx then
            StopParticleFxLooped(ptfx, false)
        end

        activeToolIds[toolId] = nil
        freePtfx()
    end)
end

local function pushEditorData(data)
    if not ui.vueUi then
        return
    end

    ui.vueUi:SendMessage({
        action = 'graffitiEditor_setInterfaceData',
        interfaceId = 'graffitiEditor',
        name = 'GraffitiEditor',
        data = data
    })
end

local function buildUploadHeaders()
    local apiKey = GetConvar(UPLOAD_AUTH_CONVAR, DEFAULT_UPLOAD_AUTH)
    if apiKey == '' then
        apiKey = DEFAULT_UPLOAD_AUTH
    end

    return {
        Authorization = apiKey
    }
end

local function hideEditor()
    if not ui.vueUi or not editorVisible then
        return
    end

    editorVisible = false
    if not isPlacingGraffiti and not isPlacementPending then
        ui.SetHudHiddenBy('graffiti-gta5', false)
    end
    ui.vueUi:Unfocus()
    pushEditorData({
        visible = false
    })
end

local function getRecentTags()
    local stored = json.decode(GetResourceKvpString(RECENT_TAGS_KVP_KEY) or '[]')
    local tags = {}

    if type(stored) ~= 'table' then
        return tags
    end

    for i = 1, #stored do
        if type(stored[i]) == 'table' and isValidGraffitiUrl(stored[i].url) then
            tags[#tags + 1] = stored[i]
        end
    end

    return tags
end

local function rememberRecentTag(url, hash)
    if type(hash) ~= 'string' or not isValidGraffitiUrl(url) then
        return
    end

    local tags = { { url = url, hash = hash } }
    local storedTags = getRecentTags()

    for i = 1, #storedTags do
        local tag = storedTags[i]

        if #tags < MAX_RECENT_TAGS and tag.url ~= url and tag.hash ~= hash then
            tags[#tags + 1] = tag
        end
    end

    SetResourceKvp(RECENT_TAGS_KVP_KEY, json.encode(tags))

    if editorVisible then
        pushEditorData({
            recentTags = tags
        })
    end
end

local function sortCrewTags()
    table.sort(currentCrewTags, function(a, b)
        return (a.createdAt or 0) > (b.createdAt or 0)
    end)
end

local function upsertCrewTag(tag)
    local tagId = tostring(tag.id)

    for i = 1, #currentCrewTags do
        if tostring(currentCrewTags[i].id) == tagId then
            currentCrewTags[i] = tag
            sortCrewTags()
            return
        end
    end

    currentCrewTags[#currentCrewTags + 1] = tag
    sortCrewTags()
end

local function initPool()
    if poolTxd then
        return
    end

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
        name = ('graffiti_txt_%d'):format(slotId),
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
    if moduleStopped or next(asset.graffitis) == nil then
        urlAssets[asset.url] = nil
        return
    end

    local slot, failure = prepareSlotWithBase64(asset.url, base64)
    if not slot then
        evictCachedBase64(asset.url)
        IO.Warn(('[graffiti] no texture for %s: %s'):format(asset.url, failure))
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
    for graffitiId in pairs(asset.graffitis) do
        local graffitiData = m.GraffitiSync:Get(graffitiId)
        if graffitiData then
            asset.graffitis[graffitiId] = decalManager:CreateDecal(graffitiData.pos, graffitiData.normal, graffitiData.size, graffitiId) or false
        else
            asset.graffitis[graffitiId] = nil
            shownGraffitis[graffitiId] = nil
        end
    end
    decalManager:EndBatch()

    if next(asset.graffitis) == nil then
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
            IO.Warn(('Failed to load graffiti image %s: %s'):format(asset.url, tostring(err)))
            asset.state = 'failed'
            asset.retryAt = GetGameTimer() + IMAGE_RETRY_INTERVAL_MS
            return
        end

        activateUrlAsset(asset, base64)
    end, TEXTURE_SIZE, TEXTURE_SIZE, TEXTURE_QUALITY, nil, true)
end

local function attachGraffitiDecal(graffitiId, graffitiData)
    if shownGraffitis[graffitiId] then
        return
    end

    shownGraffitis[graffitiId] = true

    local url = graffitiData.url
    local asset = urlAssets[url]

    if not asset then
        asset = {
            url = url,
            state = 'loading',
            retryAt = nil,
            slot = nil,
            decalManager = nil,
            graffitis = { [graffitiId] = true }
        }
        urlAssets[url] = asset
        startUrlAssetLoad(asset)
        return
    end

    if asset.state == 'ready' and asset.decalManager then
        asset.graffitis[graffitiId] = asset.decalManager:CreateDecal(graffitiData.pos, graffitiData.normal, graffitiData.size, graffitiId) or false
    else
        asset.graffitis[graffitiId] = true
    end
end

local function detachGraffitiDecal(graffitiId, urlOverride)
    if not shownGraffitis[graffitiId] then
        return
    end

    shownGraffitis[graffitiId] = nil

    local graffitiData = not urlOverride and m.GraffitiSync:Get(graffitiId) or nil
    local url = urlOverride or (graffitiData and graffitiData.url)
    local asset = url and urlAssets[url]

    if not asset then
        return
    end

    local decal = asset.graffitis[graffitiId]
    asset.graffitis[graffitiId] = nil

    if type(decal) == 'number' and asset.decalManager then
        asset.decalManager:RemoveDecal(decal, graffitiId)
    end

    if next(asset.graffitis) == nil then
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

local function ensureGraffitiTarget(graffitiId, graffitiData)
    if graffitiTargets[graffitiId] then
        return
    end

    local graffitiTarget = target.Sphere(
        { coords = graffitiData.pos, radius = (m.CANVAS.width * graffitiData.size) / 2 },
        { distance = CFG.MaxDistanceRemoval }
    )
    graffitiTargets[graffitiId] = graffitiTarget

    graffitiTarget:AddOption('Retirer', 'trash')
        :on('select', function()
            m:EmitServer('removeGraffiti', graffitiId)
        end)
        :UnlockWhen(function()
            return canRemoveGraffiti(), 'Dissolvant requis'
        end)

    graffitiTarget:AddOption('Supprimer entierement du serveur', 'ban')
        :on('select', function()
            m:EmitServer('purgeGraffitiTag', graffitiId)
        end)
        :ShowWhen(function()
            return CPlayer.HasPermission(m.STAFF_REMOVE_PERMISSION)
        end)
end

local function destroyGraffitiTarget(graffitiId)
    local graffitiTarget = graffitiTargets[graffitiId]
    if graffitiTarget then
        graffitiTarget:Destroy()
        graffitiTargets[graffitiId] = nil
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

local function compareGraffitiDist(a, b)
    return scratchDistancesSq[a] < scratchDistancesSq[b]
end

local function collectNearbyGraffiti(graffitiId, graffitiData)
    if not isValidGraffitiUrl(graffitiData.url) then
        return
    end

    local pos = graffitiData.pos

    local pdx = pos.x - scanPx
    local pdy = pos.y - scanPy
    local pdz = pos.z - scanPz
    local playerDistSq = pdx * pdx + pdy * pdy + pdz * pdz

    if graffitiTargets[graffitiId] then
        if playerDistSq <= TARGET_EXIT_DIST_SQ then
            scratchDesiredTargets[graffitiId] = true
        end
    elseif playerDistSq <= TARGET_ENTER_DIST_SQ then
        scratchDesiredTargets[graffitiId] = true
    end

    local cdx = pos.x - scanCx
    local cdy = pos.y - scanCy
    local cdz = pos.z - scanCz
    local camDistSq = cdx * cdx + cdy * cdy + cdz * cdz

    local wasShown = shownGraffitis[graffitiId] ~= nil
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
            scratchInView[scratchInViewLen] = graffitiId
            scratchDistancesSq[graffitiId] = camDistSq
        end
    end
end

local function refreshVisibleGraffitis()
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

    m.GraffitiSync:ForEachNearby(playerCoords, collectNearbyGraffiti)

    if scratchInViewLen == 0 and next(scratchDesiredTargets) == nil and next(graffitiTargets) == nil and next(shownGraffitis) == nil then
        return
    end

    table.wipe(scratchTargetsToDestroy)
    local targetsToDestroyLen = 0
    for graffitiId in pairs(graffitiTargets) do
        if not scratchDesiredTargets[graffitiId] then
            targetsToDestroyLen = targetsToDestroyLen + 1
            scratchTargetsToDestroy[targetsToDestroyLen] = graffitiId
        end
    end

    for i = 1, targetsToDestroyLen do
        destroyGraffitiTarget(scratchTargetsToDestroy[i])
    end

    for graffitiId in pairs(scratchDesiredTargets) do
        if not graffitiTargets[graffitiId] then
            local graffitiData = m.GraffitiSync:Get(graffitiId)
            if graffitiData then
                ensureGraffitiTarget(graffitiId, graffitiData)
            end
        end
    end

    if scratchInViewLen > 1 then
        table.sort(scratchInView, compareGraffitiDist)
    end

    table.wipe(scratchDesiredShown)
    table.wipe(scratchSelectedUrls)
    local selectedUrlCount = 0
    local selectedCount = 0

    for i = 1, scratchInViewLen do
        if selectedCount >= MAX_DISPLAYED_GRAFFITIS then
            break
        end

        local graffitiId = scratchInView[i]
        local graffitiData = m.GraffitiSync:Get(graffitiId)
        local url = graffitiData and graffitiData.url

        if url then
            if scratchSelectedUrls[url] then
                scratchDesiredShown[graffitiId] = true
                selectedCount = selectedCount + 1
            elseif selectedUrlCount < MAX_DISPLAYED_URLS then
                scratchSelectedUrls[url] = true
                selectedUrlCount = selectedUrlCount + 1
                scratchDesiredShown[graffitiId] = true
                selectedCount = selectedCount + 1
            end
        end
    end

    table.wipe(scratchToDetach)
    local toDetachLen = 0
    for graffitiId in pairs(shownGraffitis) do
        if not scratchDesiredShown[graffitiId] then
            toDetachLen = toDetachLen + 1
            scratchToDetach[toDetachLen] = graffitiId
        end
    end

    for i = 1, toDetachLen do
        detachGraffitiDecal(scratchToDetach[i])
    end

    for graffitiId in pairs(scratchDesiredShown) do
        if not shownGraffitis[graffitiId] then
            local graffitiData = m.GraffitiSync:Get(graffitiId)
            if graffitiData then
                attachGraffitiDecal(graffitiId, graffitiData)
            end
        end
    end
end

local function getGraffitiFootprintRadius(size)
    return (m.CANVAS.width * size) / 2
end

local overlapCheckPos, overlapCheckNormal, overlapCheckRadius, overlapCheckMargin, overlapFound = nil, nil, 0, 0, false

local function checkOverlapCandidate(_, graffiti)
    if overlapFound then
        return
    end

    local otherNormal = graffiti.normal
    local facesSameSide = type(otherNormal) ~= 'vector3' or glm.dot(overlapCheckNormal, otherNormal) > 0

    if facesSameSide then
        local minDistance = overlapCheckRadius + getGraffitiFootprintRadius(tonumber(graffiti.size) or m.DUI_SIZE.default) + overlapCheckMargin

        if #(graffiti.pos - overlapCheckPos) < minDistance then
            overlapFound = true
        end
    end
end

local function isOverlappingGraffiti(pos, normal, size)
    local overlap = CFG.Overlap
    if not overlap or not overlap.enabled then
        return false
    end

    overlapCheckPos = pos
    overlapCheckNormal = normal
    overlapCheckRadius = getGraffitiFootprintRadius(size)
    overlapCheckMargin = tonumber(overlap.margin) or 0
    overlapFound = false

    m.GraffitiSync:ForEachNearby(pos, checkOverlapCandidate)

    return overlapFound
end

local startGraffitiPlacement

ui:On('ready', function()
    ui.vueUi:on('message', function(data, cb)
        if data.action == 'graffitiEditor_hideUI' then
            hideEditor()
            cb({ ok = true })
            return
        end

        if data.action == 'graffitiEditor_submit' then
            m:EmitServerCb('publishGraffiti', function(result)
                if result and result.ok then
                    rememberRecentTag(data.imageUrl, data.hash)
                end

                cb(result or { ok = false, error = i18n('graffiti_error_publish_failed') })
            end, data.itemUniqueId, data.imageUrl)
            return
        end

        if data.action == 'graffitiEditor_rememberTag' then
            rememberRecentTag(data.imageUrl, data.hash)
            cb({ ok = true })
            return
        end

        if data.action == 'graffitiEditor_placeTag' then
            if moduleStopped or isPlacingGraffiti or isPlacementPending or (type(data.tagId) ~= 'string' and type(data.tagId) ~= 'number') then
                cb({ ok = false, error = i18n('graffiti_error_invalid_tag') })
                return
            end

            hideEditor()
            m:EmitServer('startTagPlacement', data.tagId)
            cb({ ok = true })
            return
        end

        if data.action == 'graffitiEditor_placeDraft' then
            if moduleStopped or isPlacingGraffiti or isPlacementPending or not isValidGraffitiUrl(data.imageUrl) then
                cb({ ok = false, error = i18n('graffiti_error_place_failed') })
                return
            end

            local imageUrl = data.imageUrl
            isPlacementPending = true
            rememberRecentTag(imageUrl, data.hash)
            hideEditor()
            cb({ ok = true })
            m:Thread(function()
                startGraffitiPlacement(imageUrl)
            end)
            return
        end

        if data.action == 'graffitiEditor_deleteTag' then
            if type(data.tagId) ~= 'string' and type(data.tagId) ~= 'number' then
                cb({ ok = false })
                return
            end

            m:EmitServerCb('deleteGraffitiTag', function(result)
                cb(result or { ok = false })
            end, data.tagId)
            return
        end
    end)
end)

m:OnNet('openEditor', function(itemUniqueId, crewTags, canPublish, isCrewLeader)
    if moduleStopped or isPlacingGraffiti or isPlacementPending or not ui.vueUi then
        return
    end

    canPublishGraffiti = canPublish ~= false

    currentCrewTags = {}

    if type(crewTags) == 'table' then
        for i = 1, #crewTags do
            if type(crewTags[i]) == 'table' and isValidGraffitiUrl(crewTags[i].url) then
                currentCrewTags[#currentCrewTags + 1] = crewTags[i]
            end
        end
    end

    sortCrewTags()

    inventory.CloseInventory()

    editorVisible = true
    ui.SetHudHiddenBy('graffiti-gta5', true)
    ui.vueUi:Focus(true, false)

    local showTutorial <const> = GetResourceKvpInt(TUTORIAL_KVP_KEY) ~= 1

    SetResourceKvpInt(TUTORIAL_KVP_KEY, 1)

    pushEditorData({
        visible = true,
        itemUniqueId = tostring(itemUniqueId),
        canPublish = canPublishGraffiti,
        characterId = CPlayer.GetCharacterIdentifier(),
        canDeleteAnyTag = isCrewLeader == true,
        showTutorial = showTutorial,
        crewTags = currentCrewTags,
        recentTags = getRecentTags(),
        canvas = m.CANVAS,
        upload = {
            endpoint = UPLOAD_ENDPOINT,
            field = UPLOAD_FIELD,
            headers = buildUploadHeaders()
        }
    })
end)

m:OnNet('addCrewTag', function(tag)
    if type(tag) ~= 'table' or not isValidGraffitiUrl(tag.url) then
        return
    end

    upsertCrewTag(tag)

    if editorVisible and ui.vueUi then
        pushEditorData({
            crewTags = currentCrewTags
        })
    end
end)

m:OnNet('removeCrewTag', function(tagId)
    tagId = tostring(tagId)

    for i = #currentCrewTags, 1, -1 do
        if tostring(currentCrewTags[i].id) == tagId then
            table.remove(currentCrewTags, i)
        end
    end

    if editorVisible and ui.vueUi then
        pushEditorData({
            crewTags = currentCrewTags
        })
    end
end)

m:OnNet('receivedGraffitiAuthorInfo', function(accountId, firstname, lastname, removedCount)
    SEED.CopyToClipboard(accountId)
    GAME.Notification(("Graffiti supprime (%d retire(s) de la carte)\nCreateur : %s %s\nID de compte copie dans le presse-papier"):format(removedCount, firstname, lastname))
end)

local activePlacementToken = 0

function startGraffitiPlacement(url, tagId)
    isPlacementPending = false
    if moduleStopped or isPlacingGraffiti or not isValidGraffitiUrl(url) then
        if not isPlacingGraffiti and not editorVisible then
            ui.SetHudHiddenBy('graffiti-gta5', false)
        end
        return
    end

    isPlacingGraffiti = true
    inventory.CloseInventory()
    if ui.IsHudHiddenBy('graffiti-gta5') then
        ui.SetHudHiddenBy('graffiti-gta5', false)
    end
    ui.SetHudHiddenBy('graffiti-gta5', true, { [ui.HudComponent.HELP_CONTROLS] = true })
    inventory.ClearHand()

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
            if moduleStopped or token ~= placementToken or not isPlacingGraffiti then
                return
            end

            if err or not base64 then
                IO.Warn(('Failed to load graffiti image %s: %s'):format(url, tostring(err)))
                return
            end

            previewReady = setPreviewImage(base64)
            if previewReady then
                putCachedBase64(url, base64)
            end
        end, TEXTURE_SIZE, TEXTURE_SIZE, TEXTURE_QUALITY, nil, true)
    end

    local size = m.DUI_SIZE.default
    local player <const> = CPlayer()

    local instructionalButtonsMgr <const> = rageMenu.InstructionalButton.New()

    instructionalButtonsMgr:Add('Modifier la taille', 15)
    instructionalButtonsMgr:Add('Poser', 24)
    instructionalButtonsMgr:Add('Annuler', 25)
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

        local rPos, rDir = GAME.ScreenPositionToCameraRay(mx, my)
        local rayEnd = rPos + 100.0 * rDir

        local handle = StartExpensiveSynchronousShapeTestLosProbe(rPos.x, rPos.y, rPos.z, rayEnd.x, rayEnd.y, rayEnd.z, 1 | 16 | 64, PlayerPedId(), 7)
        local _, hit, pos, surface, entityHit = GetShapeTestResult(handle)

        local canPlace = hit ~= 0 and isStaticSurface(entityHit) and #(pos - player.Coords) < CFG.MaxDistancePlacement
        local isOverlapping = false

        if canPlace then
            surface = glm.normalize(surface)
            isOverlapping = isOverlappingGraffiti(pos, surface, size)
            canPlace = not isOverlapping
        end

        if canPlace and previewReady then
            local _, markerEuler = GAME.SurfaceNormalToMarkerRotation(surface)
            local markerPos = pos + surface * 0.1
            SEED.DrawTextureInWorld(POOL_TXD_NAME, PREVIEW_TXT_NAME, TEXTURE_SIZE, TEXTURE_SIZE, markerPos, markerEuler, size)
        end

        if IsDisabledControlJustReleased(0, 24) then
            if canPlace then
                m:EmitServer('createGraffiti', {
                    pos = pos,
                    normal = surface,
                    size = size,
                    tagId = tagId and tostring(tagId) or nil,
                    url = url
                })
                break
            elseif isOverlapping then
                GAME.Notification('~r~Action impossible~s~ : Un graffiti est deja present a cet emplacement.')
            end
        end

        if IsDisabledControlJustReleased(0, 25) then
            break
        end

        if IsDisabledControlJustReleased(0, 15) then
            size = math.min(m.DUI_SIZE.max, size + 0.0001)
        end

        if IsDisabledControlJustReleased(0, 14) then
            size = math.max(m.DUI_SIZE.min, size - 0.0001)
        end

        Wait(0)
    end

    instructionalButtonsMgr:Destroy()
    if not editorVisible then
        ui.SetHudHiddenBy('graffiti-gta5', false)
    end

    if activePlacementToken == token then
        activePlacementToken = 0
        isPlacingGraffiti = false
    end
end

m:OnNet('placeGraffiti', startGraffitiPlacement)

m:OnNet('graffitiAnimation', function(pos, surface)
    playWallAnimation(pos, surface, m.ANIMATION.tag, DEFAULT_TAG_ANIMATION_DURATION_MS, 'WORLD_HUMAN_SPRAY_PAINT', i18n('graffiti_tagging'))
end)

m:OnNet('graffitiCleanAnimation', function(pos, surface)
    playWallAnimation(pos, surface, m.ANIMATION.clean, DEFAULT_CLEAN_ANIMATION_DURATION_MS, nil)
end)

SEED.On('netAttachedEntityCreated', function(netAttachedEntity)
    if moduleStopped then
        return
    end
    local toolKind = TOOL_KINDS_BY_GROUP[netAttachedEntity.group]
    if not toolKind then
        return
    end

    local animationCfg = m.ANIMATION[toolKind]
    if type(animationCfg) == 'table' then
        runToolPtfx(netAttachedEntity, animationCfg)
    end
end)

SEED.On('netAttachedEntity:deleted', function(netAttachedEntity)
    if TOOL_KINDS_BY_GROUP[netAttachedEntity.group] then
        activeToolIds[netAttachedEntity.id] = nil
    end
end)

local function retryFailedUrlAssets(now)
    for _, asset in pairs(urlAssets) do
        if asset.state == 'failed' and asset.retryAt and asset.retryAt <= now and next(asset.graffitis) ~= nil then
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

            for graffitiId, decal in pairs(asset.graffitis) do
                if type(decal) ~= 'number' or not decalManager:IsDecalAlive(decal, graffitiId) then
                    if not assetHasDead then
                        assetHasDead = true
                        decalManager:BeginBatch()
                        batchedLen = batchedLen + 1
                        batchedManagers[batchedLen] = decalManager
                    end
                    if type(decal) == 'number' then
                        decalManager:PruneDeadDecal(decal, graffitiId)
                    end
                    asset.graffitis[graffitiId] = false
                    toRecreateLen = toRecreateLen + 1
                    toRecreate[toRecreateLen] = { asset = asset, graffitiId = graffitiId }
                end
            end
        end
    end

    for i = 1, toRecreateLen do
        local entry = toRecreate[i]
        local graffitiData = m.GraffitiSync:Get(entry.graffitiId)
        if graffitiData and entry.asset.decalManager then
            entry.asset.graffitis[entry.graffitiId] = entry.asset.decalManager:CreateDecal(graffitiData.pos, graffitiData.normal, graffitiData.size, entry.graffitiId) or false
        end
    end

    for i = 1, batchedLen do
        batchedManagers[i]:EndBatch()
    end
end

wakeVisibilityLoop = SEED.WakeThread(function()
    visibilityLoopRunning = true
    local nextMaintenanceAt = 0

    local ok, err = xpcall(function()
        while not moduleStopped and m.GraffitiSync:Count() > 0 do
            refreshVisibleGraffitis()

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

m.GraffitiSync:OnRemove(function(graffitiId, oldData)
    detachGraffitiDecal(graffitiId, oldData and oldData.url)
    destroyGraffitiTarget(graffitiId)
end)

m.GraffitiSync:OnBatchApplied(function()
    if moduleStopped then
        return
    end

    if m.GraffitiSync:Count() > 0 then
        if visibilityLoopRunning then
            refreshVisibleGraffitis()
        else
            wakeVisibilityLoop()
        end
    else
        refreshVisibleGraffitis()
    end
end)

m:OnStart(function()
    moduleStopped = false
    if m.GraffitiSync:Count() > 0 then
        if visibilityLoopRunning then
            refreshVisibleGraffitis()
        else
            wakeVisibilityLoop()
        end
    end
end)

m:OnStop(function()
    moduleStopped = true
    isPlacementPending = false
    placementToken = placementToken + 1
    if editorVisible then
        hideEditor()
    end
    table.wipe(activeToolIds)
    table.wipe(validUrlCache)
    validUrlCacheCount = 0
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

    for graffitiId in pairs(graffitiTargets) do
        destroyGraffitiTarget(graffitiId)
    end

    table.wipe(shownGraffitis)
end)
