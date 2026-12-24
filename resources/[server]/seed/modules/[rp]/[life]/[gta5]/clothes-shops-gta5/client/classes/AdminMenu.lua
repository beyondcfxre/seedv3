local m = iAm('clothes-shops-gta5')

local adminMod = Modules.Get('admin')

if not adminMod then
    return
end

local listMenu, shopMenu, createMenu, deleteMenu = nil, nil, nil, nil
local brands = {}
local createBrandIndex = 1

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

local function brandLabels()
    local labels = {}

    for i = 1, #brands do
        labels[i] = brands[i].label
    end

    return labels
end

local function brandIndexOf(value)
    for i = 1, #brands do
        if brands[i].value == value then
            return i
        end
    end

    return 1
end

local function distanceTo(coords)
    if not coords then
        return nil
    end

    return #(GetEntityCoords(CPlayer().Ped) - vector3(coords.x, coords.y, coords.z))
end

local refreshList, openShop

local function update(shop, field, value, successText)
    m:EmitServerCb('admin:update', function(err, entry)
        if notifyResult(err, successText) and entry then
            openShop(entry)
        end
    end, shop.id, field, value)
end

openShop = function(shop)
    shopMenu:Reset(true)

    local distance = distanceTo(shop.coords)

    shopMenu:AddButton('Se téléporter', distance and ('À %d m'):format(math.floor(distance)) or nil):SetIcon('map-pin'):on('buttonPress', function()
        local target = shop.coords or shop.npcCoords

        if not target then
            return
        end

        local ped = CPlayer().Ped
        SetEntityCoords(ped, target.x, target.y, target.z, false, false, false, false)
    end)

    shopMenu:AddButton('Nom', 'Appuie pour renommer'):SetRightText(shop.label or '?'):SetIcon('pencil'):on('buttonPress', function()
        local name = askText('Nom du magasin')

        if name and name ~= '' then
            update(shop, 'label', name, ('Magasin renommé en ~g~%s'):format(name))
        end
    end)

    shopMenu:AddList('Marque', brandLabels(), 'Change la marque puis appuie pour valider (catalogue, blip, vendeur)', brandIndexOf(shop.brand)):SetIcon('tag'):on('buttonPress', function(listIndex)
        local brand = brands[listIndex]

        if brand and brand.value ~= shop.brand then
            update(shop, 'brand', brand.value, ('Marque : ~g~%s'):format(brand.label))
        end
    end)

    shopMenu:AddButton('Centre de la zone ici', 'Place le centre de la zone d\'achat là où tu es'):SetIcon('crosshair'):on('buttonPress', function()
        update(shop, 'coords', myPosition(), 'Centre de la zone déplacé')
    end)

    shopMenu:AddButton('Rayon de la zone', 'Distance au centre dans laquelle E ouvre le magasin'):SetRightText(('%.1f m'):format(shop.radius or 3.0)):SetIcon('circle'):on('buttonPress', function()
        local value = tonumber(askText('Rayon en mètres (ex : 8)', { type = 'number', maxCharacters = 5 }))

        if value then
            update(shop, 'radius', value, ('Rayon : ~g~%.1f m'):format(value))
        end
    end)

    shopMenu:AddCheckbox('Zone = rayon seulement', shop.forceRadius == true):SetDescription('Coché : seul le rayon compte. Décoché : tout l\'intérieur du magasin compte (le rayon sert en extérieur).'):SetIcon('scan'):on('checkboxChange', function(checked)
        update(shop, 'forceRadius', checked == true, checked and 'Zone : rayon seulement' or 'Zone : tout l\'intérieur')
    end)

    shopMenu:AddButton('Vendeur ici', 'Place le vendeur là où tu es, tourné comme toi'):SetIcon('user'):on('buttonPress', function()
        update(shop, 'npcCoords', myPosition(), 'Vendeur déplacé')
    end)

    shopMenu:AddButton('Modèle du vendeur', 'Nom du modèle GTA (ex : s_f_y_shop_mid)'):SetIcon('shirt'):on('buttonPress', function()
        local model = askText('Modèle du vendeur', { type = 'text', maxCharacters = 48 })

        if model and model ~= '' then
            update(shop, 'npcModel', model, ('Vendeur : ~g~%s'):format(model))
        end
    end)

    shopMenu:AddCheckbox('Blip sur la carte', shop.hasBlip == true):SetIcon('map'):on('checkboxChange', function(checked)
        update(shop, 'blip', checked == true, checked and 'Blip affiché' or 'Blip retiré')
    end)

    shopMenu:AddCheckbox('Magasin désactivé', shop.disabled == true):SetDescription('Un magasin désactivé disparaît du jeu (vendeur, blip, zone)'):SetIcon('power'):on('checkboxChange', function(checked)
        update(shop, 'disabled', checked == true, checked and 'Magasin désactivé' or 'Magasin activé')
    end)

    shopMenu:AddButton('~r~Supprimer le magasin'):SetIcon('trash-2'):on('buttonPress', function()
        deleteMenu:Reset()
        deleteMenu:AddButton(('Supprimer définitivement « %s » ?'):format(shop.label or '?')):SetIcon('triangle-alert')
        deleteMenu:AddButton('~r~Oui, supprimer'):SetIcon('check'):on('buttonPress', function()
            m:EmitServerCb('admin:delete', function(err)
                if notifyResult(err, ('Magasin ~r~%s~s~ supprimé'):format(shop.label or '?')) then
                    deleteMenu:SwitchTo(listMenu)
                    refreshList()
                end
            end, shop.id)
        end)
        deleteMenu:AddButton('Non, annuler'):SetIcon('x'):on('buttonPress', function()
            deleteMenu:SwitchTo(shopMenu)
        end)
        deleteMenu:Refresh()
        shopMenu:SwitchTo(deleteMenu)
    end)

    shopMenu:Refresh()
