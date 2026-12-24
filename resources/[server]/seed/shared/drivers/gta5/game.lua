--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local GAMEBUILDS_VEHICLES_COLOURS_NUM = {
    [2545] = 160,
    [2612] = 222,
    [2699] = 222,
    [2802] = 222,
    [2944] = 222,
    [3095] = 222,
    [3258] = 222,
    [3407] = 222,
    [3570] = 222,
    [3717] = 222,
    [3751] = 222,
    [3788] = 222
}

local VEHICLES_COLOURS_NUM = GAMEBUILDS_VEHICLES_COLOURS_NUM[SEED.GetGameBuildNumber()] or 222

function GTA5.GetVehiclesColoursNum()
    return VEHICLES_COLOURS_NUM
end

local ADDON_HEAD_SKINS <const> = { [46] = 33, [47] = 41, [48] = 45, [49] = 40 }

function GTA5.GetHeadBlendSkinId(headId)
    return ADDON_HEAD_SKINS[headId] or headId
end

function SEED.IsCoordsInPlayableArea(_coords)
    return true
end

local MAKE_ALIASES = {
    GALIVANTER = "GALLIVAN",
    BENEFACTOR = "BENEFAC",
    UBERMACHT = "UBERMACH",
    DEWBAUCHEE = "DEWBAUCH",
    JACKSHEEPE = "JACKSHP",
    Grotti_2 = "GROTTI",
    Invetero = "INVERTO",
    LAMPADATI = "LAMPADA",
    DUNDREARY = "DUNDREAR",
    ZIRCONIUM = "ZIRCONIU",
    WESTERNMOTORCYCLE = "WESTERN",
    PRINCIPE = "PRINCIPL",
    EMPORER = "EMPEROR",
    BUCKINGHAM = "BUCKING",
    SPEEDOPHILE = "SPEEDOPH",
}

