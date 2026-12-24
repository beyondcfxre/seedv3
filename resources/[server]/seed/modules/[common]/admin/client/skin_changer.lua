--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('admin')

local rageMenu = Modules.Get('rage-menu')

if not IS_GTA5 then
    return
end

m.pedComponentIdxToName = {}
m.pedPropIdxToName = {}

local functionnalComponents = {
    rageE.PedComponent.Face,
    rageE.PedComponent.Mask,
    rageE.PedComponent.Hair,
    rageE.PedComponent.Torso,
    rageE.PedComponent.Legs,
    rageE.PedComponent.Bag,
    rageE.PedComponent.Shoes,
    rageE.PedComponent.Accessory,
    rageE.PedComponent.Undershirt,
    rageE.PedComponent.Kevlar,
    rageE.PedComponent.Decal,
    rageE.PedComponent.Torso2
}

local functionnalProps = {
    rageE.PedProp.Head,
    rageE.PedProp.Eyes,
    rageE.PedProp.Ears,
    rageE.PedProp.LeftWrist,
    rageE.PedProp.RightWrist
}

local componentIcons <const> = {
    [rageE.PedComponent.Face] = "scan-face",
    [rageE.PedComponent.Mask] = "venetian-mask",
    [rageE.PedComponent.Hair] = "scissors",
    [rageE.PedComponent.Torso] = "biceps-flexed",
    [rageE.PedComponent.Legs] = "pants",
    [rageE.PedComponent.Bag] = "backpack",
    [rageE.PedComponent.Shoes] = "shoe",
    [rageE.PedComponent.Accessory] = "necklace",
    [rageE.PedComponent.Undershirt] = "tank-top",
    [rageE.PedComponent.Kevlar] = "shield",
    [rageE.PedComponent.Decal] = "sticker",
    [rageE.PedComponent.Torso2] = "shirt"
}

local propIcons <const> = {
    [rageE.PedProp.Head] = "hat",
    [rageE.PedProp.Eyes] = "glasses",
    [rageE.PedProp.Ears] = "ear",
    [rageE.PedProp.LeftWrist] = "watch",
    [rageE.PedProp.RightWrist] = "bracelet"
}

local copyHashControl <const> = 246
local buttonsMgr = nil

local function setupSpectateInstructionalButtons(itemData)
    buttonsMgr = rageMenu.InstructionalButton.New()

    buttonsMgr:Add(i18n("admin_copy_hash"), copyHashControl)

    buttonsMgr:Refresh()
    buttonsMgr:Visible(true)

    m:Thread(function()
        while buttonsMgr do
            if IsDisabledControlJustReleased(0, copyHashControl) then
                local hashName = 0
                local playerPed <const> = CPlayer().Ped

                if itemData.type == 'component' then
                    local drawable, texture <const> = GetPedDrawableVariation(playerPed, itemData.id), GetPedTextureVariation(playerPed, itemData.id)
                    hashName = GAME.GetHashNameForComponent(playerPed, itemData.id, drawable, texture)

                    if hashName == 0 then
                        hashName = GAME.GetFakeHashNameForComponent(playerPed, itemData.id, drawable, texture)
                    end
                elseif itemData.type == 'prop' then
                    local drawable, texture <const> = GetPedPropIndex(playerPed, itemData.id), GetPedPropTextureIndex(playerPed, itemData.id)
                    hashName = GAME.GetHashNameForProp(playerPed, itemData.id, drawable, texture)

                    if hashName == 0 then
                        hashName = GAME.GetFakeHashNameForProp(playerPed, itemData.id, drawable, texture)
                    end
                end

                if hashName == 0 then
                    GAME.Notification(i18n('generic_error'))
                    return
                end

                SEED.CopyToClipboard(tostring(hashName))
                GAME.Notification(i18n("admin_hash_copied"))
            end

            buttonsMgr:Draw()
            Wait(0)
        end
    end)
