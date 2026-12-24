--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

RaidDuration = 30
RaidZoneRadius = 20.0
RaidTickInterval = 1000

RaidInfluencePoints = 500

SpotDespawnDelay = 6

SpotCooldownAfterSuccess = 300
SpotCooldownAfterFailure = 120

SpotNearbyDistance = 80.0

ResidentDriveInterval = 1000

ResidentWanderRadius = 6.0
ResidentCircleRadius = 1.4

ResidentActivityMin = 25
ResidentActivityMax = 50

ResidentScenarios = {
    "WORLD_HUMAN_HANG_OUT_STREET",
    "WORLD_HUMAN_SMOKING",
    "WORLD_HUMAN_HANG_OUT_STREET",
    "WORLD_HUMAN_DRINKING",
    "WORLD_HUMAN_STAND_MOBILE",
}

ResidentChatInterval = 9
ResidentChatChance = 0.7
ResidentChatReplyDelay = 2500

ResidentGreetDistance = 4.0
ResidentGreetCooldown = 30

ResidentPanicInterval = 5

ResidentSpeeches = {
    chat = { "CHAT_STATE" },
    reply = { "CHAT_RESP", "GENERIC_WHATEVER" },
    greet = { "GENERIC_HI" },
    threat = { "GENERIC_INSULT_HIGH", "GENERIC_INSULT_MED", "GENERIC_CURSE_HIGH", "CHALLENGE_THREATEN" },
    fear = { "GENERIC_FRIGHTENED_HIGH", "GENERIC_FRIGHTENED_MED", "GENERIC_SHOCKED_HIGH" },
}

DefenderBlip = {
    sprite = 303,
    colour = 1,
    scale = 1.0,
    name = i18n("raid_in_progress"),
}

ZoneBlip = {
    colour = 1,
    alpha = 110,
    display = 8,
}

