local m = iAm('doors-gta5')

local listMenu, groupMenu, doorMenu, societyMenu, deleteMenu = nil, nil, nil, nil, nil
local currentGroup = nil

local function askText(title, options)
    local p = promise.new()
    local inputBox = SEED.Classes.InputBox(title, options or { type = 'text', maxCharacters = 64 })

    inputBox:on('confirmed', function(result)
        inputBox:Close()
        p:resolve(result)
    end)

    inputBox:on('cancelled', function()
        p:resolve(nil)
    end)

    return Citizen.Await(p)
end

local function notifyResult(err, successText)
    if err then
        GAME.Notification(('~r~%s'):format(tostring(err)))
        return false
    end

    if successText then
        GAME.Notification(successText)
    end

    return true
end

local function myPosition()
    local ped = CPlayer().Ped
    local coords = GetEntityCoords(ped)

    return { x = coords.x, y = coords.y, z = coords.z, w = GetEntityHeading(ped) }
end

local function distanceTo(coords)
    if not coords then
        return nil
    end

    return #(GetEntityCoords(CPlayer().Ped) - vector3(coords.x, coords.y, coords.z))
end

local function aimedObject()
    local camCoords = GetGameplayCamCoord()
    local rot = GetGameplayCamRot(2)
    local rx, rz = math.rad(rot.x), math.rad(rot.z)
    local direction = vector3(-math.sin(rz) * math.abs(math.cos(rx)), math.cos(rz) * math.abs(math.cos(rx)), math.sin(rx))
    local dest = camCoords + direction * 10.0

    local ray = StartExpensiveSynchronousShapeTestLosProbe(camCoords.x, camCoords.y, camCoords.z, dest.x, dest.y, dest.z, 16, CPlayer().Ped, 0)
    local _, hit, _, _, entity = GetShapeTestResult(ray)

    if hit ~= 1 or entity == 0 or GetEntityType(entity) ~= 3 then
        return nil
    end

    local coords = GetEntityCoords(entity)

    SetEntityDrawOutline(entity, true)
    SetTimeout(2000, function()
        if DoesEntityExist(entity) then
            SetEntityDrawOutline(entity, false)
        end
    end)

    return { model = GetEntityModel(entity), coords = { x = coords.x, y = coords.y, z = coords.z } }
end

