--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("peds")
local CFG = m:CFG()

m.TiedHaircutsCFG = Utils.LoadJsonFile(CURRENT_RESOURCE, ("%s/data/tiedHaircuts.json"):format(m:GetPath())) or { [tostring(`mp_m_freemode_01`)] = {}, [tostring(`mp_f_freemode_01`)] = {} }
m.untiedHaircut = nil

function m.UseHairTie()
    local playerPedModel = tostring(CPlayer.GetModel())
    local currentHairDrawableId = GetPedDrawableVariation(CPlayer().Ped, rageE.PedComponent.Hair)
    local currentHairDlcUid = GAME.GetPedDrawableDlcUniqueId(CPlayer().Ped, rageE.PedComponent.Hair, currentHairDrawableId)
    if not currentHairDlcUid then
        IO.Error("UseHairTie -> Failed to get hair dlc string")
        return
    end

    local untiedHaircutDlcString = m.untiedHaircut
    if not untiedHaircutDlcString and not m.TiedHaircutsCFG[playerPedModel][currentHairDlcUid] then
        GAME.Notification(i18n("peds_hairtie_not_possible"))
        return
    end

    local hairDlcUid = untiedHaircutDlcString or m.TiedHaircutsCFG[playerPedModel][currentHairDlcUid]
    local hairDrawableId = GAME.GetPedDrawableFromDlcUniqueId(CPlayer().Ped, rageE.PedComponent.Hair, hairDlcUid)

    local freeDict = GAME.RequestAnimDict("clothingtie")
    local animFlags = rageE.AF.UPPERBODY | rageE.AF.SECONDARY | rageE.AF.NOT_INTERRUPTABLE
    TaskPlayAnim(CPlayer().Ped, "clothingtie", "check_out_a", 8.0, 8.0, -1, animFlags, 0, false, false, false)
    local animDuration = GetAnimDuration("clothingtie", "check_out_a")

    Wait(math.floor((animDuration * 0.65) * 1000))

    CPlayer.SetPedComponentVariation(rageE.PedComponent.Hair, hairDrawableId, 0, 0)

    freeDict()

    if not untiedHaircutDlcString then
        m.untiedHaircut = currentHairDlcUid
        return
    end

    m.untiedHaircut = nil
end

