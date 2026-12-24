--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('restaurant')

local target = Modules.Get('target')
local netEvent = Modules.Get('net-event')

local worldEditorMod = Modules.Get('world-editor')

local SCALEFORMS_COUNT <const> = 5
local ALLOWED_MATERIAL_HASHES <const> = {
    [rageE.MaterialHashes.Concrete] = true
}

local spawnedPosters = {}
local usedPoolIds = {}
local duiObjects = {}

local function OpenJobActionsMenu(job, menu)
    menu:AddButton(i18n('place_poster')):SetIcon('image'):on('buttonPress', function()
        menu:Show(false)

        s.StartObjectPlacement(`cadre_large_03`, vec3(0.0, -0.05, 1.0), 180.0, function(coords, heading, materialHash)
            m:TriggerServerCallback('restaurant:placePoster', function(errorCode)
                if errorCode then
                    GAME.Notification(i18n(s.Errors[errorCode]))
                    return
                end
            end, job.id, coords, heading)
        end, ALLOWED_MATERIAL_HASHES)
    end)
end

local function openPoster(societyId, posterId)
    local inputBox = SEED.Classes.InputBox(i18n('layouts.words.add_an_image'), { type = 'text' })
    
    inputBox:on('confirmed', function(result)
        m:TriggerServerCallback('restaurant:addPosterImage', function(errorCode)
            if errorCode then
                GAME.Notification(i18n(s.Errors[errorCode]))
                return
            end
            
            GAME.Notification(i18n('poster_image_added'))
        end, societyId, posterId, result)
        
        inputBox:Close()
    end)
end

local function getPoolIdToUse()
    for i = 1, SCALEFORMS_COUNT do
        if not usedPoolIds[i] then
            usedPoolIds[i] = true
            return i
        end
    end
    
    return nil
end

local function setScaleformTexture(scaleformHandle, txd, txn, width, height)
    BeginScaleformMovieMethod(scaleformHandle, 'SET_TEXTURE')
    ScaleformMovieMethodAddParamTextureNameString(txd)
    ScaleformMovieMethodAddParamTextureNameString(txn)
    ScaleformMovieMethodAddParamInt(0)
    ScaleformMovieMethodAddParamInt(0)
    ScaleformMovieMethodAddParamInt(width)
    ScaleformMovieMethodAddParamInt(height)
    EndScaleformMovieMethod()
end

local function drawPosterImage(mappingId, posterId, imageUrl)
    local mappingPosters = spawnedPosters[mappingId]
    if not mappingPosters then
        return
    end
    
    local spawnedPoster = mappingPosters[posterId]
    if not spawnedPoster then
        return
    end
    
    local poolId = getPoolIdToUse()
    if not poolId then
        IO.Debug('drawPosterImage: Cannot draw as pool limit has been reached !')
        return
    end
    
    local width, height <const> = 150, 200
    local duiObj = CreateDui(imageUrl, width, height)
    while not IsDuiAvailable(duiObj) do
        IO.Debug('Waiting for DUI ...')
        Wait(0)
    end
    
    local dui = GetDuiHandle(duiObj)
    local txdName, txnName <const> = ('cadre_txd_%d'):format(poolId), ('cadre_txn_%d'):format(poolId)
    local txd = CreateRuntimeTxd(txdName)
    CreateRuntimeTextureFromDuiHandle(txd, txnName, dui)
    
    local scaleformHandle = RequestScaleformMovie(('poster_%d'):format(poolId))
    while not HasScaleformMovieLoaded(scaleformHandle) do
        IO.Debug('Waiting for poster scaleform to load ...', poolId)
        Wait(0)
    end
    
    if not duiObjects[mappingId] then
        duiObjects[mappingId] = {}
    end
    
    duiObjects[mappingId][posterId] = duiObj
    
    setScaleformTexture(scaleformHandle, txdName, txnName, width, height)
    
    local objectCoords = GetEntityCoords(spawnedPoster.object)
    local heading = GetEntityHeading(spawnedPoster.object) - 90.0
    local targetCoords = GetOffsetFromCoordAndHeadingInWorldCoords(objectCoords.x, objectCoords.y, objectCoords.z, heading, 0.5, 0.03, 0.7)
    
    m:Thread(function()
        while netEvent.IsSubscribedTo(('restaurant_mapping_%s'):format(mappingId)) and DoesEntityExist(spawnedPoster.object) do
            local zRot = -heading + 180.0
            DrawScaleformMovie_3dSolid(scaleformHandle, targetCoords.x, targetCoords.y, targetCoords.z, 0.0, 0.0, zRot, 2.0, 2.0, 2.0, 0.5, 0.25, 0.05, rageE.EulerRotOrder.XYZ)
            
            Wait(0)
        end
        
        DestroyDui(duiObj)
        SetScaleformMovieAsNoLongerNeeded(scaleformHandle)
        
        usedPoolIds[poolId] = nil
        duiObjects[mappingId][posterId] = nil
    end)
    
    return duiObj