local MODELS_BY_MAKE = {
    HIJAK = { `KHAMELION`, `RUSTON` },
    WEENY = { `ISSI2`, `ISSI3`, `ISSI4`, `ISSI5`, `ISSI6`, `ISSI7`, `DYNASTY` },
    ANNIS = { `ELEGY`, `ELEGY2`, `HELLION`, `LE7B`, `S80`, `SAVESTRA`, `ZR380`, `ZR3802`, `ZR3803` },
    CHARIOT = { `ROMERO` },
    BF = { `SURFER`, `SURFER2`, `DUNE`, `DUNE3`, `DUNE4`, `DUNE5`, `BFINJECTION`, `BIFTA`, `RAPTOR` },
    TRUFFADE = { `ZTYPE`, `ADDER`, `THRAX`, `NERO`, `NERO2` },
    OBEY = { `TAILGATER`, `NINEF`, `NINEF2`, `ROCOTO`, `DRAFTER`, `OMNIS` },
    CHEVAL = { `PICADOR`, `SURGE`, `FUGITIVE`, `MARSHALL`, `TAIPAN` },
    DECLASSE = {
        `TORNADO`, `TORNADO2`, `TORNADO3`, `TORNADO5`, `TORNADO6`, `BURRITO`, `BURRITO2`,
        `PREMIER`, `VOODOO`, `VOODOO2`, `MOONBEAM`, `MOONBEAM2`, `SABREGT`, `SABREGT2`,
        `RANCHERXL`, `VIGERO`, `ASEA`, `ASEA2`, `GRANGER`, `PRANGER`, `SHERIFF`, `SHERIFF2`,
        `GBURRITO`, `GBURRITO2`, `STALION`, `STALION2`, `RHAPSODY`, `MAMBA`, `TAMPA`, `TAMPA2`,
        `TAMPA3`, `YOSEMITE`, `YOSEMITE3`, `HOTRING`, `SCRAMJET`, `IMPALER`, `IMPALER2`,
        `IMPALER3`, `IMPALER4`, `VAMOS`, `TULIP`, `BRUTUS`, `BRUTUS2`, `BRUTUS3`,
    },
    ALBANY = {
        `BUCCANEER`, `BUCCANEER2`, `CAVALCADE`, `CAVALCADE2`, `EMPEROR`, `EMPEROR2`, `MANANA`,
        `PRIMO`, `PRIMO2`, `WASHINGTON`, `VIRGO`, `BTYPE`, `BTYPE2`, `BTYPE3`, `ALPHA`,
        `LURCHER`, `HERMES`, `VSTR`,
    },
    BRAVADO = {
        `BANSHEE`, `BANSHEE2`, `BISON`, `BISON3`, `GRESLEY`, `YOUGA`, `YOUGA2`, `GAUNTLET`,
        `GAUNTLET2`, `GAUNTLET3`, `GAUNTLET4`, `GAUNTLET5`, `BUFFALO`, `BUFFALO2`, `BUFFALO3`,
        `RATLOADER`, `RATLOADER2`, `DLOADER`, `RUMPO`, `RUMPO3`, `PARADISE`, `VERLIERER2`,
        `HALFTRACK`, `MONSTER3`, `MONSTER4`, `MONSTER5`,
    },
    VAPID = {
        `RADI`, `SADLER`, `DOMINATOR`, `DOMINATOR2`, `DOMINATOR3`, `DOMINATOR4`, `DOMINATOR5`,
        `DOMINATOR6`, `SANDKING`, `SANDKING2`, `POLICE`, `POLICE3`, `POLICET`, `BENSON`,
        `BULLET`, `MINIVAN`, `MINIVAN2`, `SPEEDO`, `SPEEDO2`, `SPEEDO4`, `PEYOTE`, `PEYOTE2`,
        `PEYOTE3`, `TOWTRUCK`, `TOWTRUCK2`, `BOBCATXL`, `STANIER`, `HOTKNIFE`, `SLAMVAN`,
        `SLAMVAN2`, `SLAMVAN3`, `SLAMVAN4`, `SLAMVAN5`, `SLAMVAN6`, `GUARDIAN`, `CHINO`,
        `CHINO2`, `CARACARA`, `CARACARA2`, `BLADE`, `MONSTER`, `FMJ`, `CONTENDER`,
        `TROPHYTRUCK`, `TROPHYTRUCK2`, `RETINUE`, `HUSTLER`, `RIATA`, `GB200`, `ELLIE`,
        `FLASHGT`, `CLIQUE`, `IMPERATOR`, `IMPERATOR2`, `IMPERATOR3`,
    },
    BRUTE = {
        `TIPTRUCK`, `TACO`, `UTILLITRUCK`, `UTILLITRUCK2`, `UTILLITRUCK3`, `CAMPER`, `RIOT`,
        `TOURBUS`, `AMBULANCE`, `STOCKADE`, `BOXVILLE`, `PONY`,
    },
    BOLLOKAN = { `PRAIRIE` },
    OCELOT = {
        `JACKAL`, `F620`, `LOCUST`, `LYNX`, `PENETRATOR`, `ARDENT`, `XA21`, `STROMBERG`,
        `PARIAH`, `JUGULAR`, `SWINGER`, `JETMAX`, `SUNTRAP`,
    },
    CANIS = { `MESA`, `MESA3`, `BODHI2`, `SEMINOLE`, `CRUSADER`, `KALAHARI`, `KAMACHO`, `FREECRAWLER` },
    OVERFLOD = { `ENTITYXF`, `ENTITY2`, `AUTARCH`, `TYRANT`, `IMORGON` },
    PEGASSI = {
        `MONROE`, `INFERNUS`, `INFERNUS2`, `BATI`, `BATI2`, `VACCA`, `RUFFIAN`, `FAGGIO`,
        `FAGGIO2`, `FAGGIO3`, `OSIRIS`, `ZORRUSSO`, `ZENTORNO`, `REAPER`, `ESSKEY`, `VORTEX`,
        `FCR`, `FCR2`, `TEMPESTA`, `TORERO`, `OPPRESSOR`, `OPPRESSOR2`, `TEZERACT`, `TOROS`,
        `SPEEDER`, `SPEEDER2`,
    },
    IMPONTE = { `PHOENIX`, `RUINER`, `RUINER2`, `DUKES`, `DUKES2`, `NIGHTSHADE`, `DELUXO` },
    KARIN = {
        `BJXL`, `REBEL`, `REBEL2`, `ASTEROPE`, `INTRUDER`, `FUTO`, `SULTAN`, `SULTAN2`,
        `SULTANRS`, `DILETTANTE`, `DILETTANTE2`, `KURUMA`, `KURUMA2`, `TECHNICAL2`,
        `TECHNICAL3`, `Z190`, `EVERON`,
    },
    MAIBATSU = { `PENUMBRA`, `SANCHEZ`, `SANCHEZ2`, `MULE`, `MULE4`, `MANCHEZ`, `FROGGER`, `FROGGER2` },
    DINKA = {
        `BLISTA`, `BLISTA2`, `BLISTA3`, `DOUBLE`, `JESTER`, `JESTER2`, `JESTER3`, `ENDURO`,
        `VINDICATOR`, `AKUMA`, `THRUST`, `KANJO`, `SUGOI`,
    },
    FATHOM = { `FQ2` },
    COIL = { `VOLTIC`, `VOLTIC2`, `BRAWLER`, `CYCLONE`, `RAIDEN` },
    PFISTER = { `COMET2`, `COMET3`, `COMET4`, `COMET5`, `PFISTER811`, `NEON` },
    SCHYSTER = { `FUSILADE`, `DEVIANT` },
    HVY = {
        `HANDLER`, `BULLDOZER`, `DOCKTUG`, `CUTTER`, `MIXER`, `MIXER2`, `BARRACKS`,
        `BARRACKS2`, `BIFF`, `FORKLIFT`, `RIPLEY`, `AIRTUG`, `DUMP`, `INSURGENT`,
        `INSURGENT2`, `INSURGENT3`, `NIGHTSHARK`, `APC`, `BARRAGE`, `MENACER`, `SCARAB`,
        `SCARAB2`, `SCARAB3`,
    },
    MTL = {
        `PACKER`, `FLATBED`, `TIPTRUCK2`, `POUNDER`, `POUNDER2`, `FIRETRUK`, `RALLYTRUCK`,
        `WASTELANDER`, `CERBERUS`, `CERBERUS2`, `CERBERUS3`,
    },
    STANLEY = { `TRACTOR`, `TRACTOR2` },
    JOBUILT = { `HAULER`, `PHANTOM`, `PHANTOM2`, `TRASH`, `MAMMATUS`, `VELUM`, `VELUM2`, `LAZER` },
    MAMMOTH = { `PATRIOT`, `PATRIOT2`, `AVENGER`, `THRUSTER`, `HYDRA` },
    SHITZU = { `VADER`, `PCJ`, `HAKUCHOU`, `HAKUCHOU2`, `DEFILER` },
    NAGASAKI = { `BLAZER`, `BLAZER2`, `BLAZER3`, `BLAZER4`, `BLAZER5`, `CADDY`, `CARBONRS`, `BF400`, `CHIMERA`, `SHOTARO`, `BUZZARD`, `BUZZARD2` },
    LCC = { `HEXER`, `INNOVATION`, `AVARUS`, `SANCTUS` },
    ENUS = {
        `COGCABRIO`, `SUPERD`, `WINDSOR`, `WINDSOR2`, `HUNTLEY`, `COGNOSCENTI`,
        `COGNOSCENTI2`, `COG55`, `COG552`, `STAFFORD`, `PARAGON`, `PARAGON2`,
    },
    VULCAR = { `INGOT`, `NEBULA`, `WARRENER`, `FAGALOA` },
    PROGEN = { `T20`, `TYRUS`, `GP1`, `ITALIGTB`, `ITALIGTB2`, `EMERUS`, `FORMULA` },
    WILLARD = { `FACTION`, `FACTION2`, `FACTION3` },
    RUNE = { `CHEBUREK`, `ZHABA` },
    VYSSER = { `NEO` },
    WESTERN = { `CARGOBOB`, `ANNIHILATOR`, `CUBAN800`, `DUSTER`, `STUNT`, `BESRA` },

    GALIVANTER = { `BALLER`, `BALLER2`, `BALLER3`, `BALLER4`, `BALLER5`, `BALLER6` },
    BENEFACTOR = {
        `FELTZER2`, `FELTZER3`, `DUBSTA`, `DUBSTA2`, `DUBSTA3`, `SURANO`, `SCHWARZER`,
        `SCHAFTER2`, `SCHAFTER3`, `SCHAFTER4`, `SCHAFTER5`, `SCHAFTER6`, `SERRANO`,
        `GLENDALE`, `PANTO`, `XLS`, `XLS2`, `STREITER`, `SCHLAGEN`, `BRUISER`, `BRUISER2`,
        `BRUISER3`, `KRIEGER`,
    },
    UBERMACHT = {
        `SENTINEL`, `SENTINEL2`, `SENTINEL3`, `ZION`, `ZION2`, `ZION3`, `ORACLE`, `ORACLE2`,
        `SC1`, `REVOLTER`, `REBLA`,
    },
    DEWBAUCHEE = {
        `JB700`, `RAPIDGT`, `RAPIDGT2`, `RAPIDGT3`, `EXEMPLAR`, `MASSACRO`, `MASSACRO2`,
        `SEVEN70`, `SPECTER`, `SPECTER2`, `VAGNER`,
    },
    JACKSHEEPE = { `MOWER` },
    Grotti_2 = {
        `STINGER`, `STINGERGT`, `CHEETAH`, `CHEETAH2`, `CARBONIZZARE`, `TURISMOR`,
        `TURISMO2`, `BESTIAGTS`, `PROTOTIPO`, `VISIONE`, `VIGILANTE`, `GT500`, `ITALIGTO`,
        `BRIOSO`,
    },
    Invetero = { `COQUETTE`, `COQUETTE2`, `COQUETTE3` },
    LAMPADATI = {
        `FELON`, `FELON2`, `CASCO`, `NOVAK`, `PIGALLE`, `FUROREGT`, `TORO`, `TROPOS`,
        `VISERIS`, `MICHELLI`, `KOMODA`,
    },
    DUNDREARY = { `STRETCH`, `REGINA`, `LANDSTALKER`, `VIRGO2`, `VIRGO3` },
    ZIRCONIUM = { `JOURNEY`, `STRATUM` },
    WESTERNMOTORCYCLE = {
        `BAGGER`, `DAEMON`, `DAEMON2`, `SOVEREIGN`, `CLIFFHANGER`, `GARGOYLE`, `NIGHTBLADE`,
        `ZOMBIEA`, `ZOMBIEB`, `RATBIKE`, `WOLFSBANE`, `DEATHBIKE`, `DEATHBIKE2`, `DEATHBIKE3`,
        `RROCKET`,
    },
    PRINCIPE = { `NEMESIS`, `LECTRO`, `DIABLOUS`, `DIABLOUS2`, `DEVESTE` },
    EMPORER = { `HABANERO`, `SHEAVA` },
    BUCKINGHAM = {
        `SQUALO`, `TROPIC`, `MAVERICK`, `POLMAV`, `LUXOR`, `LUXOR2`, `SHAMAL`, `VESTRA`,
        `MILJET`, `SWIFT`, `SWIFT2`, `SUPERVOLITO`, `SUPERVOLITO2`, `VOLATUS`, `NIMBUS`,
    },
    SPEEDOPHILE = { `SEASHARK`, `SEASHARK2`, `SEASHARK3` },
}

