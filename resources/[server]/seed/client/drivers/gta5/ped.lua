--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

function GTA5.GetPedHeadshot(ped, transparent)
    local register = transparent and RegisterPedheadshotTransparent or RegisterPedheadshot
    local headshot
    local started = GetGameTimer()

    while true do
        if not IsPedheadshotValid(headshot) then
            headshot = register(ped)
        elseif IsPedheadshotReady(headshot) then
            return headshot, GetPedheadshotTxdString(headshot)
        end

        if (GetGameTimer() - started) > 10000 then
            if IsPedheadshotValid(headshot) then
                UnregisterPedheadshot(headshot)
            end

            return nil, nil
        end

        Wait(0)
    end
end

function GTA5.GetPedHeadshotBase64(ped, transparent, cb, width, height, quality)
    local headshot, headshotTxd = GTA5.GetPedHeadshot(ped, transparent)
    if not headshot then
        cb('Failed to get ped headshot', nil)
        return
    end

    SEED.ImageToBase64(('https://nui-img/%s/%s'):format(headshotTxd, headshotTxd), function(err, base64)
        cb(err, base64)
        UnregisterPedheadshot(headshot)
    end, width, height, quality or 0.75, 'image/webp')
end

function GTA5.StartPedIdleShopAnim(ped)
    local dict, anim <const> = 'misshair_shop@barbers', 'idle_a_cam'
    local freeAnimDict = SEED.RequestAnimDict(dict)

    TaskPlayAnim(ped, dict, anim, 8.0, -8.0, -1, rageE.AF.LOOPING | rageE.AF.UPPERBODY | rageE.AF.NOT_INTERRUPTABLE | rageE.AF.HIDE_WEAPON)
    freeAnimDict()

    return function()
        StopAnimTask(ped, dict, anim, 1.0)
    end
end

function GTA5.ForcePlayerPedIdleShopAnim()
    local active = true
    local dict, anim <const> = 'misshair_shop@barbers', 'idle_a_cam'
    local freeAnimDict = SEED.RequestAnimDict(dict)

    Citizen.CreateThreadNow(function()
        while active do
            local playerPed = CPlayer().Ped

            if not IsEntityPlayingAnim(playerPed, dict, anim, 3) then
                TaskPlayAnim(playerPed, dict, anim, 8.0, -8.0, -1, rageE.AF.LOOPING | rageE.AF.UPPERBODY | rageE.AF.NOT_INTERRUPTABLE | rageE.AF.HIDE_WEAPON)
            end

            Wait(0)
        end

        freeAnimDict()
    end)

    return function()
        active = false
    end
end

function GTA5.GetRandomStaticPedScenario(isSerious)
    local randomScenarios <const> = not isSerious and
        { 'WORLD_HUMAN_DRINKING', 'WORLD_HUMAN_SMOKING', 'WORLD_HUMAN_GUARD_STAND', 'WORLD_HUMAN_TOURIST_MOBILE', 'WORLD_HUMAN_STAND_IMPATIENT', 'WORLD_HUMAN_STAND_MOBILE' } or
        { 'WORLD_HUMAN_GUARD_STAND' }

    return randomScenarios[math.random(1, #randomScenarios)]
end

function GTA5.ApplyPedSkin(ped, skin)
    if skin.head then
        SetPedHeadBlendData(ped, skin.head.motherId, skin.head.fatherId, 0, GTA5.GetHeadBlendSkinId(skin.head.motherId), GTA5.GetHeadBlendSkinId(skin.head.fatherId), 0, skin.head.shapeMix + 0.0, skin.head.skinMix + 0.0, 0.0, true)
    end

    for k, v in pairs(skin.faceFeatures) do
        SetPedFaceFeature(ped, tonumber(k), v + 0.0)
    end

    for k, v in pairs(skin.headOverlays) do
        local overlayIndex <const> = tonumber(k)
        SetPedHeadOverlay(ped, overlayIndex, v.value, v.opacity + 0.0)
        SetPedHeadOverlayColor(ped, overlayIndex, rageE.PedOverlayColorType[overlayIndex] or 0, v.firstColor, v.secondColor)
    end

    for k, v in pairs(skin.components) do
        SetPedComponentVariation(ped, tonumber(k), v.drawable, v.texture, v.palette)
    end

    for k, v in pairs(skin.props) do
        SetPedPropIndex(ped, tonumber(k), v.drawable, v.texture, v.attach)
    end

    for _, v in pairs(skin.decorations) do
        AddPedDecorationFromHashes(ped, v.collectionHash, v.nameHash)
    end

    if skin.extra then
        SetPedHairTint(ped, skin.extra.hairColor, skin.extra.hairHighlightColor)
        SetPedEyeColor(ped, skin.extra.eyeColor)
    end
end

function GTA5.GetPedModelDecorationFaction(pedModel)
    if pedModel == `mp_m_freemode_01` then
        return rageE.TattooFaction.MP_FM
    end

    if pedModel == `mp_f_freemode_01` then
        return rageE.TattooFaction.MP_FM_F
    end

    return nil
end