if DEV then
    local worldEditorMod = Modules.Get('world-editor')

    local dummyPedCoords = vector4(-145.135, -594.856, 210.775, 3.920)
    local currentDummyPedModel = nil
    local tiedHaircutDisplayed = false
    local haircutsSubmenu = nil
    local dummyPed = nil
    local camHandle = nil
    local tempConfig = {}

    for model, haircuts in pairs(m.TiedHaircutsCFG) do
        if not tempConfig[model] then
            tempConfig[model] = {}
        end

        for hairDlcUid, tiedHaircutDlcUid in pairs(haircuts) do
            tempConfig[model][hairDlcUid] = tiedHaircutDlcUid
        end
    end

    local function makeHairList()
        local hairList = {}
        local hairNum = GetNumberOfPedDrawableVariations(dummyPed, rageE.PedComponent.Hair)

        for i = 0, (hairNum - 1) do
            hairList[#hairList + 1] = tostring(i)
        end

        return hairList
    end

    local function spawnDummyPed(model)
        dummyPed = GAME.SpawnPed(model, dummyPedCoords.xyz, dummyPedCoords.w, false, true)
        FreezeEntityPosition(dummyPed, true)
    end

    local function deleteDummyPed()
        if dummyPed then
            GAME.DeleteEntity(dummyPed)
            dummyPed = nil
        end
    end

    local function createAndRenderCam()
        camHandle = GAME.CreateRotatingEntityCamera(dummyPed, { bone = rageE.PedBoneTag.SKEL_Head, distFromEntity = 0.6, enableZoomTweak = false, autoRender = false })
        SetCamActive(camHandle, true)
        RenderScriptCams(true, false, 0, false, true)
        SetFocusPosAndVel(dummyPedCoords.x, dummyPedCoords.y, dummyPedCoords.z, 0.0, 0.0, 0.0)
    end

    local function deleteCam()
        RenderScriptCams(false, false, 0, false, true)
        GAME.DestroyCam(camHandle)
        camHandle = nil
        ClearFocus()
    end

    local function setCurrentDisplayedHair(drawableId)
        SetPedComponentVariation(dummyPed, rageE.PedComponent.Hair, drawableId, 0, 0)
    end

    local function getHairTiedHaircut(hairDrawableId)
        local pedModelStr = tostring(currentDummyPedModel)
        local tempPedConfig = tempConfig[pedModelStr]
        if not tempPedConfig then
            return nil
        end

        local hairDlcUid = GAME.GetPedDrawableDlcUniqueId(dummyPed, rageE.PedComponent.Hair, hairDrawableId)
        local tiedHaircutDlcUid = tempPedConfig[hairDlcUid]
        if not tiedHaircutDlcUid then
            return nil
        end

        return GAME.GetPedDrawableFromDlcUniqueId(dummyPed, rageE.PedComponent.Hair, tiedHaircutDlcUid)
    end

    local function setHairTiedHaircut(hairDrawableId, tiedHaircutDrawableId)
        local pedModelStr = tostring(currentDummyPedModel)
        local tempPedConfig = tempConfig[pedModelStr]
        if not tempPedConfig then
            tempPedConfig = {}
            tempConfig[pedModelStr] = tempPedConfig
        end

        local hairDlcUid = GAME.GetPedDrawableDlcUniqueId(dummyPed, rageE.PedComponent.Hair, hairDrawableId)

        if tiedHaircutDrawableId == -1 then
            tempPedConfig[hairDlcUid] = nil
            IO.Debug(("setHairTiedHaircut -> %s : nil"):format(hairDlcUid))
            return
        end

        local tiedHaircutDlcUid = GAME.GetPedDrawableDlcUniqueId(dummyPed, rageE.PedComponent.Hair, tiedHaircutDrawableId)
        tempPedConfig[hairDlcUid] = tiedHaircutDlcUid
        IO.Debug(("setHairTiedHaircut -> %s : %s"):format(hairDlcUid, tiedHaircutDlcUid))
    end

    local function setTiedHaircutDisplayed(tiedHaircutDrawableId)
        tiedHaircutDisplayed = true
        SetPedComponentVariation(dummyPed, rageE.PedComponent.Hair, tiedHaircutDrawableId == -1 and 0 or tiedHaircutDrawableId, 0, 0)
    end

    local function saveCurrentTempConfig()
        IO.Debug(json.encode(tempConfig, { indent = true }))

        for model, haircuts in pairs(tempConfig) do
            if not m.TiedHaircutsCFG[model] then
                m.TiedHaircutsCFG[model] = {}
            end

            for hairDlcUid, tiedHaircutDlcUid in pairs(haircuts) do
                m.TiedHaircutsCFG[model][hairDlcUid] = tiedHaircutDlcUid
            end
        end

        IO.Debug(json.encode(m.TiedHaircutsCFG))

        GAME.Notification(i18n("peds_hairtie_saved"))
        m:EmitServer('saveTiedHaircuts', m.TiedHaircutsCFG)
    end

    local function populateHairCfgSubmenu(model)
        spawnDummyPed(model)
        createAndRenderCam()

        haircutsSubmenu:SetActionButton({ label = i18n("save"), icon = 'save' }):on('buttonPress', function()
            saveCurrentTempConfig()
            haircutsSubmenu:Show(false)
        end)

        local hairListContent = makeHairList()

        local tiedHaircutListContent = table.clone(hairListContent)
        table.insert(tiedHaircutListContent, 1, i18n("peds_hairtie_none"))

        local hairList = haircutsSubmenu:AddList(i18n("layouts.words.haircut"), hairListContent):SetIcon("scissors")
        local hairIdInput = haircutsSubmenu:AddInput(i18n("peds_hairtie_haircut_id")):SetIcon('hash')
        local tiedHaircutList = haircutsSubmenu:AddList(i18n("peds_hairtie_tied_haircut"), tiedHaircutListContent):SetIcon("scissors")
        local tiedHaircutIdInput = haircutsSubmenu:AddInput(i18n("peds_hairtie_tied_haircut_id")):SetIcon('hash')

        hairIdInput:on('inputChange', function(value)
            hairIdInput:SetValue(nil)

            local drawableId = tonumber(value)
            if not drawableId or drawableId < 0 or drawableId >= #hairListContent then
                return
            end

            local listIndex = drawableId + 1
            hairList:SetListIndex(listIndex)

            setCurrentDisplayedHair(drawableId)
            local tiedHaircutDrawableId = getHairTiedHaircut(drawableId)
            tiedHaircutList:SetListIndex(tiedHaircutDrawableId and tiedHaircutDrawableId + 2 or 1)
        end)

        hairList:on('listChange', function(listIndex)
            local hairDrawableId = listIndex - 1
            setCurrentDisplayedHair(hairDrawableId)
            local tiedHaircutDrawableId = getHairTiedHaircut(hairDrawableId)
            tiedHaircutList:SetListIndex(tiedHaircutDrawableId and tiedHaircutDrawableId + 2 or 1)
        end)

        tiedHaircutIdInput:on('inputChange', function(value)
            tiedHaircutIdInput:SetValue(nil)

            local tiedDrawableId = tonumber(value)
            if not tiedDrawableId or tiedDrawableId < 0 or tiedDrawableId >= #hairListContent then
                return
            end

            local listIndex = tiedDrawableId + 2
            tiedHaircutList:SetListIndex(listIndex)

            local hairDrawableId = hairList:GetListIndex() - 1
            setHairTiedHaircut(hairDrawableId, tiedDrawableId)
            setTiedHaircutDisplayed(tiedDrawableId)
        end)

        tiedHaircutList:on('listChange', function(listIndex)
            local hairDrawableId = hairList:GetListIndex() - 1
            local tiedDrawableId = listIndex - 2
            setHairTiedHaircut(hairDrawableId, tiedDrawableId)
            setTiedHaircutDisplayed(tiedDrawableId)
        end)

        do
            local hairDrawableId = 0
            setCurrentDisplayedHair(hairDrawableId)
            local tiedHaircutDrawableId = getHairTiedHaircut(hairDrawableId)
            if tiedHaircutDrawableId then
                tiedHaircutList:SetListIndex(tiedHaircutDrawableId + 2)
            end
        end

        local function onHovered(itemId)
            if itemId == tiedHaircutList.id then
                local hairDrawableId = hairList:GetListIndex() - 1
                setTiedHaircutDisplayed(getHairTiedHaircut(hairDrawableId) or -1)
            else
                if tiedHaircutDisplayed then
                    tiedHaircutDisplayed = false
                    local hairDrawableId = hairList:GetListIndex() - 1
                    setCurrentDisplayedHair(hairDrawableId)
                end
            end
        end

        haircutsSubmenu:on('hovered', onHovered)
        haircutsSubmenu:once('close', function()
            if tiedHaircutDisplayed then
                tiedHaircutDisplayed = false
                local hairDrawableId = hairList:GetListIndex() - 1
                setCurrentDisplayedHair(hairDrawableId)
            end

            haircutsSubmenu:removeListener('hovered', onHovered)
        end)
    end

    function m.CreateHairConfigSubmenu()
        m.hairGenderSelectionSubmenu = SEED.Classes.xMenu('hair_gender_selection_submenu', i18n("peds_hairtie_config_title"), i18n("peds_hairtie_config_subtitle"))

        m.hairGenderSelectionSubmenu:on('close', function(_, goingToMenu)
            if goingToMenu then return end
            worldEditorMod.SetWorldEditorDisplay(true)
        end)

        m.hairGenderSelectionSubmenu:AddButton(i18nU("male")):SetIcon("mars"):on('buttonPress', function()
            haircutsSubmenu:Reset()
            currentDummyPedModel = `mp_m_freemode_01`
            populateHairCfgSubmenu(currentDummyPedModel)
            m.hairGenderSelectionSubmenu:SwitchTo(haircutsSubmenu)
        end)

        m.hairGenderSelectionSubmenu:AddButton(i18nU("female")):SetIcon("venus"):on('buttonPress', function()
            haircutsSubmenu:Reset()
            currentDummyPedModel = `mp_f_freemode_01`
            populateHairCfgSubmenu(currentDummyPedModel)
            m.hairGenderSelectionSubmenu:SwitchTo(haircutsSubmenu)
        end)
    end

    m.CreateHairConfigSubmenu()
    haircutsSubmenu = SEED.Classes.xMenu('haircuts_submenu', i18n("peds_hairtie_haircuts_title"), i18n("peds_hairtie_haircuts_subtitle"))
    haircutsSubmenu:on('close', function()
        deleteCam()
        deleteDummyPed()
    end)

    worldEditorMod.RegisterCategoryAction('Coupes', function()
        worldEditorMod.SetWorldEditorDisplay(false)
        m.hairGenderSelectionSubmenu:Show(true)
    end)
end

m:OnNet('useHairTie', m.UseHairTie)