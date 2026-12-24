local m = Modules.Get('properties-gta5')

if not m then
    return
end

local T <const> = m.PropertyType or { HOUSE = 1, BUILDING = 2, APARTMENT = 3, FACILITY = 4, GARAGE = 5, LAB = 6 }

local FOLDER_LABEL <const> = 'Intérieurs par défaut'

local function v3(x, y, z) return { x = x, y = y, z = z } end
local function v4(x, y, z, w) return { x = x, y = y, z = z, w = w } end

local function room(def)
    return def
end

local function garage(def)
    def.floors = {
        {
            name = def.floorName or 'Garage',
            coords = def.foot,
            fromOutCoords = def.vehicle,
            toOutCoords = def.vehicle,
            exitZoneRadius = def.exitZoneRadius or 3.0,
        },
    }
    def.foot, def.vehicle, def.floorName, def.exitZoneRadius = nil, nil, nil, nil
    return def
end

local INTERIORS <const> = {
    room({
        interiorId = 'apt_low', label = 'Appartement bas de gamme', price = 80000, rentPrice = 350,
        eligibleTypes = { T.APARTMENT, T.HOUSE }, linkedToInterior = true,
        doorCoords = v4(266.08, -1007.40, -101.01, 0.0),
        stashCoords = v3(265.87, -999.43, -99.01), clothesCoords = v3(259.80, -1004.03, -99.01),
        manageCoords = v3(262.85, -1002.85, -99.01), stashCapacity = 150, maxPlants = 4,
    }),
    room({
        interiorId = 'apt_medium', label = 'Appartement moyen de gamme', price = 180000, rentPrice = 700,
        eligibleTypes = { T.APARTMENT, T.HOUSE }, linkedToInterior = true,
        doorCoords = v4(346.47, -1012.48, -99.20, 0.0),
        stashCoords = v3(351.93, -998.79, -99.20), clothesCoords = v3(350.25, -993.63, -99.20),
        manageCoords = v3(342.24, -1000.33, -99.20), stashCapacity = 250, maxPlants = 6,
    }),
    room({
        interiorId = 'apt_modern', label = 'Appartement moderne (Eclipse Towers)', price = 450000, rentPrice = 1500,
        eligibleTypes = { T.APARTMENT }, linkedToInterior = true,
        doorCoords = v4(-786.87, 315.76, 217.64, 270.0),
        stashCoords = v3(-796.08, 327.42, 217.04), clothesCoords = v3(-797.71, 328.13, 220.43),
        manageCoords = v3(-781.86, 338.34, 217.04), stashCapacity = 400, maxPlants = 8,
        ipls = { 'apa_v_mp_h_01_a' },
    }),
    room({
        interiorId = 'apt_high', label = 'Appartement haut de gamme (Del Perro Heights)', price = 650000, rentPrice = 2200,
        eligibleTypes = { T.APARTMENT }, linkedToInterior = true,
        doorCoords = v4(-1452.18, -540.36, 74.04, 35.0),
        stashCoords = v3(-1457.33, -529.60, 69.56), clothesCoords = v3(-1449.86, -549.03, 72.84),
        manageCoords = v3(-1466.73, -527.29, 73.44), stashCapacity = 450, maxPlants = 8,
    }),
    room({
        interiorId = 'apt_penthouse', label = 'Penthouse du Diamond Casino', price = 2500000, rentPrice = 8000,
        eligibleTypes = { T.APARTMENT, T.HOUSE }, linkedToInterior = true,
        doorCoords = v4(980.83, 56.51, 116.16, 60.0),
        stashCoords = v3(967.12, 76.35, 116.16), clothesCoords = v3(973.68, 71.13, 116.16),
        manageCoords = v3(975.43, 63.17, 116.16), stashCapacity = 800, maxPlants = 10,
        loader = 'DiamondPenthouse',
    }),

    room({
        interiorId = 'house_wild_oats', label = 'Villa - 3655 Wild Oats Drive', price = 1200000, rentPrice = 4000,
        eligibleTypes = { T.HOUSE }, linkedToInterior = true,
        doorCoords = v4(-174.29, 497.69, 137.67, 190.0),
        stashCoords = v3(-174.38, 487.62, 133.84), clothesCoords = v3(-167.48, 487.88, 133.84),
        manageCoords = v3(-167.78, 494.45, 137.65), stashCapacity = 600, maxPlants = 10,
    }),
    room({
        interiorId = 'house_north_conker_2044', label = 'Villa - 2044 North Conker Avenue', price = 1100000, rentPrice = 3800,
        eligibleTypes = { T.HOUSE }, linkedToInterior = true,
        doorCoords = v4(341.92, 437.76, 149.39, 110.0),
        stashCoords = v3(337.23, 436.82, 141.77), clothesCoords = v3(334.19, 428.55, 145.57),
        manageCoords = v3(338.83, 430.11, 149.38), stashCapacity = 600, maxPlants = 10,
    }),
    room({
        interiorId = 'house_north_conker_2045', label = 'Villa - 2045 North Conker Avenue', price = 1100000, rentPrice = 3800,
        eligibleTypes = { T.HOUSE }, linkedToInterior = true,
        doorCoords = v4(373.53, 423.47, 145.91, 165.0),
        stashCoords = v3(378.12, 430.29, 138.30), clothesCoords = v3(374.43, 411.75, 142.10),
        manageCoords = v3(377.29, 419.42, 145.90), stashCapacity = 600, maxPlants = 10,
    }),
    room({
        interiorId = 'house_hillcrest_2862', label = 'Villa - 2862 Hillcrest Avenue', price = 1000000, rentPrice = 3500,
        eligibleTypes = { T.HOUSE }, linkedToInterior = true,
        doorCoords = v4(-682.39, 592.36, 145.39, 220.0),
        stashCoords = v3(-680.61, 588.92, 137.77), clothesCoords = v3(-671.46, 587.48, 141.57),
        manageCoords = v3(-674.88, 595.30, 145.38), stashCapacity = 550, maxPlants = 10,
    }),
    room({
        interiorId = 'house_hillcrest_2868', label = 'Villa - 2868 Hillcrest Avenue', price = 1000000, rentPrice = 3500,
        eligibleTypes = { T.HOUSE }, linkedToInterior = true,
        doorCoords = v4(-758.47, 618.77, 144.15, 110.0),
        stashCoords = v3(-762.66, 615.93, 136.53), clothesCoords = v3(-767.52, 610.41, 140.33),
        manageCoords = v3(-763.08, 610.92, 144.14), stashCapacity = 550, maxPlants = 10,
    }),
    room({
        interiorId = 'house_hillcrest_2874', label = 'Villa - 2874 Hillcrest Avenue', price = 1050000, rentPrice = 3600,
        eligibleTypes = { T.HOUSE }, linkedToInterior = true,
        doorCoords = v4(-859.86, 691.14, 152.86, 185.0),
        stashCoords = v3(-855.21, 697.21, 145.25), clothesCoords = v3(-855.66, 680.04, 149.05),
        manageCoords = v3(-853.15, 686.36, 152.85), stashCapacity = 550, maxPlants = 10,
    }),
    room({
        interiorId = 'house_whispymound_3677', label = 'Villa - 3677 Whispymound Drive', price = 950000, rentPrice = 3300,
        eligibleTypes = { T.HOUSE }, linkedToInterior = true,
        doorCoords = v4(117.21, 559.69, 184.30, 185.0),
        stashCoords = v3(122.01, 547.89, 180.52), clothesCoords = v3(122.36, 549.52, 180.52),
        manageCoords = v3(119.13, 551.63, 184.30), stashCapacity = 500, maxPlants = 10,
    }),
    room({
        interiorId = 'house_mad_wayne_2113', label = 'Villa - 2113 Mad Wayne Thunder Drive', price = 1000000, rentPrice = 3500,
        eligibleTypes = { T.HOUSE }, linkedToInterior = true,
        doorCoords = v4(-1289.84, 449.27, 97.90, 180.0),
        stashCoords = v3(-1286.18, 438.24, 94.09), clothesCoords = v3(-1286.73, 455.67, 90.29),
        manageCoords = v3(-1283.23, 444.48, 97.89), stashCapacity = 550, maxPlants = 10,
    }),
    room({
        interiorId = 'house_trailer', label = 'Caravane (Sandy Shores)', price = 25000, rentPrice = 120,
        eligibleTypes = { T.HOUSE }, linkedToInterior = true,
        doorCoords = v4(1972.95, 3816.53, 33.43, 30.0),
        stashCoords = v3(1972.30, 3819.45, 33.43), clothesCoords = v3(1969.27, 3815.40, 33.43),
        manageCoords = v3(1975.36, 3820.10, 33.43), stashCapacity = 100, maxPlants = 4,
    }),
    room({
        interiorId = 'house_small_south', label = 'Petite maison (Forum Drive)', price = 60000, rentPrice = 250,
        eligibleTypes = { T.HOUSE }, linkedToInterior = true,
        doorCoords = v4(-14.28, -1440.37, 31.10, 0.0),
        stashCoords = v3(-17.02, -1430.25, 31.10), clothesCoords = v3(-18.02, -1438.79, 31.10),
        manageCoords = v3(-11.89, -1434.88, 31.10), stashCapacity = 120, maxPlants = 4,
    }),

    room({
        interiorId = 'office_arcadius', label = 'Bureau - Arcadius Business Center', price = 1500000, rentPrice = 5000,
        eligibleTypes = { T.FACILITY }, linkedToInterior = true,
        doorCoords = v4(-141.29, -617.93, 168.82, 280.0),
        stashCoords = v3(-125.80, -641.16, 168.82), clothesCoords = v3(-138.22, -633.69, 168.82),
        manageCoords = v3(-128.91, -634.18, 168.82), stashCapacity = 500,
        ipls = { 'ex_dt1_02_office_02b' },
    }),
    room({
        interiorId = 'office_maze_tower', label = 'Bureau - Maze Bank Tower', price = 2000000, rentPrice = 6500,
        eligibleTypes = { T.FACILITY }, linkedToInterior = true,
        doorCoords = v4(-75.80, -826.97, 243.39, 70.0),
        stashCoords = v3(-81.33, -801.80, 243.40), clothesCoords = v3(-79.86, -811.53, 243.39),
        manageCoords = v3(-80.06, -804.86, 243.39), stashCapacity = 500,
        ipls = { 'ex_dt1_11_office_02b' },
    }),
    room({
        interiorId = 'office_lombank', label = 'Bureau - Lombank West', price = 1300000, rentPrice = 4500,
        eligibleTypes = { T.FACILITY }, linkedToInterior = true,
        doorCoords = v4(-1579.70, -565.07, 108.52, 215.0),
        stashCoords = v3(-1561.93, -571.31, 108.52), clothesCoords = v3(-1570.82, -576.09, 108.52),
        manageCoords = v3(-1559.43, -576.69, 108.52), stashCapacity = 500,
        ipls = { 'ex_sm_13_office_02b' },
    }),
    room({
        interiorId = 'office_maze_west', label = 'Bureau - Maze Bank West', price = 1400000, rentPrice = 4800,
        eligibleTypes = { T.FACILITY }, linkedToInterior = true,
        doorCoords = v4(-1392.60, -480.50, 72.04, 100.0),
        stashCoords = v3(-1381.34, -470.40, 72.04), clothesCoords = v3(-1380.40, -477.82, 72.04),
        manageCoords = v3(-1372.52, -462.82, 72.04), stashCapacity = 500,
        ipls = { 'ex_sm_15_office_02b' },
    }),

    room({
        interiorId = 'warehouse_small', label = 'Petit entrepôt', price = 400000, rentPrice = 1400,
        eligibleTypes = { T.FACILITY }, linkedToInterior = true,
        doorCoords = v4(1087.42, -3099.42, -39.00, 270.0),
        stashCoords = v3(1095.18, -3096.35, -39.00), manageCoords = v3(1088.69, -3101.29, -39.00),
        stashCapacity = 1000, maxPlants = 15,
    }),
    room({
        interiorId = 'warehouse_medium', label = 'Entrepôt moyen', price = 700000, rentPrice = 2400,
        eligibleTypes = { T.FACILITY }, linkedToInterior = true,
        doorCoords = v4(1048.29, -3097.20, -39.00, 270.0),
        stashCoords = v3(1062.20, -3100.70, -39.00), manageCoords = v3(1049.25, -3100.81, -39.00),
        stashCapacity = 2000, maxPlants = 25,
    }),
    room({
        interiorId = 'warehouse_large', label = 'Grand entrepôt', price = 1100000, rentPrice = 3800,
        eligibleTypes = { T.FACILITY }, linkedToInterior = true,
        doorCoords = v4(992.36, -3097.75, -39.00, 270.0),
        stashCoords = v3(1011.15, -3101.66, -39.00), manageCoords = v3(994.59, -3100.07, -39.00),
        stashCapacity = 3500, maxPlants = 40,
    }),

    room({
        interiorId = 'lab_meth', label = 'Laboratoire de méthamphétamine', price = 900000, rentPrice = 3000,
        eligibleTypes = { T.LAB }, linkedToInterior = true, canBeAttacked = true,
        doorCoords = v4(997.02, -3200.76, -36.39, 270.0),
        stashCoords = v3(1001.55, -3195.13, -38.99), manageCoords = v3(1002.04, -3199.61, -38.99),
        stashCapacity = 800, loader = 'BikerMethLab',
    }),
    room({
        interiorId = 'lab_coke', label = 'Laboratoire de cocaïne', price = 900000, rentPrice = 3000,
        eligibleTypes = { T.LAB }, linkedToInterior = true, canBeAttacked = true,
        doorCoords = v4(1088.63, -3187.53, -38.99, 180.0),
        stashCoords = v3(1087.06, -3194.39, -38.99), manageCoords = v3(1093.43, -3195.33, -38.99),
        stashCapacity = 800, loader = 'BikerCocaine',
    }),
    room({
        interiorId = 'lab_plant', label = 'Ferme de cannabis', price = 700000, rentPrice = 2400,
        eligibleTypes = { T.LAB }, linkedToInterior = true, canBeAttacked = true,
        doorCoords = v4(1066.33, -3183.47, -39.16, 90.0),
        stashCoords = v3(1044.55, -3194.82, -38.16), manageCoords = v3(1045.15, -3191.15, -38.16),
        stashCapacity = 800, maxPlants = 60, loader = 'BikerWeedFarm',
    }),
    room({
        interiorId = 'lab_weapon', label = 'Bunker (laboratoire d\'armes)', price = 1800000, rentPrice = 6000,
        eligibleTypes = { T.LAB }, linkedToInterior = true, canBeAttacked = true,
        doorCoords = v4(892.60, -3245.90, -98.26, 90.0),
        stashCoords = v3(906.38, -3230.79, -98.29), clothesCoords = v3(897.68, -3218.70, -98.22),
        manageCoords = v3(908.93, -3207.99, -97.39), stashCapacity = 1500, loader = 'GunrunningBunker',
    }),

    garage({
        interiorId = 'garage_2', label = 'Garage 2 places', price = 50000, rentPrice = 200,
        eligibleTypes = { T.GARAGE }, linkedToInterior = true, maxVehicles = 2,
        foot = v4(179.08, -1000.62, -99.00, 180.0),
        vehicle = v4(175.24, -1004.36, -99.00, 0.0),
        manageCoords = v3(178.26, -1006.09, -99.00),
    }),
    garage({
        interiorId = 'garage_6', label = 'Garage 6 places', price = 150000, rentPrice = 550,
        eligibleTypes = { T.GARAGE }, linkedToInterior = true, maxVehicles = 6,
        foot = v4(207.15, -999.00, -99.00, 90.0),
        vehicle = v4(202.45, -1005.03, -99.00, 0.0),
        manageCoords = v3(205.83, -995.42, -99.00),
    }),
    garage({
        interiorId = 'garage_10', label = 'Garage 10 places', price = 300000, rentPrice = 1000,
        eligibleTypes = { T.GARAGE }, linkedToInterior = true, maxVehicles = 10,
        foot = v4(238.06, -1004.85, -99.00, 90.0),
        vehicle = v4(231.97, -1004.20, -99.00, 0.0),
        manageCoords = v3(240.69, -1000.91, -99.00),
    }),
    garage({
        interiorId = 'garage_hangar', label = 'Hangar (avions / hélicoptères)', price = 1500000, rentPrice = 5000,
        eligibleTypes = { T.GARAGE, T.FACILITY }, linkedToInterior = true, maxVehicles = 6,
        foot = v4(-1266.80, -3014.80, -48.49, 0.0),
        vehicle = v4(-1266.00, -2990.00, -48.49, 180.0),
        manageCoords = v3(-1243.26, -3024.11, -48.49),
        loader = 'SmugglerHangar', exitZoneRadius = 8.0,
    }),
    garage({
        interiorId = 'garage_vehicle_warehouse', label = 'Entrepôt de véhicules', price = 900000, rentPrice = 3000,
        eligibleTypes = { T.GARAGE, T.FACILITY }, linkedToInterior = true, maxVehicles = 20,
        foot = v4(970.97, -2987.20, -39.65, 180.0),
        vehicle = v4(994.59, -3002.59, -39.65, 270.0),
        manageCoords = v3(965.46, -3002.86, -39.64),
        loader = 'CriminalEnterpriseVehicleWarehouse', exitZoneRadius = 5.0,
    }),
}

