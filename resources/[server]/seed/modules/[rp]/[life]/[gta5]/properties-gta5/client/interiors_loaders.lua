--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("properties-gta5")

local ipls = Modules.Get('ipls')

m.InteriorLoaders = {
    DiamondPenthouse = {
        load = function()
            if ipls.DiamondPenthouse then
                ipls.DiamondPenthouse.LoadDefault()
            end
        end,
        unload = function()
            if ipls.DiamondPenthouse then
                ipls.DiamondPenthouse.Ipl.Interior.Remove()
            end
        end
    },

    ArenaWarWorkshop = {
        load = function()
            local arenaWarWorkshop = ipls.ArenaWarWorkshop
            if arenaWarWorkshop then
                arenaWarWorkshop.Ipl.Load()
                arenaWarWorkshop.Base.Enable(true, false)
                arenaWarWorkshop.Level.Set(arenaWarWorkshop.Level.level1, true)
            end
        end,
        unload = function()
            local arenaWarWorkshop = ipls.ArenaWarWorkshop
            if arenaWarWorkshop then
                arenaWarWorkshop.Level.Clear(true)
                arenaWarWorkshop.Base.Enable(false, false)
                arenaWarWorkshop.Ipl.Remove()
            end
        end
    },

    DrugWarsGarage = {
        load = function()
            local garage = ipls.DrugWarsGarage
            if garage then
                garage.Numbering.Set(garage.Numbering.level1, false)
                garage.Style.Set(garage.Style.immaculate, false)
                garage.Tint.SetColor(garage.Tint.white, false)
            end
        end
    },

    CriminalEnterpriseVehicleWarehouse = {
        load = function()
            local vehicleWarehouse = ipls.CriminalEnterpriseVehicleWarehouse
            if vehicleWarehouse then
                vehicleWarehouse.LoadDefault()
            end
        end,
        unload = function()
            local vehicleWarehouse = ipls.CriminalEnterpriseVehicleWarehouse
            if vehicleWarehouse then
                vehicleWarehouse.Ipl.Remove()
            end
        end
    },

    MercenariesClub = {
        load = function()
            local club = ipls.MercenariesClub
            if club then
                club.LoadDefault()
            end
        end
    },

    ChopShopCartelGarage = {
        load = function()
            local garage = ipls.ChopShopCartelGarage
            if garage then
                garage.LoadDefault()
            end
        end
    },

    ImportVehicleWarehouse = {
        load = function()
            local garage = ipls.ImportVehicleWarehouse
            if garage then
                garage.Upper.Ipl.Interior.Load()
                garage.Upper.Style.Set(garage.Upper.Style.basic)
                garage.Upper.Details.Enable(garage.Upper.Details.floorHatch, true)
                garage.Upper.Details.Enable(garage.Upper.Details.doorBlocker, false)
                RefreshInterior(garage.Upper.interiorId)

                garage.Lower.Ipl.Interior.Load()
                garage.Lower.Details.Clear()
                RefreshInterior(garage.Lower.interiorId)
            end
        end,
        unload = function()
            local garage = ipls.ImportVehicleWarehouse
            if garage then
                garage.Upper.Ipl.Interior.Remove()
                RefreshInterior(garage.Upper.interiorId)
                garage.Lower.Ipl.Interior.Remove()
                RefreshInterior(garage.Lower.interiorId)
            end
        end
    },

    ImportCEOGarage1 = {
        load = function()
            if ipls.ImportCEOGarage1 then
                local part = ipls.ImportCEOGarage1.Part.Garage1
                ipls.ImportCEOGarage1.Part.Load(part)
                ipls.ImportCEOGarage1.Style.Set(part, ipls.ImportCEOGarage1.Style.concrete)
                ipls.ImportCEOGarage1.Numbering.Set(part, ipls.ImportCEOGarage1.Numbering.Level1.style1)
                ipls.ImportCEOGarage1.Lighting.Set(part, ipls.ImportCEOGarage1.Lighting.style1, true)
            end
        end,
        unload = function()
            if ipls.ImportCEOGarage1 then
                local part = ipls.ImportCEOGarage1.Part.Garage1
                ipls.ImportCEOGarage1.Lighting.Clear(part)
                ipls.ImportCEOGarage1.Numbering.Clear(part)
                ipls.ImportCEOGarage1.Style.Clear(part)
                ipls.ImportCEOGarage1.Part.Remove(part)
            end
        end
    },

    MpSecurityGarage = {
        load = function()
            if ipls.MpSecurityGarage then
                ipls.MpSecurityGarage.Ipl.Load()
                ipls.MpSecurityGarage.Entities.Load()
                RefreshInterior(ipls.MpSecurityGarage.interiorId)
            end
        end,
        unload = function()
            if ipls.MpSecurityGarage then
                ipls.MpSecurityGarage.Entities.Clear()
                ipls.MpSecurityGarage.Ipl.Remove()
                RefreshInterior(ipls.MpSecurityGarage.interiorId)
            end
        end
    },

    AfterHoursNightclubBasement_First_Floor = {
        load = function()
            ipls.AfterHoursNightclubBasement.Floor.Set(ipls.AfterHoursNightclubBasement.Floor.floor1, true)
        end
    },

    AfterHoursNightclubBasement = {
        load = function()
            local nightclub = ipls.AfterHoursNightclubBasement
            if nightclub then
                nightclub.AccessBlockers.Enable(nightclub.AccessBlockers.fan, true, false)
                nightclub.AccessBlockers.Enable(nightclub.AccessBlockers.storage, true, false)
                nightclub.AccessBlockers.Enable(nightclub.AccessBlockers.garage, true, true)
            end
        end,
        unload = function()
            local nightclub = ipls.AfterHoursNightclubBasement
            if nightclub then
                nightclub.AccessBlockers.Clear(true)
            end
        end
    },

    SmugglerHangar = {
        load = function()
            local hangar = ipls.SmugglerHangar
            if hangar then
                hangar.Ipl.Interior.Load()

                hangar.Walls.SetColor(hangar.Colors.colorSet1)
                hangar.Cranes.Set(hangar.Cranes.off, hangar.Colors.colorSet1)
                hangar.Floor.Style.Set(hangar.Floor.Style.plain)
                hangar.Floor.Decals.Set(hangar.Floor.Decals.decal1, hangar.Colors.colorSet1)

                hangar.Lighting.Ceiling.Set(hangar.Lighting.Ceiling.yellow)
                hangar.Lighting.Walls.Set(hangar.Lighting.Walls.neutral)
                hangar.Lighting.FakeLights.Set(hangar.Lighting.FakeLights.yellow)

                hangar.ModArea.Set(hangar.ModArea.off, hangar.Colors.colorSet1)

                hangar.Office.Set(hangar.Office.basic)

                hangar.Bedroom.Style.Set(hangar.Bedroom.Style.none, hangar.Colors.colorSet1)
                hangar.Bedroom.Blinds.Set(hangar.Bedroom.Blinds.none)

                RefreshInterior(hangar.interiorId)
            end
        end,
        unload = function()
            local hangar = ipls.SmugglerHangar
            if hangar then
                hangar.Ipl.Interior.Remove()
                RefreshInterior(hangar.interiorId)
            end
        end
    },

    BikerWeedFarm = {
        load = function()
            if ipls.BikerWeedFarm then
                ipls.BikerWeedFarm.LoadDefault()
            end
        end,
        unload = function()
            if ipls.BikerWeedFarm then
                ipls.BikerWeedFarm.Ipl.Interior.Remove()
            end
        end
    },

    BikerCocaine = {
        load = function()
            ipls.BikerCocaine.Ipl.Interior.Load()
            ipls.BikerCocaine.Style.Set(ipls.BikerCocaine.Style.upgrade)
            ipls.BikerCocaine.Security.Set(ipls.BikerCocaine.Security.upgrade)
            RefreshInterior(ipls.BikerCocaine.interiorId)
        end,
        unload = function()
            ipls.BikerCocaine.Ipl.Interior.Remove()
        end
    },

    BikerMethLab = {
        load = function()
            ipls.BikerMethLab.Ipl.Interior.Load()
            ipls.BikerMethLab.Style.Set(ipls.BikerMethLab.Style.upgrade)
            ipls.BikerMethLab.Security.Set(ipls.BikerMethLab.Security.upgrade)
            RefreshInterior(ipls.BikerMethLab.interiorId)
        end,
        unload = function()
            ipls.BikerMethLab.Ipl.Interior.Remove()
        end
    },

    GunrunningBunker = {
        load = function()
            local bunker = ipls.GunrunningBunker
            if bunker then
                bunker.Ipl.Interior.Load()

                bunker.Style.Set(bunker.Style.default)
                bunker.Tier.Set(bunker.Tier.default)
                bunker.Security.Set(bunker.Security.default)

                bunker.Details.Enable(bunker.Details.office, true)
                bunker.Details.Enable(bunker.Details.officeLocked, false)
                bunker.Details.Enable(bunker.Details.locker, true)
                bunker.Details.Enable(bunker.Details.rangeLights, true)
                bunker.Details.Enable(bunker.Details.rangeWall, false)
                bunker.Details.Enable(bunker.Details.rangeLocked, false)
                bunker.Details.Enable(bunker.Details.schematics, false)

                RefreshInterior(bunker.interiorId)
            end
        end,
        unload = function()
            if ipls.GunrunningBunker then
                ipls.GunrunningBunker.Ipl.Interior.Remove()
            end
        end
    },
}
