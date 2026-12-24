--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not MATCH_PROJECT('rp:ninja') then
    return
end

local m = iAm("characters")

local CFG = m:CFG()

local ui = Modules.Get('ui')
local ninjaCore = Modules.Get('ninja-core')
local villagesQueue = Modules.Get('villages-queue')

local worldEditorMod = Modules.Get('world-editor')

local ELEMENTS <const> = { 'fire', 'water' }
local CLANS_MAP <const> = {
    ['c362187'] = 'nara',
    ['c247858'] = 'senju',
    ['c468485'] = 'uchiha',
    ['c897456'] = 'sabaku',
    ['c681451'] = 'shomu',
    ['c987818'] = 'kugutsu',
}

local FREE_HAIRCUTS_IDS_RANGE <const> = CFG.FreeHaircutsIdsRange

local FIRST_CUSTOM_EYEBROWS_ID <const> = {
    ['M'] = 207,
    ['F'] = 253
}

local CUSTOM_EYES_IDS <const> = {
    ['M'] = { 178 },
    ['F'] = { 148 }
}

local FACE_PRESETS <const> = {
    ['M'] = {
        -1648860769,
        1832784597,
        -1868204721,
        1235132336,
        -1448466101,
        -834874853,
        -959641736,
        2001626932,
        -1393672952,
        313531786,
        -1744048031,
        481879937,
        1530238273,
        1577155005,
        1947648896,
        1107103507,
        -2013245221,
        1741160876,
        -1094327669,
        1015792870,
        1240451238,
        296743521,
        173884518
    },
    ['F'] = {
        567962077,
        1160463024,
        353173076,
        -449784106,
        1279389300,
        -355660989,
        1318754101,
        -652006692,
        1664395606,
        -297413454,
        -132763528,
        1935381689,
        -66889994,
        -1850023633,
        -207469919,
        -1039757532,
        889039587,
        868456864,
        656683842,
        1392275907,
        -712941625,
        1811425012,
        -1428814495
    }
}

local DEFAULT_EYES_INDEX <const> = 1

local DEFAULT_OUTFITS <const> = {
    ['M'] = {
        torso = 8,
        torso2 = 554,
        torso2Texture = 0,
        undershirt = FIRST_CUSTOM_EYEBROWS_ID['M'],
        legs = 220,
        legsTexture = 0,
        accessory = CUSTOM_EYES_IDS['M'][DEFAULT_EYES_INDEX],
        hair = FREE_HAIRCUTS_IDS_RANGE['M'].min,
        hairColor = 0
    },
    ['F'] = {
        torso = 9,
        torso2 = 595,
        torso2Texture = 0,
        undershirt = FIRST_CUSTOM_EYEBROWS_ID['F'],
        legs = 235,
        legsTexture = 0,
        accessory = CUSTOM_EYES_IDS['F'][DEFAULT_EYES_INDEX],
        hair = FREE_HAIRCUTS_IDS_RANGE['F'].min,
        hairColor = 0
    }
}

local IDLE_ANIM <const> = { dict = 'missclothing', name = 'idle_storeclerk' }
local freeIdleAnim = nil

local currentPageIndex = 1
local pagesAllowingRotation <const> = { [2] = true, [3] = true, [4] = true, [5] = true }

local characterData = {
    firstname = '',
    lastname = '',
    element = ELEMENTS[1],
    clan = nil,

    pob = E.POB_DEFAULT,
    slotId = 1
}

local characterSkin = {
    gender = 'M',
    origin = {
        father = 0,
        mother = 0,
        facePreset = 0,
        skinMix = 0,
    },
    appearance = {
        hairStyle = FREE_HAIRCUTS_IDS_RANGE['M'].min,
        hairColorPrimary = 0,
        eyebrowsStyle = FIRST_CUSTOM_EYEBROWS_ID['M'],
        eyebrowsColor = 0,
        eyes = CUSTOM_EYES_IDS['M'][DEFAULT_EYES_INDEX]
    },
    faceFeatures = {},
    changedFaceFeatures = {}
}

local characterSkinClone = Utils.Table.DeepClone(characterSkin)
local cameras = {}
local currentCamIndex = 1
local parentsPayload = nil
local turnPedRightControl, turnPedLeftControl <const> = 206, 205