local function doorTypes()
    local CFG = m:CFG()
    local labels, values = {}, {}

    for doorType = 0, m.DoorTypesNUM - 1 do
        local info = CFG.DoorTypesInfo[doorType]

        if info then
            labels[#labels + 1] = info.name
            values[#values + 1] = doorType
        end
    end

    return labels, values
end

local refreshList, openGroup, openDoor

local function updateGroup(field, value, successText)
    m:EmitServerCb('doors:admin:update', function(err, updated)
        if notifyResult(err, successText) and updated then
            openGroup(updated)
        end
    end, currentGroup.id, field, value)
end

local function updateDoor(door, field, value, successText, backToGroup)
    m:EmitServerCb('doors:admin:updateDoor', function(err, updated)
        if not notifyResult(err, successText) or not updated then
            return
        end

        currentGroup = updated

        if backToGroup then
            openGroup(updated)
            doorMenu:SwitchTo(groupMenu)
        elseif updated.doors[door.idx] then
            openDoor(updated.doors[door.idx])
        end
    end, currentGroup.id, door.idx, field, value)
end

openDoor = function(door)
    doorMenu:Reset(true)

    local labels, values = doorTypes()
    local typeIndex = 1

    for i = 1, #values do
        if values[i] == door.type then
            typeIndex = i
        end
    end

    local stateText = door.broken and '~o~enfoncée' or (door.locked and '~r~fermée' or '~g~ouverte')

    doorMenu:AddButton('Ouvrir / fermer maintenant', door.broken and 'La remet en place' or nil):SetRightText(stateText):SetIcon('key'):on('buttonPress', function()
        updateDoor(door, 'toggle', true)
    end)

    doorMenu:AddButton('Se téléporter'):SetIcon('map-pin'):on('buttonPress', function()
        if door.coords then
            SetEntityCoords(CPlayer().Ped, door.coords.x, door.coords.y, door.coords.z - 0.9, false, false, false, false)
        end
    end)

    doorMenu:AddList('Type', labels, 'Change puis appuie pour valider', typeIndex):SetIcon('door-open'):on('buttonPress', function(listIndex)
        if values[listIndex] ~= door.type then
            updateDoor(door, 'type', values[listIndex], ('Type : ~g~%s'):format(labels[listIndex]))
        end
    end)

    doorMenu:AddCheckbox('Fermée au démarrage', door.defaultLocked):SetDescription('État de la porte à chaque redémarrage'):SetIcon('lock'):on('checkboxChange', function(checked)
        updateDoor(door, 'defaultLocked', checked == true)
    end)

    doorMenu:AddCheckbox('Se referme toute seule', door.autoLock):SetDescription('Reverrouillée dès qu\'elle est refermée'):SetIcon('timer'):on('checkboxChange', function(checked)
        updateDoor(door, 'autoLock', checked == true)
    end)

    if door.hasSecondary then
        doorMenu:AddButton('Retirer le 2e battant'):SetIcon('columns-2'):on('buttonPress', function()
            updateDoor(door, 'secondary', false, '2e battant retiré')
        end)
    else
        doorMenu:AddButton('2e battant : celui que je regarde', 'Pour une porte double : vise l\'autre battant'):SetIcon('columns-2'):on('buttonPress', function()
            local object = aimedObject()

            if not object then
                return GAME.Notification('~r~Aucun objet visé : regarde le battant de près')
            end

            updateDoor(door, 'secondary', object, '2e battant ajouté')
        end)
    end

    doorMenu:AddButton('Code du digicode', 'Vide : pas de digicode (1 à 6 chiffres)'):SetRightText(door.keypad or 'aucun'):SetIcon('hash'):on('buttonPress', function()
        local code = askText('Code (vide pour retirer)', { type = 'text', maxCharacters = 6 })

        if code ~= nil then
            updateDoor(door, 'keypad', code, code == '' and 'Digicode retiré' or ('Code : ~g~%s'):format(code))
        end
    end)

    if door.keypad then
        doorMenu:AddButton('Digicode ici', 'Où l\'on tape le code (sinon, à la porte)'):SetRightText(door.hasKeypadPosition and 'placé' or 'à la porte'):SetIcon('map-pin'):on('buttonPress', function()
            local position = myPosition()
            local forward = GetEntityForwardVector(CPlayer().Ped)
            position.x, position.y, position.z = position.x + forward.x * 0.6, position.y + forward.y * 0.6, position.z + 0.2
            updateDoor(door, 'keypadPosition', position, 'Digicode placé')
        end)
    end

    doorMenu:AddCheckbox('Incassable (bélier)', door.unbreakable):SetIcon('shield'):on('checkboxChange', function(checked)
        updateDoor(door, 'unbreakable', checked == true)
    end)

    doorMenu:AddButton('~r~Retirer cette porte du groupe'):SetIcon('trash-2'):on('buttonPress', function()
        updateDoor(door, 'remove', true, 'Porte retirée', true)
    end)

    doorMenu:Refresh()
end

local function openSocieties()
    societyMenu:Reset()
    societyMenu:AddButton('Chargement…'):SetIcon('loader')
    societyMenu:Refresh()

    m:EmitServerCb('doors:admin:societies', function(err, societies)
        if not notifyResult(err) then
            return
        end

        societyMenu:Reset()

        for _, society in ipairs(societies or {}) do
            societyMenu:AddButton(society.name):SetIcon('building-2'):on('buttonPress', function()
                updateGroup('addSociety', society.id, ('~g~%s~s~ a les clés'):format(society.name))
                societyMenu:SwitchTo(groupMenu)
            end)
        end

        if #(societies or {}) == 0 then
            societyMenu:AddButton('Aucune société'):SetIcon('inbox')
        end

        societyMenu:Refresh()
    end)
end

openGroup = function(group)
    currentGroup = group
    groupMenu:Reset(true)

    local typesInfo = m:CFG().DoorTypesInfo

    groupMenu:AddButton('~g~Ajouter la porte que je regarde', 'Vise la porte (10 m), elle est fermée au démarrage par défaut'):SetIcon('plus'):on('buttonPress', function()
        local object = aimedObject()

        if not object then
            return GAME.Notification('~r~Aucun objet visé : regarde la porte de près')
        end

        updateGroup('addDoor', object, 'Porte ajoutée')
    end)

    for _, door in ipairs(group.doors) do
        local state = door.broken and '~o~enfoncée' or (door.locked and '~r~fermée' or '~g~ouverte')
        local description = ('%s%s%s'):format((typesInfo[door.type] or typesInfo[0]).name, door.hasSecondary and ' double' or '', door.keypad and (' - code ' .. door.keypad) or '')

        groupMenu:AddButton(('Porte %d'):format(door.idx), description):SetRightText(state):SetIcon('door-closed'):on('buttonPress', function()
            openDoor(door)
            groupMenu:SwitchTo(doorMenu)
        end)
    end

    groupMenu:AddButton('Nom', 'Appuie pour renommer'):SetRightText(group.label):SetIcon('pencil'):on('buttonPress', function()
        local name = askText('Nom du groupe')

        if name and name ~= '' then
            updateGroup('label', name, ('Renommé en ~g~%s'):format(name))
        end
    end)

    groupMenu:AddButton('Se téléporter'):SetIcon('map-pin'):on('buttonPress', function()
        if group.coords then
            SetEntityCoords(CPlayer().Ped, group.coords.x, group.coords.y, group.coords.z, false, false, false, false)
        end
    end)

    groupMenu:AddButton('Centre ici', 'Le point d\'où les portes sont surveillées : au milieu d\'elles'):SetIcon('crosshair'):on('buttonPress', function()
        updateGroup('coords', myPosition(), 'Centre déplacé')
    end)

    groupMenu:AddButton('Donner les clés à une société', #group.societies == 0 and 'Aucune : tout le monde peut ouvrir' or nil):SetRightText('➤'):SetIcon('key'):on('buttonPress', function()
        openSocieties()
        groupMenu:SwitchTo(societyMenu)
    end)

    for _, society in ipairs(group.societies) do
        groupMenu:AddButton(('  Clés : %s'):format(society.name), 'Appuie pour lui retirer les clés'):SetIcon('x'):on('buttonPress', function()
            updateGroup('removeSociety', society.id, ('Clés retirées à ~r~%s'):format(society.name))
        end)
    end

    groupMenu:AddButton('~r~Supprimer le groupe'):SetIcon('trash-2'):on('buttonPress', function()
        deleteMenu:Reset()
        deleteMenu:AddButton(('Supprimer « %s » et ses %d porte(s) ?'):format(group.label, #group.doors)):SetIcon('triangle-alert')
        deleteMenu:AddButton('~r~Oui, supprimer'):SetIcon('check'):on('buttonPress', function()
            m:EmitServerCb('doors:admin:delete', function(err)
                if notifyResult(err, ('~r~%s~s~ supprimé'):format(group.label)) then
                    deleteMenu:SwitchTo(listMenu)
                    refreshList()
                end
            end, group.id)
        end)
        deleteMenu:AddButton('Non, annuler'):SetIcon('x'):on('buttonPress', function()
            deleteMenu:SwitchTo(groupMenu)
        end)
        deleteMenu:Refresh()
        groupMenu:SwitchTo(deleteMenu)
    end)

    groupMenu:Refresh()
end

refreshList = function()
    m:EmitServerCb('doors:admin:list', function(err, groups)
        if not notifyResult(err) then
            return
        end

        groups = groups or {}

        table.sort(groups, function(a, b)
            return (distanceTo(a.coords) or math.huge) < (distanceTo(b.coords) or math.huge)
        end)

        listMenu:Reset(true)

        listMenu:AddButton('~g~Créer un groupe de portes ici', 'Puis ajoute les portes en les regardant'):SetRightText('➤'):SetIcon('plus'):SetPinned(true):on('buttonPress', function()
            local label = askText('Nom du groupe (ex : Commissariat)')

            if not label or label == '' then
                return
            end

            m:EmitServerCb('doors:admin:create', function(createErr, group)
                if notifyResult(createErr, ('~g~%s~s~ créé'):format(label)) and group then
                    refreshList()
                    openGroup(group)
                    listMenu:SwitchTo(groupMenu)
                end
            end, myPosition(), label)
        end)

        if #groups == 0 then
            listMenu:AddButton('Aucun groupe de portes'):SetIcon('inbox')
        end

        for _, group in ipairs(groups) do
            local distance = distanceTo(group.coords)
            local description = ('%d porte(s) - %s'):format(#group.doors, distance and ('%d m'):format(math.floor(distance)) or '?')

            listMenu:AddButton((group.disabled and '~c~' or '') .. group.label, description):SetRightText('➤'):SetIcon('door-closed'):on('buttonPress', function()
                openGroup(group)
                listMenu:SwitchTo(groupMenu)
            end)
        end

        listMenu:Refresh()
    end)
end

local function createMenus(adminMod)
    if listMenu then
        return
    end

    listMenu = SEED.Classes.xMenu('admin_doors_menu', 'Portes', 'Du plus proche au plus loin')
    listMenu:SetSearchable(true, 'Rechercher')
    groupMenu = SEED.Classes.xMenu('admin_doors_group_menu', 'Groupe de portes', 'Portes, clés, réglages')
    doorMenu = SEED.Classes.xMenu('admin_doors_door_menu', 'Porte', 'Réglages')
    societyMenu = SEED.Classes.xMenu('admin_doors_society_menu', 'Sociétés', 'Qui aura les clés')
    societyMenu:SetSearchable(true, 'Rechercher une société')
    deleteMenu = SEED.Classes.xMenu('admin_doors_delete_menu', 'Confirmation', '')

    adminMod.adminServerManagementMenu:AddButton('Portes'):SetRightText('➤'):SetIcon('door-closed'):on('buttonPress', function()
        adminMod.adminServerManagementMenu:SwitchTo(listMenu)
        refreshList()
    end)
end

CreateThread(function()
    local adminMod = Modules.Get('admin')
    local deadline = GetGameTimer() + 30000

    while not adminMod and GetGameTimer() < deadline do
        Wait(500)
        adminMod = Modules.Get('admin')
    end

    if not adminMod then
        return
    end

    adminMod:On('adminMenuCreated', function()
        createMenus(adminMod)
    end)

    if adminMod.adminServerManagementMenu then
        createMenus(adminMod)
    end
end)
