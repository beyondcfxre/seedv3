--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if (Modules.Get('illegal-core-gta5') or {}).CrewsMode ~= 'organization' then
    return
end

local m = iAm("illegal-core-gta5")
local paymentGateway = Modules.Get("payment-gateway-gta5")
local CFG <const> = m:CFG()

local function createCrewCreationMenu(organizationLabel, crewCreationPrice, orgId)
    local crewCreationMenu <const> = SEED.Classes.xMenu("crew_creation_build", i18n("illegal_core_create_crew"), i18n("crew_creation"), true, true)

    local setNameButton = crewCreationMenu:AddButton(i18n("illegal_core_crew_label"), i18n("illegal_core_crew_creation_cost", organizationLabel, SEED.LocalizeCurrency(crewCreationPrice, "cash", true))):SetIcon("tag")
    setNameButton:SetRightText(i18n("set"))
    setNameButton:on("buttonPress", function()
        local isValidName, result = m.ShowCrewNameInput()
        if not isValidName then
            if result then
                GAME.Notification(result)
            end
            return
        end

        paymentGateway.OpenPaymentMenu(crewCreationPrice, false, crewCreationMenu, function(paymentMethod)
            if not paymentMethod then
                return
            end

            m:TriggerServerCallback("createCrew", function(errorCode)
                if errorCode then
                    GAME.Notification(m.GetErrorMessage(errorCode))
                    return
                end

                GAME.Notification(i18n("illegal_core_crew_created", result))
                crewCreationMenu:Show(false, true)
            end, paymentMethod, orgId, result)
        end, true, false, true)
    end)

    return crewCreationMenu
end

local function createCrewMenu(crew, isPrincipalCrew)
    local crewMenu <const> = SEED.Classes.xMenu("crew", ("%s%s"):format(crew.name, isPrincipalCrew and " ⭐" or ""), i18n("illegal_core_crew_title", crew.name), true, true)

    crewMenu:AddButton(i18n("illegal_core_crew_level", crew.level)):SetIcon("star")
    crewMenu:AddButton(i18n("illegal_core_crew_xp", crew.xp, CFG.CrewLevelUpXpThreshold)):SetIcon("trending-up")

    if crew.membersCount < crew.capacity and not m.GetCurrentCrew() and crew.invitationPolicy == m.CrewInvitationPolicy.PUBLIC then
        crewMenu:AddButton(i18n("illegal_core_join_crew")):SetIcon("user-plus"):on("buttonPress", function()
            m:TriggerServerCallback("joinPublicCrew", function(errorCode)
                if errorCode then
                    GAME.Notification(m.GetErrorMessage(errorCode))
                    return
                end

                GAME.Notification(i18n("illegal_core_crew_joined", crew.name))
                crewMenu:Show(false, true)
            end, crew.id)
        end)
    end

    return crewMenu
end

local function createCrewBrowseMenu(organization)
    local crewBrowseMenu <const> = SEED.Classes.xMenu("crew_browse", i18n("crew_list"), i18n("illegal_core_crews_of", organization.label), true, true)

    for i = 1, #organization.crews do
        local crew <const> = organization.crews[i]
        local isPrincipalCrew <const> = organization.principalCrewId == crew.id
        local crewMenuBtn <const> = crewBrowseMenu:AddSubmenu(createCrewMenu(crew, isPrincipalCrew)):SetIcon("users")

        crewMenuBtn:SetRightText(("(%i/%i) ➤"):format(crew.membersCount, crew.capacity))
    end

    return crewBrowseMenu
end

