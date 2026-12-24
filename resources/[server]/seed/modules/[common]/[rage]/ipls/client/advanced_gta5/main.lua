--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m:Thread(function()

	m.Michael.LoadDefault()

	m.Simeon.LoadDefault()

	m.FranklinAunt.LoadDefault()

	m.Franklin.LoadDefault()

	m.Floyd.LoadDefault()

	m.TrevorsTrailer.Interior.Clear()

	m.BahamaMamas.Enable(true)

	m.ZancudoGates.LoadDefault()

	m.Ammunations.LoadDefault()
	m.LesterFactory.LoadDefault()
	m.StripClub.LoadDefault()

	m.Graffitis.Enable(true)

	m.UFO.Hippie.Enable(false)
	m.UFO.Chiliad.Enable(false)
	m.UFO.Zancudo.Enable(false)

	m.RedCarpet.Enable(false)

	m.NorthYankton.Enable(false)

	m.HeistCarrier.Enable(true)
	m.HeistYacht.LoadDefault()

	m.FinanceOffice1.LoadDefault()
	m.FinanceOffice2.LoadDefault()
	m.FinanceOffice3.LoadDefault()
	m.FinanceOffice4.LoadDefault()

	m.BikerCounterfeit.LoadDefault()
	m.BikerDocumentForgery.LoadDefault()
	m.BikerClubhouse1.LoadDefault()
	m.BikerClubhouse2.LoadDefault()

	m.GunrunningBunker.LoadDefault()
	m.GunrunningYacht.LoadDefault()

	m.DoomsdayFacility.LoadDefault()

	m.AfterHoursNightclubs.LoadDefault()
	m.AfterHoursTerrorbyte.LoadDefault()

	if GetGameBuildNumber() >= 1604 then
	end

	if GetGameBuildNumber() >= 2060 then
	end

	if GetGameBuildNumber() >= 2189 then
		m.CayoPericoSubmarine.LoadDefault()
	end

	if GetGameBuildNumber() >= 2372 then
		m.TunerGarage.LoadDefault()
		m.TunerMethLab.LoadDefault()
	end

	if GetGameBuildNumber() >= 2545 then
		m.MpSecurityGarage.LoadDefault()
		m.MpSecurityMusicRoofTop.LoadDefault()
		m.MpSecurityStudio.LoadDefault()
		m.MpSecurityOffice1.LoadDefault()
		m.MpSecurityOffice2.LoadDefault()
		m.MpSecurityOffice3.LoadDefault()
		m.MpSecurityOffice4.LoadDefault()
	end

	if GetGameBuildNumber() >= 2699 then
		m.CriminalEnterpriseVehicleWarehouse.LoadDefault()
		m.CriminalEnterpriseWarehouse.LoadDefault()
	end

	if GetGameBuildNumber() >= 2802 then
		m.DrugWarsFreakshop.LoadDefault()
		m.DrugWarsGarage.LoadDefault()
		m.DrugWarsLab.LoadDefault()
	end

	if GetGameBuildNumber() >= 2944 then
		m.MercenariesClub.LoadDefault()
		m.MercenariesLab.LoadDefault()
		m.MercenariesFixes.LoadDefault()
	end

	if GetGameBuildNumber() >= 3095 then
		m.ChopShopCargoShip.LoadDefault()
		m.ChopShopCartelGarage.LoadDefault()
		m.ChopShopLifeguard.LoadDefault()
		m.ChopShopSalvage.LoadDefault()
	end

	if GetGameBuildNumber() >= 3258 then
		m.SummerCarrier.LoadDefault()
		m.SummerOffice.LoadDefault()
	end

	if GetGameBuildNumber() >= 3407 then
		m.AgentsFactory.LoadDefault()
		m.AgentsOffice.LoadDefault()
		m.AgentsAirstrip.LoadDefault()
		m.AgentsHangarDoor.LoadDefault()
	end

    if IsDlcPresent(`mp2025_01`) then
		m.MoneyCarwash.LoadDefault()
		m.MoneyOffice.LoadDefault()
		m.MoneyConstruction.LoadDefault()
	end

    if IsDlcPresent(`mp2025_02`) then
        m.Mansion1.LoadDefault()
        m.Mansion2.LoadDefault()
        m.Mansion3.LoadDefault()
        m.MansionBasement1.LoadDefault()
        m.MansionBasement2.LoadDefault()
        m.MansionBasement3.LoadDefault()
    end

    if IsDlcPresent(`mp2026_01`) then
        m.KortzMuseum.LoadDefault()
        m.KortzExhibition.LoadDefault()
        m.KortzBasement.LoadDefault()
        m.KortzLoadingBay.LoadDefault()
        m.KortzWorkshop.LoadDefault()
    end

    local BOOT_ONLY_IPLS <const> = {
        'Michael', 'Simeon', 'FranklinAunt', 'Franklin', 'Floyd', 'TrevorsTrailer',
        'BahamaMamas', 'PillboxHospital', 'ZancudoGates', 'Ammunations', 'LesterFactory',
        'StripClub', 'Graffitis', 'UFO', 'RedCarpet', 'NorthYankton',
        'HeistCarrier', 'HeistYacht',
        'BikerCounterfeit', 'BikerDocumentForgery',
        'ImportCEOGarage2', 'ImportCEOGarage3', 'ImportCEOGarage4',
        'GunrunningYacht',
        'AfterHoursNightclubs', 'AfterHoursTerrorbyte',
        'ArenaWarInterior',
        'DiamondCasino', 'DiamondArcade', 'DiamondArcadeBasement',
        'CayoPericoNightclub', 'CayoPericoSubmarine',
        'TunerGarage', 'TunerMethLab', 'TunerMeetup',
        'MpSecurityMusicRoofTop', 'MpSecurityStudio', 'MpSecurityBillboards',
        'CriminalEnterpriseSimeonFix', 'CriminalEnterpriseWarehouse',
        'DrugWarsFreakshop', 'DrugWarsLab',
        'MercenariesLab', 'MercenariesFixes',
        'ChopShopCargoShip', 'ChopShopLifeguard', 'ChopShopSalvage',
        'SummerCarrier', 'SummerOffice',
        'AgentsFactory', 'AgentsOffice', 'AgentsAirstrip', 'AgentsHangarDoor',
        'MoneyCarwash', 'MoneyOffice', 'MoneyConstruction',
        'Mansion1', 'Mansion2', 'Mansion3', 'MansionBasement1', 'MansionBasement2', 'MansionBasement3',
        'KortzMuseum', 'KortzExhibition', 'KortzBasement', 'KortzLoadingBay', 'KortzWorkshop',
    }

    for i = 1, #BOOT_ONLY_IPLS do
        m[BOOT_ONLY_IPLS[i]] = nil
    end
end)