local FULLNAME_ONLY = {
    [`BMX`] = "Ped",
    [`CRUISER`] = "Ped",
    [`SCORCHER`] = "Ped",
    [`TRIBIKE`] = "TriCycles",
    [`TRIBIKE2`] = "TriCycles",
    [`TRIBIKE3`] = "TriCycles",
    [`DINGHY`] = "OCELOT",
}

local MAKE_BY_MODEL = {}
for make, models in pairs(MODELS_BY_MAKE) do
    for i = 1, #models do
        MAKE_BY_MODEL[models[i]] = make
    end
end

local FULL_FROM_LABEL = {}
for full, short in pairs(MAKE_ALIASES) do
    FULL_FROM_LABEL[short] = full
end

local function shortLabel(fullMake)
    return MAKE_ALIASES[fullMake] or fullMake
end

local getNativeMakeNameVehicleModel = nil
local getNativeDisplayNameVehicleModel = nil

if IS_SERVER then
    getNativeMakeNameVehicleModel = function(model)
        local vehicleRecord = SEED.GetVehicleRecord(model)
        if not vehicleRecord then
            return nil
        end

        return vehicleRecord.makeName
    end

    getNativeDisplayNameVehicleModel = function(model)
        local vehicleRecord = SEED.GetVehicleRecord(model)
        if not vehicleRecord then
            return nil
        end

        return vehicleRecord.gameName
    end
else
    getNativeMakeNameVehicleModel = function(model)
        return GetMakeNameFromVehicleModel(model)
    end

    getNativeDisplayNameVehicleModel = function(model)
        return GetDisplayNameFromVehicleModel(model)
    end
end

function SEED.GetMakeNameFromVehicleModel(model, getLabel, resolveLabel)
    local make = MAKE_BY_MODEL[model]
    if make then
        if getLabel then
            local label = shortLabel(make)

            if resolveLabel then
                return SEED.GetLabelText(label)
            end

            return label
        end

        return make
    end

    if not getLabel then
        local fullNameOnly = FULLNAME_ONLY[model]
        if fullNameOnly then
            return fullNameOnly
        end
    end

    local nativeLabel = getNativeMakeNameVehicleModel(model)
    if getLabel then
        if resolveLabel then
            return SEED.GetLabelText(nativeLabel)
        end

        return nativeLabel
    end

    return FULL_FROM_LABEL[nativeLabel] or nativeLabel
end

function SEED.GetDisplayNameFromVehicleModel(model, resolveLabel)
    local nativeLabel = getNativeDisplayNameVehicleModel(model)

    if resolveLabel then
        return SEED.GetLabelText(nativeLabel)
    end

    return nativeLabel
end
