local m = iAm('garages-gta5')

local listMenu, entryMenu, createMenu, deleteMenu = nil, nil, nil, nil

local KIND_LABELS <const> = { garages = 'Garage', impounds = 'Fourrière' }
local TYPE_LABELS <const> = { 'Voitures', 'Bateaux', 'Aérien' }
local createKind, createType = 'garages', 1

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

local refreshList, openEntry

local function update(entry, field, value, successText)
    m:EmitServerCb('admin:update', function(err, updated)
        if notifyResult(err, successText) and updated then
            openEntry(updated)
        end
    end, entry.id, field, value)
end

openEntry = function(entry)
    entryMenu:Reset(true)

    local isGarage = entry.kind == 'garages'
    local distance = distanceTo(entry.npcCoords)

    entryMenu:AddButton('Se téléporter', distance and ('À %d m'):format(math.floor(distance)) or nil):SetIcon('map-pin'):on('buttonPress', function()
        local target = entry.npcCoords or entry.outCoords[1]

        if target then
            SetEntityCoords(CPlayer().Ped, target.x, target.y, target.z + 1.0, false, false, false, false)
        end
    end)

    entryMenu:AddButton('Nom', 'Appuie pour renommer'):SetRightText(entry.label or '?'):SetIcon('pencil'):on('buttonPress', function()
        local name = askText('Nom')

        if name and name ~= '' then
            update(entry, 'label', name, ('Renommé en ~g~%s'):format(name))
        end
    end)

    entryMenu:AddList('Véhicules', TYPE_LABELS, 'Change puis appuie pour valider', entry.type or 1):SetIcon('car'):on('buttonPress', function(listIndex)
        if listIndex ~= entry.type then
            update(entry, 'type', listIndex, ('Type : ~g~%s'):format(TYPE_LABELS[listIndex]))
        end
    end)

    if isGarage and entry.type == 3 then
        entryMenu:AddCheckbox('Hélicoptères seulement', entry.onlyHelicopter == true):SetIcon('plane'):on('checkboxChange', function(checked)
            update(entry, 'onlyHelicopter', checked == true)
        end)
    end

    entryMenu:AddCheckbox('Cayo Perico', entry.isCayo == true):SetDescription('Ne montre que les véhicules de Cayo Perico'):SetIcon('palmtree'):on('checkboxChange', function(checked)
        update(entry, 'isCayo', checked == true)
    end)

    entryMenu:AddButton('PNJ ici', 'Place le PNJ là où tu es, tourné comme toi'):SetIcon('user'):on('buttonPress', function()
        update(entry, 'npcCoords', myPosition(), 'PNJ déplacé')
    end)

    entryMenu:AddButton('Modèle du PNJ', 'Nom du modèle GTA (ex : s_m_y_valet_01)'):SetIcon('shirt'):on('buttonPress', function()
        local model = askText('Modèle du PNJ', { type = 'text', maxCharacters = 48 })

        if model and model ~= '' then
            update(entry, 'npcModel', model, ('PNJ : ~g~%s'):format(model))
        end
    end)

    entryMenu:AddButton('Ajouter une sortie ici', 'Les véhicules apparaissent là où tu es, dans ton sens'):SetRightText(('%d point(s)'):format(#entry.outCoords)):SetIcon('log-out'):on('buttonPress', function()
        update(entry, 'addOut', myPosition(), 'Point de sortie ajouté')
    end)

    entryMenu:AddButton('Effacer les sorties', 'Retire tous les points de sortie (ajoutes-en ensuite)'):SetIcon('eraser'):on('buttonPress', function()
        update(entry, 'clearOuts', true, 'Points de sortie effacés')
    end)

    if isGarage then
        entryMenu:AddButton('Parking ici', 'Carré autour de toi : on y entre en voiture pour la ranger'):SetRightText(entry.parkingPoints > 0 and 'défini' or '~r~aucun'):SetIcon('square'):on('buttonPress', function()
            local size = tonumber(askText('Demi-côté du carré en mètres (ex : 8)', { type = 'number', maxCharacters = 3 }))

            if size then
                local position = myPosition()
                position.size = size
                update(entry, 'parking', position, ('Parking : ~g~%d x %d m'):format(size * 2, size * 2))
            end
        end)

        entryMenu:AddButton('Aperçu du véhicule ici', 'Où le véhicule choisi est montré dans le menu du garage'):SetIcon('eye'):on('buttonPress', function()
            update(entry, 'previewCoords', myPosition(), 'Aperçu déplacé')
        end)
    end

    entryMenu:AddCheckbox('Blip sur la carte', entry.hasBlip == true):SetIcon('map'):on('checkboxChange', function(checked)
        update(entry, 'blip', checked == true, checked and 'Blip affiché' or 'Blip retiré')
    end)

    entryMenu:AddCheckbox('Désactivé', entry.disabled == true):SetDescription('Disparaît du jeu (PNJ, blip, parking)'):SetIcon('power'):on('checkboxChange', function(checked)
        update(entry, 'disabled', checked == true, checked and 'Désactivé' or 'Activé')
    end)

    entryMenu:AddButton('~r~Supprimer'):SetIcon('trash-2'):on('buttonPress', function()
        deleteMenu:Reset()
        deleteMenu:AddButton(('Supprimer définitivement « %s » ?'):format(entry.label or '?')):SetIcon('triangle-alert')
        deleteMenu:AddButton('~r~Oui, supprimer'):SetIcon('check'):on('buttonPress', function()
            m:EmitServerCb('admin:delete', function(err)
                if notifyResult(err, ('~r~%s~s~ supprimé'):format(entry.label or '?')) then
                    deleteMenu:SwitchTo(listMenu)
                    refreshList()
                end
            end, entry.id)
        end)
        deleteMenu:AddButton('Non, annuler'):SetIcon('x'):on('buttonPress', function()
            deleteMenu:SwitchTo(entryMenu)
        end)
        deleteMenu:Refresh()
        entryMenu:SwitchTo(deleteMenu)
    end)

    entryMenu:Refresh()
end

local function openCreateMenu()
    createMenu:Reset()

    createMenu:AddList('Créer', { 'Garage public', 'Fourrière' }, nil, createKind == 'impounds' and 2 or 1):SetIcon('warehouse'):on('listChange', function(listIndex)
        createKind = listIndex == 2 and 'impounds' or 'garages'
    end)

    createMenu:AddList('Véhicules', TYPE_LABELS, nil, createType):SetIcon('car'):on('listChange', function(listIndex)
        createType = listIndex
    end)

    createMenu:AddButton('~g~Créer ici', 'Le PNJ là où tu es ; la sortie (et le parking) 6 m devant toi'):SetIcon('check'):on('buttonPress', function()
        m:EmitServerCb('admin:create', function(err, entry)
            if not notifyResult(err, ('~g~%s~s~ créé'):format(KIND_LABELS[createKind])) then
                return
            end

            refreshList()

            if entry then
                openEntry(entry)
                createMenu:SwitchTo(entryMenu)
            end
        end, createKind, createType, myPosition())
    end)

    createMenu:Refresh()
end

refreshList = function()
    m:EmitServerCb('admin:list', function(err, entries)
        if not notifyResult(err) then
            return
        end

        entries = entries or {}

        table.sort(entries, function(a, b)
            return (distanceTo(a.npcCoords) or math.huge) < (distanceTo(b.npcCoords) or math.huge)
        end)

        listMenu:Reset(true)

        listMenu:AddButton('~g~Créer un garage ou une fourrière ici'):SetRightText('➤'):SetIcon('plus'):SetPinned(true):on('buttonPress', function()
            openCreateMenu()
            listMenu:SwitchTo(createMenu)
        end)

        if #entries == 0 then
            listMenu:AddButton('Aucun garage'):SetIcon('inbox')
        end

        for i = 1, #entries do
            local entry = entries[i]
            local distance = distanceTo(entry.npcCoords)
            local description = ('%s - %s - %s'):format(KIND_LABELS[entry.kind] or '?', TYPE_LABELS[entry.type] or '?', distance and ('%d m'):format(math.floor(distance)) or '?')

            listMenu:AddButton((entry.disabled and '~c~' or '') .. (entry.label or '?'), description):SetRightText('➤'):SetIcon(entry.kind == 'impounds' and 'truck' or 'warehouse'):on('buttonPress', function()
                openEntry(entry)
                listMenu:SwitchTo(entryMenu)
            end)
        end

        listMenu:Refresh()
    end)
end

local function createMenus(adminMod)
    if listMenu then
        return
    end

    listMenu = SEED.Classes.xMenu('admin_garages_menu', 'Garages et fourrières', 'Du plus proche au plus loin')
    listMenu:SetSearchable(true, 'Rechercher')
    entryMenu = SEED.Classes.xMenu('admin_garage_menu', 'Garage', 'Réglages')
    createMenu = SEED.Classes.xMenu('admin_garage_create_menu', 'Créer', 'Nouveau garage ou fourrière')
    deleteMenu = SEED.Classes.xMenu('admin_garage_delete_menu', 'Confirmation', '')

    adminMod.adminServerManagementMenu:AddButton('Garages et fourrières'):SetRightText('➤'):SetIcon('warehouse'):on('buttonPress', function()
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