local function openCrewCreationMenu(organization)
    organization.parent = m.factions[organization.parentId]
    local currentCrew <const> = m.GetCurrentCrew()
    local menu <const> = SEED.Classes.xMenu("crew_creation", i18n("recruiter"), ("%s (%s)"):format(organization.label, organization.parent.label), true, true)

    menu:AddButton(i18n("illegal_core_current_capacity", #organization.crews, organization.capacity)):SetIcon("users")

    if not currentCrew and #organization.crews < organization.capacity then
        local crewCreationPrice <const> = m.GetCrewCreationCost(organization.parent.influence)
        local createCrewBtn <const> = menu:AddSubmenu(createCrewCreationMenu(organization.label, crewCreationPrice, organization.id)):SetIcon("plus")
        createCrewBtn:SetRightText(SEED.LocalizeCurrency(crewCreationPrice, "cash", true))
    end

    if #organization.crews > 0 then
        local browseButton <const> = menu:AddSubmenu(createCrewBrowseMenu(organization)):SetIcon("list")
        browseButton:SetRightText("➤")
    end

    if currentCrew and currentCrew.parent and currentCrew.parent.id == organization.id then
        menu:AddButton(i18n("illegal_core_leave_crew"), i18n("illegal_core_leave_crew_description")):SetIcon("log-out"):on("buttonPress", function()
            m:TriggerServerCallback("leaveCurrentCrew", function(errorCode)
                if errorCode then
                    GAME.Notification(m.GetErrorMessage(errorCode))
                    return
                end
                GAME.Notification(i18n("illegal_core_crew_left"))
                menu:Show(false, true)
            end)
        end)
    end

    menu:Show(true)
end

m:OnNet("openCrewCreationMenu", openCrewCreationMenu)

m:OnNet('openLesterMenu', function(data)
    local menu = SEED.Classes.xMenu('illegal_lester', 'Lester', 'Groupes indépendants', true, true)

    if not data.crewName then
        menu:AddButton('Créer un groupe indépendant', ('Choisissez le nom de votre groupe. Prix : %s en argent sale'):format(SEED.LocalizeCurrency(data.price, 'black_cash', true)))
            :SetIcon('users')
            :SetRightText(SEED.LocalizeCurrency(data.price, 'black_cash', true))
            :on('buttonPress', function()
                local isValidName, name = m.ShowCrewNameInput()

                if not isValidName then
                    if name then
                        GAME.Notification(name)
                    end
                    return
                end

                m:TriggerServerCallback('createIndependentCrew', function(errorCode)
                    if errorCode then
                        GAME.Notification(m.GetErrorMessage(errorCode))
                        return
                    end

                    GAME.Notification(('Groupe ~g~%s~s~ créé. Gérez-le avec F7.'):format(name))
                    menu:Show(false, true)
                end, 'black_cash', name)
            end)
    else
        menu:AddButton(('Votre groupe : %s'):format(data.crewName), 'Gérez-le avec le menu de groupe (F7).'):SetIcon('info')
    end

    local overview = data.overview

    if overview then
        local overviewMenu = SEED.Classes.xMenu('illegal_lester_overview', 'Consulter les groupes', 'Les groupes indépendants', true, true)

        local independentMembers = 0
        for _, group in ipairs(overview.independents or {}) do
            independentMembers = independentMembers + (group.members or 0)
        end

        overviewMenu:AddButton('Groupes indépendants', ('%d membre(s) au total'):format(independentMembers)):SetIcon('users'):SetRightText(tostring(#(overview.independents or {})))
        if #(overview.independents or {}) > 0 then
            overviewMenu:AddSeparator('Liste')

            for _, group in ipairs(overview.independents) do
                overviewMenu:AddButton(group.name, ('Niveau %d'):format(group.level or 1)):SetIcon('user'):SetRightText(('%d membre(s)'):format(group.members))
            end
        end

        menu:AddSubmenu(overviewMenu):SetIcon('list')
    end
    menu:Show(true)
end)
local lesterBlip = nil

local function refreshLesterBlip(coords)
    if lesterBlip then
        RemoveBlip(lesterBlip)
        lesterBlip = nil
    end

    if type(coords) ~= 'table' or not coords.x then
        return
    end

    lesterBlip = AddBlipForCoord(coords.x + 0.0, coords.y + 0.0, coords.z + 0.0)
    SetBlipSprite(lesterBlip, 77)
    SetBlipColour(lesterBlip, 3)
    SetBlipScale(lesterBlip, 0.85)
    SetBlipAsShortRange(lesterBlip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName('Lester')
    EndTextCommandSetBlipName(lesterBlip)
end

AddStateBagChangeHandler('IllegalLesterCoords', 'global', function(_, _, value)
    refreshLesterBlip(value)
end)

CreateThread(function()
    refreshLesterBlip(GlobalState.IllegalLesterCoords)
end)