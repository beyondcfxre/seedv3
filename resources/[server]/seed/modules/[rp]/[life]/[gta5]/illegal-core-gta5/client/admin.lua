--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("illegal-core-gta5")

local adminMod = Modules.Get('admin')

local drugsMod = Modules.Get('drugs-gta5')

local ui = Modules.Get('ui')

local USE_SIMPLE_CREWS <const> = Modules.Get('illegal-core-gta5').CrewsMode == 'simple-crews'

local mainMenu = nil

local hqBlipsToggled = false
local hqBlips = {}

local function clearHqBlips()
    for i = 1, #hqBlips do
        hqBlips[i]:Remove()
    end

    table.wipe(hqBlips)
end

local function drawHqBlips(hqList)
    clearHqBlips()

    for i = 1, #hqList do
        local hq <const> = hqList[i]

        local blip = GAME.RegisterBlip(hq.coords)
        blip:SetSprite(855)
            :SetName(i18n('illegal_core_hq_blip', hq.label))
            :SetColour(hq.colour)
            :SetScale(GlobalCFG.DefaultBlip.Scale * 1.3)
            :Init()

        hqBlips[i] = blip
    end
end

local function addHqBlipsCheckbox(menu)
    local checkbox <const> = menu:AddCheckbox(i18n("illegal_core_admin_show_hq"), hqBlipsToggled, i18n("illegal_core_admin_show_hq_description")):SetIcon("map-pin")

    checkbox:on("checkboxChange", function(checked)
        hqBlipsToggled = checked

        if not checked then
            clearHqBlips()
            return
        end

        m:EmitServerCb('getAllHQCoords', function(errorCode, hqList)
            if errorCode then
                hqBlipsToggled = false
                checkbox:SetChecked(false)
                GAME.Notification(m.GetErrorMessage(errorCode))
                return
            end

            drawHqBlips(hqList)
        end)
    end)
end

local function askText(title, maxCharacters)
    local inputBox = SEED.Classes.InputBox(title, { maxCharacters = maxCharacters or 32 })
    local p = promise.new()

    inputBox:on('confirmed', function(result)
        p:resolve(result)
        inputBox:Close()
    end)

    local result = Citizen.Await(p)
    return result ~= '' and result or nil
end

local function teleportTo(coords)
    if not coords then
        return
    end

    local ped = PlayerPedId()
    SetEntityCoords(ped, coords.x + 0.0, coords.y + 0.0, coords.z + 0.5, false, false, false, false)
end

local crewsListMenu, crewDetailMenu, crewMemberMenu, crewGradesMenu
local openCrewDetail

local function crewAction(crewId, action, value, extra, onDone)
    m:EmitServerCb('staffCrewAction', function(err, result)
        if err then
            GAME.Notification(type(result) == 'string' and result or m.GetErrorMessage(err))
            return
        end

        if onDone then
            onDone(result)
        else
            GAME.Notification(i18n('illegal_core_changes_applied'))
            openCrewDetail(crewId)
        end
    end, crewId, action, value, extra)
end

local function openMemberMenu(crewId, member, grades)
    crewMemberMenu:Reset()
    crewMemberMenu.label = member.name

    crewMemberMenu:AddButton(('Grade : %s'):format(member.grade)):SetIcon('info')
    crewMemberMenu:AddButton(member.serverId and ('Connecté (ID %d)'):format(member.serverId) or 'Hors ligne'):SetIcon(member.serverId and 'wifi' or 'wifi-off')

    crewMemberMenu:AddButton('Changer de grade'):SetIcon('arrow-up-down'):SetRightText('➤'):on('buttonPress', function()
        crewGradesMenu:Reset()

        for _, grade in ipairs(grades) do
            crewGradesMenu:AddButton(grade.label):SetIcon(grade.label == member.grade and 'check' or 'chevron-right'):on('buttonPress', function()
                crewAction(crewId, 'setGrade', member.characterId, grade.id)
            end)
        end

        crewMemberMenu:SwitchTo(crewGradesMenu)
    end)

    crewMemberMenu:AddButton('Nommer Boss', 'L\'ancien Boss devient Bras droit.'):SetIcon('crown'):on('buttonPress', function()
        crewAction(crewId, 'setBoss', member.characterId)
    end)

    if member.serverId then
        crewMemberMenu:AddButton('Se téléporter à lui'):SetIcon('navigation'):on('buttonPress', function()
            local targetPlayer = GetPlayerFromServerId(member.serverId)
            local ped = targetPlayer ~= -1 and GetPlayerPed(targetPlayer) or 0

            if ped == 0 then
                GAME.Notification('~r~Joueur trop loin : utilisez le menu Joueurs.')
                return
            end

            teleportTo(GetEntityCoords(ped))
        end)
    end

    crewMemberMenu:AddButton('~r~Retirer du groupe'):SetIcon('user-minus'):on('buttonPress', function()
        ui.Confirm({
            title = 'Retirer du groupe',
            description = ('Retirer %s du groupe ?'):format(member.name),
            confirmLabel = 'Retirer',
        }, function(confirmed)
            if confirmed then
                crewAction(crewId, 'kick', member.characterId)
            end
        end)
    end)

    crewDetailMenu:SwitchTo(crewMemberMenu)