end

local function removePoster(societyId, posterId)
    m:TriggerServerCallback('restaurant:removePoster', function(errorCode)
        if errorCode then
            GAME.Notification(i18n(s.Errors[errorCode]))
            return
        end
        
        GAME.Notification(i18n('poster_removed'))
    end, societyId, posterId)
end

local function spawnPoster(mappingId, societyId, posterId, coords, heading, imageUrl)
    local object = GAME.SpawnObject(`cadre_large_03`, coords, false, false, true)
    
    SetEntityHeading(object, heading)
    FreezeEntityPosition(object, true)
    
    local posterTarget = nil

    if CPlayer.IsCharacterInSociety(societyId) then
        posterTarget = target.Entity(object, { distance = 2.0 })

        local addImage = posterTarget:AddOption(i18n('layouts.words.add_an_image'), 'image')

        addImage:on('select', function()
            openPoster(societyId, posterId)
        end)

        local remove = posterTarget:AddOption(i18n('remove_poster'), 'trash')

        remove:on('select', function()
            removePoster(societyId, posterId)
        end)
    end
    
    if not spawnedPosters[mappingId] then
        spawnedPosters[mappingId] = {}
    end
    
    spawnedPosters[mappingId][posterId] = { object = object, target = posterTarget }
    
    if imageUrl then
        drawPosterImage(mappingId, posterId, imageUrl)
    end
end

s:Def('OpenJobActionsMenu', OpenJobActionsMenu)

netEvent:OnNet('restaurant:addPoster', function(mappingId, societyId, posterId, coords, heading)
    spawnPoster(mappingId, societyId, posterId, coords, heading)
end)

netEvent:OnNet('restaurant:updatePosterImageUrl', function(mappingId, posterId, imageUrl)
    local mappingDuiObjects = duiObjects[mappingId]
    if not mappingDuiObjects or not mappingDuiObjects[posterId] then
        drawPosterImage(mappingId, posterId, imageUrl)
        return
    end
    
    SetDuiUrl(mappingDuiObjects[posterId], imageUrl)
end)

netEvent:OnNet('restaurant:removePoster', function(mappingId, posterId)
    local mappingPosters = spawnedPosters[mappingId]
    if not mappingPosters then return end
    
    local poster = mappingPosters[posterId]
    if not poster then return end
    
    if poster.target then
        poster.target:Destroy()
    end

    GAME.DeleteEntity(poster.object)
    mappingPosters[posterId] = nil
end)

local function setupMapping(mapping)
    local mappingNetEvent = mapping.netEvent
    if mappingNetEvent.postersListenersAttached then
        return
    end
    mappingNetEvent.postersListenersAttached = true

    local mappingId = mapping.id

    mappingNetEvent:on('subscribed', function()
        for posterId, poster in pairs(mappingNetEvent.data.posters) do
            spawnPoster(mappingId, poster.societyId, posterId, poster.coords, poster.heading, poster.imageUrl)
        end
    end)

    mappingNetEvent:on('unsubscribed', function()
        local posters = spawnedPosters[mappingId]
        if not posters then return end

        for posterId, poster in pairs(posters) do
            if poster.target then
                poster.target:Destroy()
            end

            GAME.DeleteEntity(poster.object)
        end

        spawnedPosters[mappingId] = nil
    end)
end

m:OnStart(function()
    for _, mapping in pairs(s.GetAllMappings()) do
        setupMapping(mapping)
    end

    local manager = worldEditorMod.GetNodeManager('restaurant')
    if manager then
        manager:on('created', setupMapping)
    end
end)