end

local function bindValueInput(menu, listItem, firstValue)
    listItem:on('buttonPress', function()
        local inputBox <const> = SEED.Classes.InputBox(menu.itemsById[listItem.id].label, { type = 'number' })
        if not inputBox then
            return
        end

        inputBox:on('confirmed', function(result)
            local value <const> = math.tointeger(tonumber(result))
            if not value then
                return
            end

            local listIndex <const> = value - firstValue + 1
            if listIndex < 1 or listIndex > #menu.itemsById[listItem.id].content then
                return
            end

            inputBox:Close()

            listItem:SetListIndex(listIndex)
            listItem:emit('listChange', listIndex)
        end)
    end)
end

local function getOverlayListIndex(overlayId)
    local value <const> = CPlayer.GetPedHeadOverlay(overlayId, true).value

    return value == 255 and 1 or value + 2
end

local function getOverlaySliderValue(overlayId)
    return math.floor(CPlayer.GetPedHeadOverlay(overlayId, true).opacity * 10 + 0.5)
end

function m.OpenSkinChangerMenu(parentMenu)
    local menu = m.skinChangerMenu

    menu:Reset()

    local playerPed = CPlayer().Ped

    if CPlayer.IsPedFreemode() then
        menu:AddSeparator(i18nU("parents"))
        local maleParents, femaleParents = GAME.GetPedsFreemodeParents(true)
        local maleParentsList, femaleParentsList = {}, {}
        local head <const> = CPlayer.GetPedHead()
        local fatherIndex, motherIndex = 1, 1

        for i = 1, #maleParents, 1 do
            maleParentsList[#maleParentsList + 1] = GetLabelText(maleParents[i].gxtName)

            if maleParents[i].id == head.fatherId then
                fatherIndex = i
            end
        end

        for i = 1, #femaleParents, 1 do
            femaleParentsList[#femaleParentsList + 1] = GetLabelText(femaleParents[i].gxtName)

            if femaleParents[i].id == head.motherId then
                motherIndex = i
            end
        end

        local fatherItem = menu:AddList(i18nU("father"), maleParentsList, nil, fatherIndex):SetIcon("user")
        fatherItem:on('listChange', function(index)
            CPlayer.SetPedHead(nil, maleParents[index].id, nil, nil)
        end)

        local motherItem = menu:AddList(i18nU("mother"), femaleParentsList, nil, motherIndex):SetIcon("user-round")
        motherItem:on('listChange', function(index)
            CPlayer.SetPedHead(femaleParents[index].id, nil, nil, nil)
        end)

        local shapeMixBtn = menu:AddButton(i18nU("layouts.words.resemblance")):SetIcon("blend")
        shapeMixBtn:AddSliderPanel(10, math.floor(head.shapeMix * 10 + 0.5)):on('sliderUpdated', function(value)
            CPlayer.SetPedHead(nil, nil, value / 10, nil)
        end)

        local skinMixBtn = menu:AddButton(i18nU("skin_color")):SetIcon("palette")
        skinMixBtn:AddSliderPanel(10, math.floor(head.skinMix * 10 + 0.5)):on('sliderUpdated', function(value)
            CPlayer.SetPedHead(nil, nil, nil, value / 10)
        end)
    end

    if CPlayer.IsPedFreemode() then
        menu:AddSeparator(i18nU("hair"))
        local coloursList = {}
        for i = 0, GetNumHairColors() do
            coloursList[#coloursList + 1] = tostring(i)
        end

        local characters = Modules.Get('characters')

        local hairNum, hairList = GetNumberOfPedDrawableVariations(CPlayer().Ped, rageE.PedComponent.Hair), { }
        for i = 0, (hairNum - 1), 1 do
            if MATCH_PROJECT('rp:ninja') and i > characters.GetMaxFreeHaircutIndex(CPlayer.IsPedMale()) then
                goto skip
            end

            local hairName = GAME.GetComponentVariationName(CPlayer.GetModel(), rageE.PedComponent.Hair, i)
            hairList[#hairList + 1] = hairName ~= 'NULL' and hairName or tostring(i)
            ::skip::
        end

        local hairIndex <const> = CPlayer.GetPedComponentVariation(rageE.PedComponent.Hair).drawable + 1
        local haircutTypeItem = menu:AddList(i18n('haircut'), hairList, nil, hairIndex):SetIcon("scissors")
        haircutTypeItem:on("listChange", function(listIndex)
            local drawableId <const> = listIndex - 1
            CPlayer.SetPedComponentVariation(rageE.PedComponent.Hair, drawableId, nil, 0)
        end)

        bindValueInput(menu, haircutTypeItem, 0)

        local isNinja <const> = MATCH_PROJECT('rp:ninja')
        haircutTypeItem:AddColorPanel(not isNinja and 'haircut' or 'haircut_ninja'):on("colorUpdated", function(colorIndex)
            if not isNinja then
                CPlayer.SetPedHairColor(colorIndex, CPlayer.GetPedHairHighlightColor(), true)
            else
                CPlayer.SetPedComponentVariation(rageE.PedComponent.Hair, nil, colorIndex, nil)
            end
        end)

        menu:AddButton(i18n('hair_highlight_color')):SetIcon("paintbrush"):AddColorPanel("haircut"):on("colorUpdated", function(colorIndex)
            CPlayer.SetPedHairColor(CPlayer.GetPedHairColor(), colorIndex, true)
        end)

        menu:AddSeparator(i18nU("facial_hair"))

        local beardMax <const> = GetPedHeadOverlayNum(rageE.PedOverlay.FacialHair) - 1
        local beardTypeItem = menu:AddNumeralList(i18n('beard_type'), -1, beardMax, nil, getOverlayListIndex(rageE.PedOverlay.FacialHair)):SetIcon("scissors")

        beardTypeItem:on("listChange", function(listIndex)
            local overlayId = listIndex - 2
            overlayId = (overlayId == -1) and 255 or overlayId
            CPlayer.SetPedHeadOverlay(rageE.PedOverlay.FacialHair, overlayId, nil)
        end)

        bindValueInput(menu, beardTypeItem, -1)

        beardTypeItem:AddColorPanel("hair_overlay"):on("colorUpdated", function(colorIndex)
            CPlayer.SetPedHeadOverlayColor(rageE.PedOverlay.FacialHair, colorIndex, 0, true)
        end)

        local beardBtn = menu:AddButton(i18n('beard_size')):SetIcon("sliders-horizontal")
        beardBtn:AddSliderPanel(10, getOverlaySliderValue(rageE.PedOverlay.FacialHair)):on('sliderUpdated', function(value)
            local beardSize <const> = value / 10
            CPlayer.SetPedHeadOverlay(rageE.PedOverlay.FacialHair, nil, beardSize)
        end)

        menu:AddSeparator(i18nU("eyebrows"))
        menu:AddButton(i18n('eyebrows_size')):SetIcon("sliders-horizontal"):AddSliderPanel(10, getOverlaySliderValue(rageE.PedOverlay.Eyebrows)):on("sliderUpdated", function(value)
            local eyebrowsSize <const> = value / 10
            CPlayer.SetPedHeadOverlay(rageE.PedOverlay.Eyebrows, nil, eyebrowsSize)
        end)

        local eyebrowsType = menu:AddNumeralList(i18n('eyebrow_type'), -1, GetNumHeadOverlayValues(rageE.PedOverlay.Eyebrows) - 1, nil, getOverlayListIndex(rageE.PedOverlay.Eyebrows)):SetIcon("brush")
        eyebrowsType:on('listChange', function(listIndex)
            local overlayId = listIndex - 2
            overlayId = (overlayId == -1) and 255 or overlayId
            CPlayer.SetPedHeadOverlay(rageE.PedOverlay.Eyebrows, overlayId, nil)
        end)

        bindValueInput(menu, eyebrowsType, -1)

        local eyebrowsColor = menu:AddButton(i18n('eyebrows_color', 1)):SetIcon("paintbrush")
        eyebrowsColor:AddColorPanel("hair_overlay"):on("colorUpdated", function(colorIndex)
            CPlayer.SetPedHeadOverlayColor(rageE.PedOverlay.Eyebrows, colorIndex, nil)
        end)

        local eyebrowsSecondColor = menu:AddButton(i18n('eyebrows_color', 2)):SetIcon("paintbrush")
        eyebrowsSecondColor:AddColorPanel('hair_overlay'):on('colorUpdated', function(colorIndex)
            CPlayer.SetPedHeadOverlayColor(rageE.PedOverlay.Eyebrows, nil, colorIndex)
        end)

        menu:AddSeparator(i18nU("eyes"))

        local eyeColor = menu:AddNumeralList(i18nU('eyes_color'), 0, 31, nil, CPlayer.GetPedEyeColor() + 1):SetIcon("eye")
        eyeColor:on('listChange', function(listIndex)
            local eyeColorIndex = listIndex - 1
            CPlayer.SetPedEyeColor(eyeColorIndex)
        end)

        bindValueInput(menu, eyeColor, 0)
    end

    local componentsAndPropsItemsIds = {}

    menu:AddSeparator(i18nU("clothes"))
    for i = 1, #functionnalComponents do
        local componentId = functionnalComponents[i]

        if CPlayer.IsPedFreemode() and (componentId == rageE.PedComponent.Face or componentId == rageE.PedComponent.Hair) then
            goto continue
        end

        local textureList = nil
        local component <const> = CPlayer.GetPedComponentVariation(componentId)
        local minDrawable = 0
        local maxDrawable = GetNumberOfPedDrawableVariations(playerPed, componentId) - 1
        local maxTexture = GetNumberOfPedTextureVariations(playerPed, componentId, component.drawable) - 1

        local componentName = m.pedComponentIdxToName[componentId]:lower()
        local componentLabel = i18nU(componentName)

        local drawableList = menu:AddNumeralList(componentLabel, minDrawable, maxDrawable, nil, component.drawable + 1):SetIcon(componentIcons[componentId])

        componentsAndPropsItemsIds[drawableList:GetId()] = { type = 'component', id = componentId }

        drawableList:on('listChange', function(listIndex)
            local index = listIndex - 1
            CPlayer.SetPedComponentVariation(componentId, index, 0, nil)

            local itemIdx = tonumber(Utils.String.Split(textureList.id, '_')[2])
            local menuItem = menu.items[itemIdx]

            maxTexture = GetNumberOfPedTextureVariations(playerPed, componentId, index) - 1
            local content, contentLen = {}, 0

            for j = 0, maxTexture do
                contentLen = contentLen + 1
                content[contentLen] = j
            end

            menuItem.listIndex = 1
            menuItem.content = content
            menu:Refresh()
        end)

        bindValueInput(menu, drawableList, minDrawable)

        local minTexture = 0

        textureList = menu:AddNumeralList(i18nU("skin_variation", componentLabel), minTexture, maxTexture, nil, component.texture + 1):SetIcon("palette")
        textureList:on('listChange', function(listIndex)
            CPlayer.SetPedComponentVariation(componentId, nil, listIndex - 1)
        end)

        bindValueInput(menu, textureList, minTexture)

        :: continue ::
    end

    menu:AddSeparator(i18nU("skin_props"))
    for i = 1, #functionnalProps do
        local propId = functionnalProps[i]

        local textureList = nil
        local prop <const> = CPlayer.GetPedPropIndex(propId)
        local minDrawable = -1
        local maxDrawable = GetNumberOfPedPropDrawableVariations(playerPed, propId) - 1
        local maxTexture = math.max(GetNumberOfPedPropTextureVariations(playerPed, propId, prop.drawable) - 1, 0)

        local propName = m.pedPropIdxToName[propId]:lower()
        local propNameLower = propName:lower()
        local propLabel = i18nU(propNameLower)

        local drawableList = menu:AddNumeralList(propLabel, minDrawable, maxDrawable, nil, prop.drawable + 2):SetIcon(propIcons[propId])

        componentsAndPropsItemsIds[drawableList:GetId()] = { type = 'prop', id = propId }

        drawableList:on('listChange', function(listIndex)
            local index = listIndex - 2
            CPlayer.SetPedPropIndex(propId, index, 0, true)

            local itemIdx = tonumber(Utils.String.Split(textureList.id, '_')[2])
            local menuItem = menu.items[itemIdx]

            maxTexture = math.max(GetNumberOfPedPropTextureVariations(playerPed, propId, index) - 1, 0)
            local content, contentLen = {}, 0

            for j = 0, maxTexture do
                contentLen = contentLen + 1
                content[contentLen] = j
            end

            menuItem.listIndex = 1
            menuItem.content = content

            menu:Refresh()
        end)

        bindValueInput(menu, drawableList, minDrawable)

        local minTexture = 0

        textureList = menu:AddNumeralList(i18nU("skin_variation", propLabel), minTexture, maxTexture, nil, math.max(prop.texture, 0) + 1):SetIcon("palette")
        textureList:on('listChange', function(listIndex)
            CPlayer.SetPedPropIndex(propId, nil, listIndex - 1, true)
        end)

        bindValueInput(menu, textureList, minTexture)
    end

    menu:on('hovered', function(itemId)
        local itemData <const> = componentsAndPropsItemsIds[itemId]
        if not itemData and buttonsMgr then
            buttonsMgr:Destroy()
            buttonsMgr = nil
            return
        end

        if buttonsMgr or not itemData then
            return
        end

        setupSpectateInstructionalButtons(itemData)
    end)

    menu:on('close', function()
        if buttonsMgr then
            buttonsMgr:Destroy()
            buttonsMgr = nil
        end
    end)

    if CPlayer.IsPedFreemode() then
        menu:AddSeparator(i18nU("makeup"))
        menu:AddButton(i18n('makeup_thickness')):SetIcon("sliders-horizontal"):AddSliderPanel(10, getOverlaySliderValue(rageE.PedOverlay.Makeup)):on("sliderUpdated", function(value)
            local makeupThickness <const> = value / 10
            CPlayer.SetPedHeadOverlay(rageE.PedOverlay.Makeup, nil, makeupThickness)
        end)

        local makeupType = menu:AddNumeralList(i18n('makeup_type'), -1, GetNumHeadOverlayValues(rageE.PedOverlay.Makeup) - 1, nil, getOverlayListIndex(rageE.PedOverlay.Makeup)):SetIcon("sparkles")
        makeupType:on('listChange', function(listIndex)
            local overlayId = listIndex - 2
            overlayId = (overlayId == -1) and 255 or overlayId
            CPlayer.SetPedHeadOverlay(rageE.PedOverlay.Makeup, overlayId, nil)
        end)

        bindValueInput(menu, makeupType, -1)

        local makeupColor = menu:AddButton(i18n('makeup_color', 1)):SetIcon("paintbrush")
        makeupColor:AddColorPanel("makeup"):on("colorUpdated", function(colorIndex)
            CPlayer.SetPedHeadOverlayColor(rageE.PedOverlay.Makeup, colorIndex, nil)
        end)

        local makeupSecondColor = menu:AddButton(i18n('makeup_color', 2)):SetIcon("paintbrush")
        makeupSecondColor:AddColorPanel("makeup"):on("colorUpdated", function(colorIndex)
            CPlayer.SetPedHeadOverlayColor(rageE.PedOverlay.Makeup, nil, colorIndex)
        end)

        menu:AddSeparator(i18nU("lipstick"))
        menu:AddButton(i18n('lipstick_thickness')):SetIcon("sliders-horizontal"):AddSliderPanel(10, getOverlaySliderValue(rageE.PedOverlay.Lipstick)):on("sliderUpdated", function(value)
            local lipstickThickness = value / 10
            CPlayer.SetPedHeadOverlay(rageE.PedOverlay.Lipstick, nil, lipstickThickness)
        end)

        local lipstickType = menu:AddNumeralList(i18n('lipstick_type'), -1, GetNumHeadOverlayValues(rageE.PedOverlay.Lipstick) - 1, nil, getOverlayListIndex(rageE.PedOverlay.Lipstick)):SetIcon("smile")
        lipstickType:on('listChange', function(listIndex)
            local overlayId = listIndex - 2
            overlayId = (overlayId == -1) and 255 or overlayId
            CPlayer.SetPedHeadOverlay(rageE.PedOverlay.Lipstick, overlayId, nil)
        end)

        bindValueInput(menu, lipstickType, -1)

        local lipstickColor = menu:AddButton(i18n('lipstick_color', 1)):SetIcon("paintbrush")
        lipstickColor:AddColorPanel("makeup"):on("colorUpdated", function(colorIndex)
            CPlayer.SetPedHeadOverlayColor(rageE.PedOverlay.Lipstick, colorIndex, nil)
        end)

        menu:AddSeparator(i18nU("blush"))
        menu:AddButton(i18n('blush_thickness')):SetIcon("sliders-horizontal"):AddSliderPanel(10, getOverlaySliderValue(rageE.PedOverlay.Blush)):on("sliderUpdated", function(value)
            local blushThickness = value / 10
            CPlayer.SetPedHeadOverlay(rageE.PedOverlay.Blush, nil, blushThickness)
        end)

        local blushType = menu:AddNumeralList(i18nU('blush'), -1, GetNumHeadOverlayValues(rageE.PedOverlay.Blush) - 1, nil, getOverlayListIndex(rageE.PedOverlay.Blush)):SetIcon("sparkles")
        blushType:on('listChange', function(listIndex)
            local overlayId = listIndex - 2
            overlayId = (overlayId == -1) and 255 or overlayId
            CPlayer.SetPedHeadOverlay(rageE.PedOverlay.Blush, overlayId, nil)
        end)

        bindValueInput(menu, blushType, -1)

        local blushColor = menu:AddButton(i18n('blush_color')):SetIcon("paintbrush")
        blushColor:AddColorPanel("makeup"):on("colorUpdated", function(colorIndex)
            CPlayer.SetPedHeadOverlayColor(rageE.PedOverlay.Blush, colorIndex, nil)
        end)
    end

    if CPlayer.GetModel() == CPlayer.Get('GM').character.skin.model then
        menu:SetActionButton({ label = i18nU('save'), icon = 'save' }):on('buttonPress', function()
            m:TriggerServerCallback('trySaveSkin', function(err)
                if err then
                    local errorLabel = m.Errors[err]
                    if errorLabel then
                        GAME.Notification(errorLabel)
                    end

                    return
                end

                GAME.Notification(i18n("admin_skin_saved"))
                menu:Show(false, true)
            end, CPlayer().Skin)
        end)
    else
        menu:SetActionButton(nil)
    end

    menu:Refresh()

    parentMenu:SwitchTo(menu)
end

function m.CreateSkinChangerMenu()
    m.skinChangerMenu = SEED.Classes.xMenu('admin_skin_menu', i18n("skin"), i18nU('change_skin'))
end

m:OnStart(function()
    for k, v in pairs(rageE.PedComponent) do
        m.pedComponentIdxToName[v] = k
    end

    for k, v in pairs(rageE.PedProp) do
        m.pedPropIdxToName[v] = k
    end
end)