end

openCrewDetail = function(crewId)
    m:EmitServerCb('staffGetCrew', function(err, crew, members, grades)
        if err then
            GAME.Notification(m.GetErrorMessage(err))
            return
        end

        crewDetailMenu:Reset(true)
        crewDetailMenu.label = crew.name

        crewDetailMenu:AddButton('Type', crew.orgLabel and ('Organisation : %s'):format(crew.orgLabel) or nil):SetIcon('shield'):SetRightText(crew.faction .. (crew.isPrincipal and ' ⭐' or ''))
        crewDetailMenu:AddButton('Niveau'):SetIcon('trophy'):SetRightText(('%d (%d XP)'):format(crew.level, crew.xp))
        crewDetailMenu:AddButton('Membres'):SetIcon('users'):SetRightText(('%d / %d'):format(crew.members, crew.capacity))

        crewDetailMenu:AddSeparator('Actions')

        crewDetailMenu:AddButton('Ajouter de l\'XP', 'Une valeur négative en retire.'):SetIcon('star'):on('buttonPress', function()
            local amount = tonumber(askText('XP à ajouter', 8))
            if amount then
                crewAction(crew.id, 'addXp', amount)
            end
        end)

        crewDetailMenu:AddButton('Définir le niveau'):SetIcon('trending-up'):on('buttonPress', function()
            local level = tonumber(askText('Niveau', 3))
            if level then
                crewAction(crew.id, 'setLevel', level)
            end
        end)

        crewDetailMenu:AddButton('Renommer'):SetIcon('tag'):on('buttonPress', function()
            local name = askText('Nouveau nom', 32)
            if name then
                crewAction(crew.id, 'rename', name)
            end
        end)

        crewDetailMenu:AddButton('Ajouter un membre', 'Par l\'ID du joueur connecté.'):SetIcon('user-plus'):on('buttonPress', function()
            local id = tonumber(askText('ID du joueur', 6))
            if id then
                crewAction(crew.id, 'addMember', id)
            end
        end)

        crewDetailMenu:AddButton('Accès au groupe', 'Public ou sur invitation.'):SetIcon('door-open'):on('buttonPress', function()
            crewAction(crew.id, 'togglePolicy')
        end)

        if not crew.independent then
            crewDetailMenu:AddButton(crew.isPrincipal and 'Retirer le statut principal' or 'Rendre principal ⭐', 'Le groupe principal a le coffre de l\'organisation (un seul par organisation).'):SetIcon('star'):on('buttonPress', function()
                crewAction(crew.id, 'togglePrincipal')
            end)
        end

        if crew.hasStash then
            crewDetailMenu:AddButton('Se téléporter au coffre'):SetIcon('package'):on('buttonPress', function()
                crewAction(crew.id, 'stashCoords', nil, nil, teleportTo)
            end)
        end

        crewDetailMenu:AddButton('Rassembler les membres connectés', 'Les téléporte sur vous.'):SetIcon('magnet'):on('buttonPress', function()
            crewAction(crew.id, 'bringMembers', nil, nil, function(count)
                GAME.Notification(('%d membre(s) téléporté(s).'):format(count or 0))
            end)
        end)

        crewDetailMenu:AddButton('~r~Dissoudre le groupe'):SetIcon('trash-2'):on('buttonPress', function()
            ui.Confirm({
                title = 'Dissoudre le groupe',
                description = ('Supprimer définitivement %s et retirer ses %d membre(s) ?'):format(crew.name, crew.members),
                confirmLabel = i18nU('delete'),
            }, function(confirmed)
                if confirmed then
                    crewAction(crew.id, 'delete', nil, nil, function()
                        GAME.Notification(('Groupe %s dissous.'):format(crew.name))
                        crewDetailMenu:SwitchTo(crewsListMenu)
                    end)
                end
            end)
        end)

        crewDetailMenu:AddSeparator(('Membres (%d)'):format(#members))

        for _, member in ipairs(members) do
            crewDetailMenu:AddButton(member.name):SetIcon(member.serverId and 'user-check' or 'user'):SetRightText(member.grade):on('buttonPress', function()
                openMemberMenu(crew.id, member, grades)
            end)
        end

        if not crewDetailMenu:IsVisible() then
            crewsListMenu:SwitchTo(crewDetailMenu)
        end
    end, crewId)
end

local function openCrewsList()
    m:EmitServerCb('staffListCrews', function(err, list)
        if err then
            GAME.Notification(m.GetErrorMessage(err))
            return
        end

        crewsListMenu:Reset(true)

        if #list == 0 then
            crewsListMenu:AddButton('Aucun groupe.'):SetIcon('info')
        end

        for _, crew in ipairs(list) do
            crewsListMenu:AddButton(crew.name .. (crew.isPrincipal and ' ⭐' or ''), crew.orgLabel and ('%s · niveau %d'):format(crew.orgLabel, crew.level) or ('Indépendant · niveau %d'):format(crew.level))
                :SetIcon(crew.independent and 'user' or 'shield')
                :SetRightText(('%s · %d/%d'):format(crew.faction, crew.members, crew.capacity))
                :on('buttonPress', function()
                    openCrewDetail(crew.id)
                end)
        end

        if not crewsListMenu:IsVisible() then
            mainMenu:SwitchTo(crewsListMenu)
        end
    end)
end

local function addStaffGroupsButtons()
    crewsListMenu = SEED.Classes.xMenu('illegal_staff_crews', 'Groupes', 'Tous les groupes illégaux')
    crewsListMenu:SetSearchable(true, 'Rechercher un groupe')
    crewDetailMenu = SEED.Classes.xMenu('illegal_staff_crew', 'Groupe', 'Gestion du groupe')
    crewMemberMenu = SEED.Classes.xMenu('illegal_staff_crew_member', 'Membre', 'Actions')
    crewGradesMenu = SEED.Classes.xMenu('illegal_staff_crew_grades', 'Grade', 'Choisissez un grade')

    mainMenu:AddButton('Liste des groupes', 'Gérer les membres, grades, niveau, coffre... de chaque groupe.'):SetRightText('➤'):SetIcon('list'):on('buttonPress', openCrewsList)

end
local function setupMenu()
    mainMenu = SEED.Classes.xMenu("illegal_management", i18n("illegal_core_admin_title"), i18n("illegal_core_admin_subtitle"))

    if not USE_SIMPLE_CREWS then
        addHqBlipsCheckbox(mainMenu)
    end

    if not USE_SIMPLE_CREWS then
        addStaffGroupsButtons()
    end

    if not USE_SIMPLE_CREWS then
        local kindMenu = SEED.Classes.xMenu('illegal_staff_create', 'Créer un groupe', 'Quel type de groupe ?')
        local pendingName = nil

        local function createAs(kind, kindLabel)
            local bossId = tonumber(askText('ID du joueur Boss', 6))

            if not bossId then
                GAME.Notification('~r~ID de joueur invalide.')
                return
            end

            m:EmitServerCb('staffCreateCrew', function(err, message)
                if err then
                    GAME.Notification(message or m.GetErrorMessage(err))
                    return
                end

                GAME.Notification(('%s ~g~%s~s~ créé.'):format(kindLabel, pendingName))
                kindMenu:SwitchTo(mainMenu)
            end, kind, pendingName, bossId)
        end

        mainMenu:AddButton('Créer un groupe', 'Nom, type (gang, cartel, organisation, indépendant) et Boss.'):SetRightText('➤'):SetIcon('user-plus'):on('buttonPress', function()
            local ok, name = m.ShowCrewNameInput()

            if not ok then
                if name then
                    GAME.Notification(name)
                end
                return
            end

            pendingName = name
            kindMenu:Reset()
            kindMenu:AddButton(('Nom : %s'):format(name)):SetIcon('tag')
            kindMenu:AddSeparator('Type')

            for _, faction in ipairs(m:CFG().Factions or {}) do
                kindMenu:AddButton(faction.label):SetIcon('shield'):on('buttonPress', function()
                    createAs(faction.id, faction.label)
                end)
            end

            kindMenu:AddButton('Indépendant'):SetIcon('user'):on('buttonPress', function()
                createAs('independent', 'Groupe indépendant')
            end)

            mainMenu:SwitchTo(kindMenu)
        end)
    end
    if drugsMod then
        local recipeMenu <const> = SEED.Classes.xMenu("illegal_meth_recipe", i18n("illegal_core_admin_title"), i18n("illegal_core_admin_meth_recipe_title"))

        mainMenu:AddButton(i18n("illegal_core_admin_meth_recipe")):SetRightText("➤"):SetIcon("flask-conical"):on("buttonPress", function()
            drugsMod:EmitServerCb('meth:getPerfectRecipe', function(err, perfectRecipe)
                if err then
                    if err == 0x7 then
                        GAME.Notification(i18nU('no_access_functionality'))
                    end

                    return
                end

                recipeMenu:Reset()

                recipeMenu:AddButton(i18n("illegal_core_admin_meth_fridge_temp")):SetIcon("thermometer-snowflake"):SetRightText(("%d °C"):format(perfectRecipe.fridgeTemp))
                recipeMenu:AddButton(i18n("illegal_core_admin_meth_fridge_time")):SetIcon("timer"):SetRightText(SEED.SecondsToLocalizedString(perfectRecipe.fridgeTime / 1000, 2, true))
                recipeMenu:AddButton(i18n("illegal_core_admin_meth_simmering_time")):SetIcon("flame"):SetRightText(SEED.SecondsToLocalizedString(perfectRecipe.simmeringTime / 1000, 2, true))

                local ingredients = perfectRecipe.ingredients
                local eIngredients = drugsMod.MethIngredients

                recipeMenu:AddButton(i18n("illegal_core_admin_meth_methylamine")):SetIcon("droplet"):SetRightText(("%.2f L"):format(ingredients[tostring(eIngredients.METHYLAMINE)]))
                recipeMenu:AddButton(i18n("illegal_core_admin_meth_red_phosphorus")):SetIcon("droplet"):SetRightText(("%.2f L"):format(ingredients[tostring(eIngredients.RED_PHOSPHORUS)]))
                recipeMenu:AddButton(i18n("illegal_core_admin_meth_solvent")):SetIcon("droplet"):SetRightText(("%.2f L"):format(ingredients[tostring(eIngredients.SOLVENT)]))

                mainMenu:SwitchTo(recipeMenu)
            end)
        end)
    end
end

m:OnStart(function()
    setupMenu()
end)

if not USE_SIMPLE_CREWS then
    m:OnNet("confirmOrgDelete", function(orgLabel, crewCount)
        ui.Confirm({
            title = i18n("illegal_core_admin_delete_confirm_title"),
            description = i18n("illegal_core_admin_delete_confirm_description", orgLabel, crewCount),
            confirmLabel = i18nU("delete"),
        }, function(confirmed)
            m:EmitServerCb('confirmOrgDelete', function(errorCode)
                if errorCode then
                    GAME.Notification(m.GetErrorMessage(errorCode))
                end
            end, confirmed)
        end)
    end)
end

adminMod:OnStarted(function()
    adminMod.adminServerManagementMenu:AddButton(i18n("illegal_core_admin_title")):SetRightText("➤"):SetIcon('crosshair'):on("buttonPress", function()
        adminMod.adminServerManagementMenu:SwitchTo(mainMenu)
    end)
end)
