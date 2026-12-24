--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

local GovTerritory = GovTerritory

if MAP == 'london' then
    CFG.GovTerritoriesMails = {
        {id = GovTerritory.LONDON, mail = 'id@london.gov'},
    }

    CFG.IdCardPeds = {}
else
    CFG.GovTerritoriesMails = {
        {id = GovTerritory.LOS_SANTOS_COUNTY, mail = 'id@lsc.gov'},
        {id = GovTerritory.BLAINE_COUNTY, mail = 'id@bc.gov'},
        {id = GovTerritory.CAYO_PERICO, mail = 'id@cp.gov'}
    }

    CFG.IdCardPeds = {
        { coords = vector4(-553.607, -189.467, 37.220, 207.121), model = `a_m_m_prolhost_01`, territory = GovTerritory.LOS_SANTOS_COUNTY }
    }
end

CFG.EnableIdCardPed = CHECK_SERVER_ID("hurricane")
CFG.IdCardPedPrice = 2000
CFG.NextIdCardCooldown = 10 * 60 * 1000
CFG.IdCardPhotoCoords = vector4(-548.094, -189.442, 37.220, 172.049)

CFG.IdCardPedBlip = {
    sprite = 498,
    name = 'Carte d\'identité',
    colour = 38
}

CFG.GiveIdCardOnSpawn = not MATCH_PROJECT('rp:ninja')
CFG.SpawnIdCardTerritory = GovTerritory.DEFAULT

CFG.EmergencyAlertDuration = 20 * 1000
CFG.EmergencyAlertTitleMaxChars = 80
CFG.EmergencyAlertTextMaxChars = 200
CFG.EmergencyAlertCooldown = 5 * 60

local function vehicleShow(dict, side)
    local isLeft <const> = side == 'left'

    return {
        dict = dict,
        anim = 'drop_grenade',
        loop = false,
        holdPhase = 0.39,
        face = side,
        attach = {
            boneTag = isLeft and rageE.PedBoneTag.SKEL_L_Hand or rageE.PedBoneTag.SKEL_R_Hand,
            offset = vec3(0.1, 0.02, isLeft and 0.03 or -0.03),
            rotation = vec3(-90.0, 170.0, isLeft and -78.999001 or 78.999001),
            rotOrder = rageE.EulerRotOrder.XZY,
            detachWhenDead = true,
            detachWhenRagdoll = true,
            basicAttachIfPed = true
        }
    }
end

CFG.DocumentDisplay = {
    prop = {
        models = {
            'seed_prop_doc_card_01', 'seed_prop_doc_card_02', 'seed_prop_doc_card_03', 'seed_prop_doc_card_04',
            'seed_prop_doc_card_05', 'seed_prop_doc_card_06', 'seed_prop_doc_card_07', 'seed_prop_doc_card_08',
            'seed_prop_doc_card_09', 'seed_prop_doc_card_10'
        },
        overflowModel = 'prop_franklin_dl',
        txn = 'prop_franklin_license'
    },

    texture = { width = 512, height = 256 },

    watch = {
        dict = 'amb@code_human_wander_clipboard@male@base',
        anim = 'static',
        loop = false,
        face = 'back',
        readHeadingDot = 0.0,
        readDistance = 0.9,
        readMarginDistance = 0.15,
        attach = {
            boneTag = rageE.PedBoneTag.PH_L_Hand,
            offset = vec3(-0.017, 0.005, 0.007),
            rotation = vec3(0.0, 0.0, 0.0),
            rotOrder = rageE.EulerRotOrder.YXZ,
            detachWhenDead = true,
            detachWhenRagdoll = true,
            basicAttachIfPed = true
        }
    },

    show = {
        dict = 'paper_1_rcm_alt1-8',
        anim = 'player_one_dual-8',
        loop = false,
        face = 'front',
        readDistance = 1.25,
        attach = {
            boneTag = rageE.PedBoneTag.SKEL_R_Hand,
            offset = vec3(0.1, 0.02, -0.03),
            rotation = vec3(-90.0, 170.0, 78.999001),
            rotOrder = rageE.EulerRotOrder.XZY,
            detachWhenDead = true,
            detachWhenRagdoll = true,
            basicAttachIfPed = true
        }
    },

    showVehicleDs = vehicleShow('veh@drivebystd_ds_grenades', 'left'),
    showVehiclePs = vehicleShow('veh@drivebystd_ps_grenades', 'right'),
    showVehicleRds = vehicleShow('veh@drivebystd_rds_grenades', 'left'),
    showVehicleRps = vehicleShow('veh@drivebystd_rps_grenades', 'right'),

    vehicleShowModes = {
        [-1] = 'showVehicleDs',
        [0] = 'showVehiclePs',
        [1] = 'showVehicleRds',
        [2] = 'showVehicleRps'
    },

    readDistance = 2.5,
    minFaceDot = 0.2,
    readScreenRadius = 0.3,
    readHeadingDot = 0.3,
    readMargin = { distance = 0.75, faceDot = 0.2, screenRadius = 0.1, headingDot = 0.15 },
    hideDelay = 400,

    documentDistance = 4.5,
    drawDistance = 10.0,
    scanInterval = 500
}

CFG.Errors = {
    [0x1] = 'generic_error',
    [0x2] = 'not_enough_money',
    [0x3] = 'not_enough_space',
    [0x4] = 'wait_before_doing_action_again',
    [0x8] = 'no_access_functionality',
    [0x13] = 'img_link',
    [0x14] = 'police_alert_cooldown'
}

SetSchemaCFG('government', CFG)