end

local function openCreateMenu()
    createMenu:Reset()

    createMenu:AddList('Marque', brandLabels(), 'Le catalogue, le blip et le vendeur du magasin', createBrandIndex):SetIcon('tag'):on('listChange', function(listIndex)
        createBrandIndex = listIndex
    end)

    createMenu:AddButton('~g~Créer le magasin ici', 'Zone (8 m) et vendeur placés là où tu es : déplace le vendeur ensuite'):SetIcon('check'):on('buttonPress', function()
        local brand = brands[createBrandIndex]

        if not brand then
            return
        end

        m:EmitServerCb('admin:create', function(err, entry)
            if not notifyResult(err, ('Magasin ~g~%s~s~ créé'):format(brand.label)) then
                return
            end

            refreshList()

            if entry then
                openShop(entry)
                createMenu:SwitchTo(shopMenu)
            end
        end, brand.value, myPosition())
    end)

    createMenu:Refresh()
end

refreshList = function()
    m:EmitServerCb('admin:list', function(err, shops, brandList)
        if not notifyResult(err) then
            return
        end

        brands = brandList or brands
        shops = shops or {}

        table.sort(shops, function(a, b)
            return (distanceTo(a.coords) or math.huge) < (distanceTo(b.coords) or math.huge)
        end)

        listMenu:Reset(true)

        listMenu:AddButton('~g~Créer un magasin ici'):SetRightText('➤'):SetIcon('plus'):SetPinned(true):on('buttonPress', function()
            openCreateMenu()
            listMenu:SwitchTo(createMenu)
        end)

        if #shops == 0 then
            listMenu:AddButton('Aucun magasin'):SetIcon('inbox')
        end

        for i = 1, #shops do
            local shop = shops[i]
            local distance = distanceTo(shop.coords)
            local description = ('%s - %s'):format(shop.brandLabel or '?', distance and ('%d m'):format(math.floor(distance)) or '?')

            listMenu:AddButton((shop.disabled and '~c~' or '') .. (shop.label or '?'), description):SetRightText('➤'):SetIcon('shirt'):on('buttonPress', function()
                openShop(shop)
                listMenu:SwitchTo(shopMenu)
            end)
        end

        listMenu:Refresh()
    end)
end

adminMod:On('adminMenuCreated', function()
    listMenu = SEED.Classes.xMenu('admin_clothes_shops_menu', 'Magasins de vêtements', 'Du plus proche au plus loin')
    listMenu:SetSearchable(true, 'Rechercher un magasin')
    shopMenu = SEED.Classes.xMenu('admin_clothes_shop_menu', 'Magasin de vêtements', 'Réglages')
    createMenu = SEED.Classes.xMenu('admin_clothes_shop_create_menu', 'Créer un magasin', 'Nouveau magasin')
    deleteMenu = SEED.Classes.xMenu('admin_clothes_shop_delete_menu', 'Confirmation', '')

    adminMod.adminServerManagementMenu:AddButton('Magasins de vêtements'):SetRightText('➤'):SetIcon('shirt'):on('buttonPress', function()
        adminMod.adminServerManagementMenu:SwitchTo(listMenu)
        refreshList()
    end)
end)
