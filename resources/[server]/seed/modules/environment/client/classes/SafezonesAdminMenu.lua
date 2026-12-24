local m = iAm('environment')

local listMenu, zoneMenu, deleteMenu = nil, nil, nil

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
    local coords = GetEntityCoords(CPlayer().Ped)
    return { x = coords.x, y = coords.y, z = coords.z }
end

local function distanceTo(coords)
    if not coords then
        return nil
    end

    return #(GetEntityCoords(CPlayer().Ped) - vector3(coords.x, coords.y, coords.z))
end

local shownZone = nil

local function showZone(zone)
    shownZone = zone

    CreateThread(function()
        while shownZone == zone and zoneMenu and zoneMenu:IsVisible() do
            local c = zone.coords

            if c then
                DrawMarker(1, c.x, c.y, c.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, zone.range * 2.0, zone.range * 2.0, 1.5, 60, 200, 90, 70, false, false, 2, false, nil, nil, false)
            end

            Wait(0)
        end
    end)
end

local refreshList, openZone

local function update(zone, field, value, successText)
    m:EmitServerCb('safezones:admin:update', function(err, updated)
        if notifyResult(err, successText) and updated then
            openZone(updated)
        end
    end, zone.id, field, value)
end

openZone = function(zone)
    zoneMenu:Reset(true)

    local distance = distanceTo(zone.coords)

    zoneMenu:AddButton('Se téléporter', distance and ('À %d m'):format(math.floor(distance)) or nil):SetIcon('map-pin'):on('buttonPress', function()
        if zone.coords then
            SetEntityCoords(CPlayer().Ped, zone.coords.x, zone.coords.y, zone.coords.z, false, false, false, false)
        end
    end)

    zoneMenu:AddButton('Nom', 'Appuie pour renommer'):SetRightText(zone.label or '?'):SetIcon('pencil'):on('buttonPress', function()
        local name = askText('Nom de la zone')

        if name and name ~= '' then
            update(zone, 'label', name, ('Zone renommée en ~g~%s'):format(name))
        end
    end)

    zoneMenu:AddButton('Centre ici', 'Place le centre de la zone là où tu es'):SetIcon('crosshair'):on('buttonPress', function()
        update(zone, 'coords', myPosition(), 'Centre déplacé')
    end)

    zoneMenu:AddButton('Rayon', 'Distance au centre protégée (le cercle vert au sol)'):SetRightText(('%d m'):format(math.floor(zone.range))):SetIcon('circle'):on('buttonPress', function()
        local value = tonumber(askText('Rayon en mètres (ex : 40)', { type = 'number', maxCharacters = 4 }))

        if value then
            update(zone, 'range', value, ('Rayon : ~g~%d m'):format(math.floor(value)))
        end
    end)

    zoneMenu:AddCheckbox('Zone active', zone.active == true):SetDescription('Décoché : la zone ne protège plus (elle reste dans la liste)'):SetIcon('power'):on('checkboxChange', function(checked)
        update(zone, 'active', checked == true, checked and 'Zone activée' or 'Zone désactivée')
    end)

    zoneMenu:AddButton('~r~Supprimer la zone'):SetIcon('trash-2'):on('buttonPress', function()
        deleteMenu:Reset()
        deleteMenu:AddButton(('Supprimer définitivement « %s » ?'):format(zone.label or '?')):SetIcon('triangle-alert')
        deleteMenu:AddButton('~r~Oui, supprimer'):SetIcon('check'):on('buttonPress', function()
            m:EmitServerCb('safezones:admin:delete', function(err)
                if notifyResult(err, ('Zone ~r~%s~s~ supprimée'):format(zone.label or '?')) then
                    deleteMenu:SwitchTo(listMenu)
                    refreshList()
                end
            end, zone.id)
        end)
        deleteMenu:AddButton('Non, annuler'):SetIcon('x'):on('buttonPress', function()
            deleteMenu:SwitchTo(zoneMenu)
        end)
        deleteMenu:Refresh()
        zoneMenu:SwitchTo(deleteMenu)
    end)

    zoneMenu:Refresh()
    showZone(zone)
end

refreshList = function()
    m:EmitServerCb('safezones:admin:list', function(err, zones)
        if not notifyResult(err) then
            return
        end

        zones = zones or {}

        table.sort(zones, function(a, b)
            return (distanceTo(a.coords) or math.huge) < (distanceTo(b.coords) or math.huge)
        end)

        listMenu:Reset(true)

        listMenu:AddButton('~g~Créer une zone safe ici', 'Centrée sur toi ; le rayon est demandé'):SetRightText('➤'):SetIcon('plus'):SetPinned(true):on('buttonPress', function()
            local range = tonumber(askText('Rayon en mètres (ex : 40)', { type = 'number', maxCharacters = 4 }))

            if not range then
                return
            end

            local label = askText('Nom de la zone (ex : Hôpital)') or ''

            m:EmitServerCb('safezones:admin:create', function(createErr, zone)
                if not notifyResult(createErr, 'Zone safe ~g~créée') then
                    return
                end

                refreshList()

                if zone then
                    openZone(zone)
                    listMenu:SwitchTo(zoneMenu)
                end
            end, myPosition(), range, label)
        end)

        if #zones == 0 then
            listMenu:AddButton('Aucune zone safe'):SetIcon('inbox')
        end

        for i = 1, #zones do
            local zone = zones[i]
            local distance = distanceTo(zone.coords)
            local description = ('Rayon %d m - %s'):format(math.floor(zone.range), distance and ('%d m'):format(math.floor(distance)) or '?')

            listMenu:AddButton(((zone.active and not zone.disabled) and '' or '~c~') .. (zone.label or '?'), description):SetRightText('➤'):SetIcon('shield'):on('buttonPress', function()
                openZone(zone)
                listMenu:SwitchTo(zoneMenu)
            end)
        end

        listMenu:Refresh()
    end)
end

local function createMenus(adminMod)
    if listMenu then
        return
    end

    listMenu = SEED.Classes.xMenu('admin_safezones_menu', 'Zones safe', 'Du plus proche au plus loin')
    listMenu:SetSearchable(true, 'Rechercher une zone')
    zoneMenu = SEED.Classes.xMenu('admin_safezone_menu', 'Zone safe', 'Réglages')
    deleteMenu = SEED.Classes.xMenu('admin_safezone_delete_menu', 'Confirmation', '')

    adminMod.adminServerManagementMenu:AddButton('Zones safe'):SetRightText('➤'):SetIcon('shield'):on('buttonPress', function()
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