local function setOutfit(gender)
    local outfit <const> = DEFAULT_OUTFITS[gender]
    local playerGM <const> = CPlayer.Get('GM')

    CPlayer.ApplyPartialSkin(outfit)

    if playerGM and type(playerGM.eyesColor) == 'number' then
        local ninjaCoreCFG = ninjaCore:CFG()

        CPlayer.SetPedComponentVariation(rageE.PedComponent.Accessory, nil, ninjaCoreCFG.EyesColorsTextures[playerGM.eyesColor])
    end

    local headGtaShopComponent = GAME.GetShopPedComponent(FACE_PRESETS[characterSkin.gender][1])
    if headGtaShopComponent then
        CPlayer.SetPedComponentVariation(rageE.PedComponent.Shoes, headGtaShopComponent.drawable, 0, 0)
    end
end

local function updateSelectedProperties()
    ui.frame:SendMessage({ action = 'crea_setSelectedCharProperties', data = {
        ['appearance.eyes'] = CUSTOM_EYES_IDS[characterSkin.gender][DEFAULT_EYES_INDEX]
    } })
end

local function getPobByVillageName(name)
    if name == 'konoha' then
        return E.POB.Konoha
    elseif name == 'suna' then
        return E.POB.Suna
    end

    return E.POB_DEFAULT
end

local function startIdleAnim()
    TaskPlayAnim(CPlayer().Ped, IDLE_ANIM.dict, IDLE_ANIM.name, 8.0, -8.0, -1, rageE.AF.LOOPING | rageE.AF.NOT_INTERRUPTABLE)
end

