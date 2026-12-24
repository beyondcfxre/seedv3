--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('tv-gta5')
local CFG = m:CFG()

local target = Modules.Get('target')

local worldEditorMod = Modules.Get('world-editor')

local tvManager = m.TvManager()

function m.GetTVModelData(entityModel)
    return m.GetTvModelConfig(entityModel)
end

function m.IsEntityRenderingDuiTexture(entity)
    return tvManager:IsActive(entity)
end

RegisterNuiCallback('tv-gta5:duiReady', function(data, cb)
    tvManager:OnDuiReady(data.duiId)
    cb('ok')
end)

RegisterNuiCallback('tv-gta5:returnVideoDuration', function(data, cb)
    if data and data.tvId and data.duration then
        m:EmitServer('setTvDuration', data.tvId, data.duration)
        tvManager:MarkDurationReported(data.tvId)
    end

    cb('ok')
end)

AddStateBagChangeHandler(m.StateBagKey, '', function(bagName, key, value, reserved, replicated)
    local netId = GAME.GetEntityNetIdFromStateBagName(bagName)
    if netId == 0 then
        return
    end

    if not value then
        tvManager:RemoveByNetId(netId, 'statebag')
        return
    end

    value.netId = netId
    tvManager:AddOrUpdate(value, 'statebag')
end)

m:OnNet('tv:sync', function(tvData)
    tvManager:AddOrUpdate(tvData, 'event')
end)

m:OnNet('tv:remove', function(idOrList)
    if type(idOrList) == 'table' then
        for i = 1, #idOrList do
            local id = idOrList[i]
            tvManager:Remove(id)
        end
    else
        tvManager:Remove(idOrList)
    end
end)

m:OnNet('tv:load', function(tvList, routingBucket)
    tvManager:LoadAll(tvList, routingBucket)
end)

m:OnNet('tv:requestDuration', function(tvId)
    tvManager:RequestDuration(tvId)
end)

AddEventHandler('routingBucketUpdated', function(newBucket)
    tvManager:SetActiveBucket(newBucket)
end)

local function targetUseTv(entity)
    local inputBox = SEED.Classes.InputBox("Entrer l'URL de la vidéo", {})
    inputBox:on('confirmed', function(result)
        local netId = NetworkGetEntityIsNetworked(entity) and NetworkGetNetworkIdFromEntity(entity) or nil
        m:EmitServer('startTv', GetEntityCoords(entity), GetEntityModel(entity), result, netId)
        inputBox:Close()
    end)
end

local function targetSetTvVolume(entity)
    if not tvManager:IsActive(entity) then
        GAME.Notification("Cette télévision n'est pas allumée")
        return
    end

    local inputBox = SEED.Classes.InputBox("Entrer le volume", { type = 'number' })
    inputBox:on('confirmed', function(result)
        if result > 100 or result < 0 then
            GAME.Notification("Le volume doit être compris entre 0 et 100")
            return
        end
        tvManager:SetMaxVolume(entity, result)
        inputBox:Close()
    end)
end

local function targetStopTv(entity)
    local tv = tvManager:FindByEntity(entity)
    if tv then
        m:EmitServer('stopTv', tv.id)
    end
end

local tvOverriddenProps = setmetatable({}, { __mode = 'k' })
local adminPropListenerBound = false

local function applyTvStreamingDistance(persistentPropData, streamableEntity)
    local tvModel = m.GetTvModelConfig(persistentPropData.model)
    if tvModel and tvModel.renderDist then
        local desiredDist = math.max(100.0, tvModel.renderDist + 50.0)
        if desiredDist > 100.0 then
            streamableEntity:SetStreamingDistance(desiredDist)
            tvOverriddenProps[streamableEntity] = true
            return
        end
    end
    if tvOverriddenProps[streamableEntity] then
        streamableEntity:SetStreamingDistance(nil)
        tvOverriddenProps[streamableEntity] = nil
    end
end

local function reapplyAllTvStreamingDistances()
    local adminModule = Modules.Get('admin')
    if adminModule and adminModule.ForEachPersistentProp then
        adminModule.ForEachPersistentProp(applyTvStreamingDistance)
    end
end

m:OnStarted(function()
    local adminModule = Modules.Get('admin')
    if adminModule then
        if not adminPropListenerBound then
            adminModule:On('addedPersistentProp', applyTvStreamingDistance)
            adminPropListenerBound = true
        end
        reapplyAllTvStreamingDistances()
    end
end)

m:OnStop(function()
    local adminModule = Modules.Get('admin')
    if adminPropListenerBound and adminModule and adminModule.RemoveListener then
        adminModule:RemoveListener('addedPersistentProp', applyTvStreamingDistance)
        adminPropListenerBound = false
    end
end)

m:On('settingsInit', reapplyAllTvStreamingDistances)
m:On('settingsChanged', function(changed)
    local worldEditorMod = Modules.Get('world-editor')
    if not worldEditorMod or worldEditorMod.HasSettingChanged(changed, 'TvModels') then
        reapplyAllTvStreamingDistances()
    end
end)

local tvTarget, bigScreenTarget = nil, nil

local function isVip()
    return CPlayer.IsRank('vip') or DEV
end

local function addTargetOptions(modelTarget)
    modelTarget:AddOption(i18n('turn_on_tv'), 'tv')
        :ShowWhen(function(ctx)
            return not tvManager:IsActive(ctx.entity)
        end)
        :UnlockWhen(function()
            return isVip(), 'Réservé aux VIP'
        end)
        :on('select', function(ctx)
            targetUseTv(ctx.entity)
        end)

    modelTarget:AddOption("Définir le volume", 'volume-2')
        :ShowWhen(function(ctx)
            return tvManager:IsActive(ctx.entity)
        end)
        :UnlockWhen(function()
            return isVip(), 'Réservé aux VIP'
        end)
        :on('select', function(ctx)
            targetSetTvVolume(ctx.entity)
        end)

    modelTarget:AddOption(i18n('turn_off_tv'), 'power-off')
        :ShowWhen(function(ctx)
            return tvManager:IsActive(ctx.entity)
        end)
        :UnlockWhen(function()
            return isVip(), 'Réservé aux VIP'
        end)
        :on('select', function(ctx)
            targetStopTv(ctx.entity)
        end)
end

local function refreshTvTargets()
    if tvTarget then
        tvTarget:Destroy()
        tvTarget = nil
    end

    if bigScreenTarget then
        bigScreenTarget:Destroy()
        bigScreenTarget = nil
    end

    local bigScreens = m.GetBigScreenModelHashes()
    local bigScreensByHash = {}
    for i = 1, #bigScreens do
        bigScreensByHash[bigScreens[i]] = true
    end

    local standardModels = {}
    for _, hash in ipairs(m.GetTvModelHashes()) do
        if not bigScreensByHash[hash] then
            standardModels[#standardModels + 1] = hash
        end
    end

    if #standardModels > 0 then
        tvTarget = target.Model(standardModels, { distance = 5.0 })
        addTargetOptions(tvTarget)
    end

    if #bigScreens > 0 then
        bigScreenTarget = target.Model(bigScreens, { distance = 50.0 })
        addTargetOptions(bigScreenTarget)
    end
end

m:On('settingsInit', refreshTvTargets)

m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'TvModels') then
        refreshTvTargets()
    end
end)