local function ensureFolder(store)
    for id, folder in pairs(store.GetFolders() or {}) do
        if folder.name == FOLDER_LABEL then
            return folder.id or id
        end
    end

    local record = {
        id = DB.GenerateId(),
        name = FOLDER_LABEL,
        parentId = nil,
        permissions = {},
        version = 1,
        createdAt = os.time(),
        updatedAt = os.time(),
        createdBy = 'system',
    }

    store.SaveFolderRecord(record)
    return record.id
end

local function seed()
    local editor = Modules.Get('world-editor')
    local store = editor and editor.Store

    if not store or not store.ready then
        return false
    end

    local existing = {}
    for _, record in ipairs(store.GetNodesOfType('property-interiors')) do
        local values = record.values or {}
        if values.interiorId then
            existing[values.interiorId] = true
        end
    end

    local added = 0
    local folderId = nil

    for _, def in ipairs(INTERIORS) do
        if not existing[def.interiorId] then
            local values = def

            if store.SerializeValues then
                local ok, serialized = store.SerializeValues('property-interiors', def, true)
                if ok and type(serialized) == 'table' then
                    values = serialized
                end
            end

            folderId = folderId or ensureFolder(store)

            store.SaveNode({
                id = DB.GenerateId(),
                nodeType = 'property-interiors',
                folderId = folderId,
                label = def.label,
                disabled = false,
                version = 1,
                values = values,
                createdAt = os.time(),
                updatedAt = os.time(),
                createdBy = 'system',
                lastActor = 'system',
            })

            added = added + 1
        end
    end

    if added > 0 then
        if editor.Init and editor.Init.Invalidate then
            editor.Init.Invalidate()
        end

        IO.Info(('properties-gta5: %d default interior(s) added to the world editor'):format(added))
    end

    return true
end

CreateThread(function()
    local deadline = GetGameTimer() + 60000

    while GetGameTimer() < deadline do
        local ok, done = pcall(seed)

        if not ok then
            IO.Warn(('properties-gta5: default interiors not added: %s'):format(tostring(done)))
            return
        end

        if done then
            return
        end

        Wait(500)
    end
end)