local function getHairList(gender, ignoreMaxIndex)
    local hairList = {}
    local maxIndex = FREE_HAIRCUTS_IDS_RANGE[gender].max

    if ignoreMaxIndex then
        maxIndex = GetNumberOfPedDrawableVariations(CPlayer().Ped, rageE.PedComponent.Hair) - 1
    end

    for i = FREE_HAIRCUTS_IDS_RANGE[gender].min, maxIndex, 1 do
        hairList[#hairList + 1] = i
    end

    return hairList
end

local function getEyebrowsList(gender)
    local undershirtList <const> = GetNumberOfPedDrawableVariations(CPlayer().Ped, rageE.PedComponent.Undershirt)
    local eyebrowsList = {}
    local eyebrowsColors = {}
    local firstEyebrowsId <const> = FIRST_CUSTOM_EYEBROWS_ID[gender]

    for i = firstEyebrowsId, (undershirtList - 1), 1 do
        eyebrowsList[#eyebrowsList + 1] = i
    end

    for i = 0, GetNumberOfPedTextureVariations(CPlayer().Ped, rageE.PedComponent.Undershirt, firstEyebrowsId) - 1, 1 do
        eyebrowsColors[#eyebrowsColors + 1] = i
    end

    return eyebrowsList, eyebrowsColors
end

local function refreshUiLists()
    local eyebrowsList, eyebrowsColors = getEyebrowsList(characterSkin.gender)

    ui.frame:SendMessage({ action = 'crea_updateAssets', data = {
        hairstyles = getHairList(characterSkin.gender),
        eyes = CUSTOM_EYES_IDS[characterSkin.gender],
        eyebrows = eyebrowsList,
        eyebrowsColors = eyebrowsColors,
        facePresets = FACE_PRESETS[characterSkin.gender]
    } })
end

local function updateSkin()
    if characterSkin.gender ~= characterSkinClone.gender then
        characterSkinClone.gender = characterSkin.gender

        local ped = GlobalCFG.Peds[characterSkin.gender == 'M' and 1 or 2]
        CPlayer.SetModel(ped.hash)
        SEED.FreezePlayer(true)
        setOutfit(characterSkin.gender)
        startIdleAnim()
        refreshUiLists()
        updateSelectedProperties()
    end

    if characterSkin.origin.father ~= characterSkinClone.origin.father then
        characterSkinClone.origin.father = characterSkin.origin.father

        local fatherId <const> = characterSkin.origin.father
        CPlayer.SetPedHead(nil, fatherId, nil, nil)
    end

    if characterSkin.origin.mother ~= characterSkinClone.origin.mother then
        characterSkinClone.origin.mother = characterSkin.origin.mother

        local motherId <const> = characterSkin.origin.mother
        CPlayer.SetPedHead(motherId, nil, nil, nil)
    end

    if characterSkin.origin.facePreset ~= characterSkinClone.origin.facePreset then
        characterSkinClone.origin.facePreset = characterSkin.origin.facePreset

        local gtaShopComponent = GAME.GetShopPedComponent(characterSkinClone.origin.facePreset)
        if not gtaShopComponent then
            return
        end

        CPlayer.SetPedComponentVariation(rageE.PedComponent.Shoes, gtaShopComponent.drawable, 0, 0)
    end

    if characterSkin.origin.skinMix ~= characterSkinClone.origin.skinMix then
        characterSkinClone.origin.skinMix = characterSkin.origin.skinMix
        CPlayer.SetPedHead(nil, nil, nil, characterSkin.origin.skinMix / 10)
    end

    if characterSkin.appearance.hairStyle ~= characterSkinClone.appearance.hairStyle then
        characterSkinClone.appearance.hairStyle = characterSkin.appearance.hairStyle
        CPlayer.SetPedComponentVariation(rageE.PedComponent.Hair, characterSkin.appearance.hairStyle, nil)
    end

    if characterSkin.appearance.hairColorPrimary ~= characterSkinClone.appearance.hairColorPrimary then
        characterSkinClone.appearance.hairColorPrimary = characterSkin.appearance.hairColorPrimary
        CPlayer.SetPedComponentVariation(rageE.PedComponent.Hair, nil, characterSkinClone.appearance.hairColorPrimary)
    end

    if characterSkin.appearance.eyebrowsStyle ~= characterSkinClone.appearance.eyebrowsStyle then
        characterSkinClone.appearance.eyebrowsStyle = characterSkin.appearance.eyebrowsStyle
        CPlayer.SetPedComponentVariation(rageE.PedComponent.Undershirt, characterSkin.appearance.eyebrowsStyle, nil)
    end

    if characterSkin.appearance.eyebrowsColorPrimary ~= characterSkinClone.appearance.eyebrowsColorPrimary then
       characterSkinClone.appearance.eyebrowsColorPrimary = characterSkin.appearance.eyebrowsColorPrimary
       CPlayer.SetPedComponentVariation(rageE.PedComponent.Undershirt, nil, characterSkinClone.appearance.eyebrowsColorPrimary)
    end

    if characterSkin.appearance.eyes ~= characterSkinClone.appearance.eyes then
        characterSkinClone.appearance.eyes = characterSkin.appearance.eyes
        CPlayer.SetPedComponentVariation(rageE.PedComponent.Accessory, characterSkinClone.appearance.eyes, nil)
    end

    if Utils.Table.Length(characterSkin.changedFaceFeatures) > 0 then
        for id in pairs(characterSkin.changedFaceFeatures) do
            CPlayer.SetPedFaceFeature(tonumber(id), characterSkin.faceFeatures[id] + 0.0, true)
        end

        table.wipe(characterSkin.changedFaceFeatures)
    end
end

local function getUiParentsPayload()
    local maleParents, femaleParents = GAME.GetPedsFreemodeParents(true)
    local parents = { father = {}, mother = {} }
    local removedIds <const> = {
        [2] = true,
        [4] = true,
        [10] = true,
        [14] = true,
        [18] = true,
        [22] = true,
        [27] = true,
        [30] = true,
        [33] = true,
        [36] = true,
        [39] = true,
        [42] = true,
        [45] = true
    }

    for i = 1, #maleParents do
        local id <const> = maleParents[i].id
        if removedIds[id] then
            goto continue
        end

        parents.father[#parents.father + 1] = id
        ::continue::
    end

    for i = 1, #femaleParents do
        local id <const> = femaleParents[i].id
        if removedIds[id] then
            goto continue
        end

        parents.mother[#parents.mother + 1] = id
        ::continue::
    end

    return parents
end

local function createCams()
    local camsSettings <const> = {
        { offset = vector3(0.7, 2.5, 0.4), fov = 50.0 },
        { offset = vector3(0.22, 1.0, 0.65), fov = 30.0 }
    }

    local cams = {}
    local playerPed <const> = CPlayer().Ped
    local camHeading <const> = Utils.Math.GetOppositeHeading(GetEntityHeading(playerPed))

    for i = 1, #camsSettings do
        local camSetting = camsSettings[i]
        local coords = GetOffsetFromEntityInWorldCoords(playerPed, camSetting.offset.x, camSetting.offset.y, camSetting.offset.z)
        local cam = GAME.CreateCam('DEFAULT_SCRIPTED_CAMERA', false)

        SetCamCoord(cam, coords.x, coords.y, coords.z)
        SetCamRot(cam, 0.0, 0.0, camHeading)
        SetCamFov(cam, camSetting.fov)
        ShakeCam(cam, 'HAND_SHAKE', 0.3)

        cams[i] = cam
    end

    return cams
end

local function destroyCams()
    for i = 1, #cameras do
        local cam <const> = cameras[i]
        SetCamActive(cam, false)
        DestroyCam(cam, false)
    end

    RenderScriptCams(false, false, 0, false, false)
    table.wipe(cameras)
end

local function getFaceFeaturesPayload()
    local faceFeatures = Utils.Table.DeepClone(m.faceFeatures)
    local payload = {}

    for i = 1, #faceFeatures do
        local feature = faceFeatures[i]

        if feature.gridType == 'H' then
            local leftName <const> = feature.gxtLeftName
            local rightName <const> = feature.gxtRightName
            feature.gxtLeftName = rightName
            feature.gxtRightName = leftName
        end

        payload[i] = {
            traitLabel = GetLabelText(feature.gxtName),
            x = { id = feature.idX, labels = { GetLabelText(feature.gxtLeftName), GetLabelText(feature.gxtRightName) } },
            y = feature.idY ~= nil and { id = feature.idY, labels = { GetLabelText(feature.gxtUpName), GetLabelText(feature.gxtDownName) } } or nil,
        }
    end

    return payload
end

local function handleRotation()
    local headingSpeed <const> = 0.7
    local heading = GetEntityHeading(CPlayer().Ped)

    m:ThreadNow(function()
        while ui.GetCurrentPage() == 'CharacterCreation_UI' do
            if not pagesAllowingRotation[currentPageIndex] then
                goto continue
            end

            if IsDisabledControlPressed(0, turnPedRightControl) then
                heading += headingSpeed
                SetEntityHeading(CPlayer().Ped, heading)
            elseif IsDisabledControlPressed(0, turnPedLeftControl) then
                heading -= headingSpeed
                SetEntityHeading(CPlayer().Ped, heading)
            end

            ::continue::
            Wait(0)
        end
    end)
end

m.RegisterUiReceiver('crea_initCharCreation', function(msg, cb)
    local playerGM <const> = CPlayer.Get('GM')
    if not playerGM then
        return
    end

    characterData.element = playerGM.assignedElement

    parentsPayload = getUiParentsPayload()

    local turnLeftTranslatedKey <const> = GAME.TranslateControlInstructionalButton(GetControlInstructionalButton(0, turnPedLeftControl))
    local turnRightTranslatedKey <const> = GAME.TranslateControlInstructionalButton(GetControlInstructionalButton(0, turnPedRightControl))

    local eyebrowsList, eyebrowsColors = getEyebrowsList('M')

    local payloads <const> = {
        ticketsClans = playerGM.ticketsClans or {},
        assignedElement = playerGM.assignedElement,

        faceTraits = getFaceFeaturesPayload(),

        hairstyles = getHairList('M'),
        eyebrows = eyebrowsList,
        eyebrowsColors = eyebrowsColors,
        parents = parentsPayload,
        eyes = CUSTOM_EYES_IDS['M'],
        characterOrientationControls = { left = turnLeftTranslatedKey, right = turnRightTranslatedKey },
        facePresets = FACE_PRESETS['M']
    }

    cb(payloads)
end)

m.RegisterUiReceiver('crea_pageChanged', function(msg, cb)
    currentPageIndex = msg.page

    local camIdsPerPage <const> = {
        [1] = 1,
        [2] = 2,
        [3] = 2,
        [4] = 2,
        [5] = 1
    }

    if currentCamIndex == camIdsPerPage[msg.page] then
        return
    end

    local oldCamIndex <const> = currentCamIndex
    currentCamIndex = camIdsPerPage[msg.page]

    SetCamActiveWithInterp(cameras[currentCamIndex], cameras[oldCamIndex], 500, 1, 1)
end)

m.RegisterUiReceiver('crea_setCharProperty', function(msg, cb)
    local rawValue = msg.data.value

    if msg.data.property == 'firstName' then
        characterData.firstname =  rawValue ~= nil and tostring(rawValue) or ''
    elseif msg.data.property == 'lastName' then
        characterData.lastname =  rawValue ~= nil and tostring(rawValue) or ''
    elseif msg.data.property == 'element' then
        characterData.element = rawValue ~= nil and tostring(rawValue) or nil
    elseif msg.data.property == 'clan' then
        local ticketsClans = CPlayer.Get('GM')?.ticketsClans or {}

        if rawValue and CLANS_MAP[rawValue] then
            local clanName <const> = CLANS_MAP[rawValue]
            if ticketsClans[clanName] == nil then
                return
            end

            characterData.clan = clanName
        end

        if rawValue == nil then
            characterData.clan = nil
        end
    elseif msg.data.property == 'village' then
        characterData.pob = getPobByVillageName(rawValue)
        characterData.spawnPoint = characterData.pob
    else
        if msg.data.property == 'gender' then
            characterSkin.gender = (rawValue == 'M' or rawValue == 'F') and rawValue or characterSkin.gender
        elseif msg.data.property == 'origin.father' then
            characterSkin.origin.father = tonumber(rawValue) or 0
        elseif msg.data.property == 'origin.mother' then
            characterSkin.origin.mother = tonumber(rawValue) or 0
        elseif msg.data.property == 'origin.facePreset' then
            characterSkin.origin.facePreset = tonumber(rawValue) or 0
        elseif msg.data.property == 'origin.skinColor' then
            characterSkin.origin.skinMix = tonumber(rawValue) or 0
        elseif msg.data.property == 'appearance.hairStyle' then
            characterSkin.appearance.hairStyle = tonumber(rawValue) or 0
        elseif msg.data.property == 'appearance.hairColorPrimary' then
            characterSkin.appearance.hairColorPrimary = tonumber(rawValue) or 0
        elseif msg.data.property == 'appearance.eyebrowsStyle' then
            characterSkin.appearance.eyebrowsStyle = tonumber(rawValue) or 0
        elseif msg.data.property == 'appearance.eyebrowsColorPrimary' then
            characterSkin.appearance.eyebrowsColorPrimary = tonumber(rawValue) or 0
        elseif msg.data.property == 'appearance.eyes' then
            characterSkin.appearance.eyes = tonumber(rawValue) or 0
        elseif Utils.String.StartsWith(msg.data.property, 'appearance.faceTraits.') then
            local xId <const> = rawValue.xId
            local yId <const> = rawValue.yId

            characterSkin.faceFeatures[xId] = rawValue.x
            characterSkin.changedFaceFeatures[xId] = true

            if yId ~= nil then
                characterSkin.faceFeatures[yId] = rawValue.y
                characterSkin.changedFaceFeatures[yId] = true
            end
        else
            cb({ success = false })
            return
        end

        updateSkin()
    end

    cb({ success = true })
end)

m.RegisterUiReceiver('crea_requestVillagesQueueInfos', function(msg, cb)
    villagesQueue.GetVillagesQueueInfos(function(data)
        ui.SendMessage('crea_getVillagesQueueInfos', { villagesQueueInfos = data })
    end)
end)

m.RegisterUiReceiver('crea_submitCharCreationForm', function(msg, cb)
    m.ToggleCreationUi(false)

    local fadeOutDuration <const> = 1000
    SEED.DoScreenFadeOut(fadeOutDuration)
    Wait(fadeOutDuration)

    destroyCams()

    if freeIdleAnim then
        freeIdleAnim()
        freeIdleAnim = nil
    end

    ClearFocus()

    GAME.HelpText('Prenez une courte vidéo de votre personnage, cette dernière apparaitra dans votre HUD !', 8000)

    ninjaCore.StartVideoCreation(false, characterData.pob, function(url, id)
        characterData.videoUrl = { url = url, id = id }

        SEED.Thread(function()
            GAME.LoadingPrompt(i18n('validation_pending'), rageE.LoadingIconSymbols.LOADING_ICON_SPINNER)

            villagesQueue.RequestJoinVillage(characterData.pob, function()
                if worldEditorMod then
                    worldEditorMod.DropPendingEvents()
                end

                m:EmitServer("createCharacter", characterData, CPlayer().Skin)
            end)
        end)
    end)
end)

function m.OpenNinjaCreateCharacterMenu(slotId)
    m:Thread(function()
        while not m.IsUiReady() do
            Wait(0)
        end

        characterData.slotId = slotId

        setOutfit(characterSkin.gender)
        updateSelectedProperties()
        SEED.FreezePlayer(true)

        cameras = createCams()

        freeIdleAnim = GAME.RequestAnimDict(IDLE_ANIM.dict)
        startIdleAnim()

        local coords = m.CharacterEditorCoords
        SetFocusPosAndVel(coords.x, coords.y, coords.z, 0.0, 0.0, 0.0)

        SetCamActive(cameras[currentCamIndex], true)
        RenderScriptCams(true, false, 0, true, false)

        m.ToggleCreationUi(true)
        SEED.DoScreenFadeIn(500)

        handleRotation()
    end)
end

m.GetNinjaHairList = getHairList
m.GetNinjaEyebrowsList = getEyebrowsList
m.NinjaFacePresets = FACE_PRESETS
m.NinjaGetParents = getUiParentsPayload