ResidentGroups = {
    {
        id = "families",
        residents = {
            { model = "G_M_Y_FamCA_01", offset = vec3(0.0, 0.0, 0.0), heading = 0.0, components = { { component = 3, drawable = 0, texture = 0 } } },
            { model = "G_M_Y_FamDNF_01", offset = vec3(1.2, 0.4, 0.0), heading = 180.0, components = { { component = 3, drawable = 0, texture = 0 } } },
            { model = "G_M_Y_FamCA_01", offset = vec3(-1.0, 0.6, 0.0), heading = 90.0, components = { { component = 3, drawable = 1, texture = 1 } } },
            { model = "G_M_Y_FamFor_01", offset = vec3(2.0, -1.5, 0.0), heading = 270.0, components = { { component = 3, drawable = 0, texture = 1 } } },
            { model = "G_M_Y_FamDNF_01", offset = vec3(-2.0, -1.0, 0.0), heading = 45.0, components = { { component = 3, drawable = 0, texture = 2 } } },
        },
    },
    {
        id = "ballas",
        residents = {
            { model = "G_M_Y_BallaOrig_01", offset = vec3(0.0, 0.0, 0.0), heading = 0.0, components = { { component = 3, drawable = 0, texture = 0 } } },
            { model = "G_M_Y_BallaEast_01", offset = vec3(1.2, 0.4, 0.0), heading = 180.0, components = { { component = 3, drawable = 0, texture = 1 } } },
            { model = "G_M_Y_BallaSout_01", offset = vec3(-1.0, 0.6, 0.0), heading = 90.0, components = { { component = 3, drawable = 0, texture = 1 } } },
            { model = "G_M_Y_BallaEast_01", offset = vec3(2.0, -1.5, 0.0), heading = 270.0, components = { { component = 3, drawable = 1, texture = 0 } } },
            { model = "G_M_Y_BallaSout_01", offset = vec3(-2.0, -1.0, 0.0), heading = 45.0, components = { { component = 3, drawable = 1, texture = 2 } } },
        },
    },
    {
        id = "marabunta",
        residents = {
            { model = "G_M_Y_SalvaBoss_01", offset = vec3(0.0, 0.0, 0.0), heading = 0.0, components = { { component = 3, drawable = 1, texture = 0 } } },
            { model = "G_M_Y_SalvaGoon_02", offset = vec3(1.2, 0.4, 0.0), heading = 180.0, components = { { component = 3, drawable = 0, texture = 0 } } },
            { model = "G_M_Y_SalvaGoon_01", offset = vec3(-1.0, 0.6, 0.0), heading = 90.0, components = { { component = 3, drawable = 0, texture = 0 } } },
            { model = "G_M_Y_SalvaGoon_03", offset = vec3(2.0, -1.5, 0.0), heading = 270.0, components = { { component = 3, drawable = 0, texture = 1 } } },
            { model = "G_M_Y_SalvaGoon_02", offset = vec3(-2.0, -1.0, 0.0), heading = 45.0, components = { { component = 3, drawable = 1, texture = 2 } } },
        },
    },
    {
        id = "aztecas",
        residents = {
            { model = "G_M_Y_Azteca_01", offset = vec3(0.0, 0.0, 0.0), heading = 0.0, components = { { component = 3, drawable = 1, texture = 1 } } },
            { model = "G_M_Y_Azteca_01", offset = vec3(1.2, 0.4, 0.0), heading = 180.0, components = { { component = 3, drawable = 0, texture = 0 } } },
            { model = "G_M_Y_Azteca_01", offset = vec3(-1.0, 0.6, 0.0), heading = 90.0, components = { { component = 3, drawable = 1, texture = 2 } } },
            { model = "G_M_Y_Azteca_01", offset = vec3(2.0, -1.5, 0.0), heading = 270.0, components = { { component = 3, drawable = 1, texture = 0 } } },
            { model = "G_M_Y_Azteca_01", offset = vec3(-2.0, -1.0, 0.0), heading = 45.0, components = { { component = 3, drawable = 0, texture = 2 } } },
        },
    },
    {
        id = "vagos",
        residents = {
            { model = "G_M_Y_MexGoon_01", offset = vec3(0.0, 0.0, 0.0), heading = 0.0, components = { { component = 3, drawable = 0, texture = 2 } } },
            { model = "G_F_Y_Vagos_01", offset = vec3(1.2, 0.4, 0.0), heading = 180.0, components = { { component = 3, drawable = 0, texture = 1 } } },
            { model = "G_M_Y_MexGoon_03", offset = vec3(-1.0, 0.6, 0.0), heading = 90.0, components = { { component = 3, drawable = 1, texture = 2 } } },
            { model = "G_M_Y_MexGoon_02", offset = vec3(2.0, -1.5, 0.0), heading = 270.0, components = { { component = 3, drawable = 1, texture = 2 } } },
            { model = "G_M_Y_MexGoon_02", offset = vec3(-2.0, -1.0, 0.0), heading = 45.0, components = { { component = 3, drawable = 0, texture = 2 } } },
        },
    },
    {
        id = "lost",
        residents = {
            { model = "G_M_Y_Lost_01", offset = vec3(0.0, 0.0, 0.0), heading = 0.0, components = { { component = 3, drawable = 1, texture = 0 } } },
            { model = "G_F_Y_Lost_01", offset = vec3(1.2, 0.4, 0.0), heading = 180.0 },
            { model = "G_M_Y_Lost_02", offset = vec3(-1.0, 0.6, 0.0), heading = 90.0, components = { { component = 3, drawable = 0, texture = 2 } } },
            { model = "G_M_Y_Lost_01", offset = vec3(2.0, -1.5, 0.0), heading = 270.0, components = { { component = 3, drawable = 0, texture = 0 } } },
            { model = "G_M_Y_Lost_02", offset = vec3(-2.0, -1.0, 0.0), heading = 45.0, components = { { component = 3, drawable = 1, texture = 5 } } },
        },
    },
    {
        id = "oneil",
        residents = {
            { model = "A_M_M_Hillbilly_01", offset = vec3(0.0, 0.0, 0.0), heading = 0.0, components = { { component = 3, drawable = 0, texture = 0 } } },
            { model = "A_M_M_Hillbilly_02", offset = vec3(1.2, 0.4, 0.0), heading = 180.0, components = { { component = 3, drawable = 0, texture = 0 } } },
            { model = "A_M_M_Hillbilly_01", offset = vec3(-1.0, 0.6, 0.0), heading = 90.0, components = { { component = 3, drawable = 1, texture = 0 } } },
            { model = "A_M_M_Hillbilly_02", offset = vec3(2.0, -1.5, 0.0), heading = 270.0, components = { { component = 3, drawable = 2, texture = 1 } } },
            { model = "A_M_M_RurMeth_01", offset = vec3(-2.0, -1.0, 0.0), heading = 45.0, components = { { component = 3, drawable = 0, texture = 0 } } },
        },
    },
    {
        id = "blue_kings",
        residents = {
            { model = "G_M_Y_PoloGoon_01", offset = vec3(0.0, 0.0, 0.0), heading = 0.0, components = { { component = 3, drawable = 1, texture = 2 } } },
            { model = "G_M_Y_SalvaBoss_01", offset = vec3(1.2, 0.4, 0.0), heading = 180.0, components = { { component = 3, drawable = 1, texture = 1 } } },
            { model = "G_M_Y_Korean_01", offset = vec3(2.0, -1.5, 0.0), heading = 270.0, components = { { component = 3, drawable = 1, texture = 1 } } },
            { model = "G_M_Y_SalvaGoon_01", offset = vec3(-2.0, -1.0, 0.0), heading = 45.0, components = { { component = 3, drawable = 1, texture = 2 } } },
        },
    },
    {
        id = "red_kings",
        residents = {
            { model = "G_M_Y_PoloGoon_01", offset = vec3(0.0, 0.0, 0.0), heading = 0.0, components = { { component = 3, drawable = 0, texture = 2 } } },
            { model = "G_M_Y_Korean_02", offset = vec3(1.2, 0.4, 0.0), heading = 180.0, components = { { component = 3, drawable = 1, texture = 1 } } },
            { model = "G_M_Y_MexGang_01", offset = vec3(2.0, -1.5, 0.0), heading = 270.0, components = { { component = 3, drawable = 0, texture = 1 } } },
            { model = "G_M_Y_PoloGoon_01", offset = vec3(-2.0, -1.0, 0.0), heading = 45.0, components = { { component = 3, drawable = 0, texture = 2 } } },
        },
    },
}
