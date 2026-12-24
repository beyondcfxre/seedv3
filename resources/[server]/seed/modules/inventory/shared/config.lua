--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

if GAMENAME == 'gta5' then
    CFG.DroppableItemsModelsPlacement = {
        ['fishingrod'] = { rot = vec3(90.0, 0.0, 0.0), offset = vec3(0.0, 0.0, 0.1) },
        ['radio'] = { rot = vec3(90.0, 0.0, 0.0), offset = vec3(0.0, 0.0, 0.1) },
    }

    CFG.SearchAnim = { dict = 'missbigscore2aig_7@driver', anim = 'boot_l_loop' }

    CFG.PoliceSearchAnim = {
        dict = 'seed_frisk_police',
        searcherIntro = 'search_intro',
        searcherLoop = 'search_loop',
        targetIdle = 'target_idle',
        introDuration = 733,
        distance = 0.54,
        approachSpeed = 1.2,
        grabsArm = true,
        wall = {
            dict = 'seed_frisk_police_wall',
            searcherIntro = 'search_intro',
            searcherLoop = 'search_loop',
            targetEnter = 'target_enter',
            targetIdle = 'target_idle',
            introDuration = 733,
            enterDuration = 400,
            distance = 0.54,
            approachSpeed = 1.2,
            wallDistance = 0.62,
            sideRoom = 0.55,
            backRoom = 0.35
        }
    }

    CFG.CrewSearchAnim = {
        dict = 'seed_frisk_crew',
        searcherIntro = 'search_intro',
        searcherLoop = 'search_loop',
        targetIdle = 'target_idle',
        targetIntro = 'target_intro',
        targetLoop = 'target_loop',
        introDuration = 600,
        distance = 0.6,
        approachSpeed = 1.4,
        isFaceToFace = true,
        exit = {
            searcher = 'search_exit',
            target = 'target_exit',
            awayFrom = 0.2452,
            awayTo = 0.3408,
            backFrom = 0.7516,
            backTo = 0.9618,
            searcherEnd = 0.61
        },
        wall = {
            dict = 'seed_frisk_crew_wall',
            searcherIntro = 'search_intro',
            searcherLoop = 'search_loop',
            targetEnter = 'target_enter',
            targetIdle = 'target_idle',
            targetIntro = 'target_intro',
            targetLoop = 'target_loop',
            introDuration = 600,
            enterDuration = 400,
            distance = 0.6,
            approachSpeed = 1.4,
            wallDistance = 0.62,
            sideRoom = 0.2,
            backRoom = 0.3
        }
    }

    CFG.SearchGrabAnim = {
        dict = 'seed_frisk_grab',
        anim = 'grab_arm'
    }

    CFG.SearchedAnim = {
        dict = 'seed_frisk_police',
        handsOnHead = 'target_hands'
    }
else
    CFG.SearchAnim = nil
end

CFG.PickupRadius = 2.0

CFG.NearbySlots = 16

CFG.NearbyRefreshMs = 500

CFG.HandOffset = vec3(0.1, 0.0, -0.02)
CFG.HandRotation = vec3(0.0, 0.0, 0.0)
CFG.HandPlacement = {}

if GAMENAME == 'gta5' then
    local pouch <const> = {
        offset = vec3(0.022, -0.041, -0.080),
        rotation = vec3(-1.817, 3.170, -2.485),
        boneTag = rageE.PedBoneTag.SKEL_L_Finger20,
        rotOrder = rageE.EulerRotOrder.YXZ
    }

    local screwdriver <const> = {
        offset = vec3(0.114, -0.022, 0.110),
        rotation = vec3(-4.697, -134.954, -2.523),
        boneTag = rageE.PedBoneTag.SKEL_L_Finger40,
        rotOrder = rageE.EulerRotOrder.YXZ
    }

    CFG.PouchHandPlacement = pouch

    CFG.HandPlacement['slim_jim'] = screwdriver
    CFG.HandPlacement['advanced_lockpick'] = screwdriver

    CFG.HandPlacement['chameleon_spray'] = {
        offset = vec3(0.029, -0.021, 0.023),
        rotation = vec3(63.361, -165.884, 135.547),
        boneTag = rageE.PedBoneTag.SKEL_L_Finger21,
        rotOrder = rageE.EulerRotOrder.YXZ
    }

    CFG.HandPlacement['repairkit'] = {
        offset = vec3(0.256, -0.213, 0.034),
        rotation = vec3(-19.931, 100.978, 136.279),
        boneTag = rageE.PedBoneTag.SKEL_R_Finger21,
        rotOrder = rageE.EulerRotOrder.YXZ
    }

    CFG.HandPlacement['police_ram'] = {
        model = `unity_ram`,
        offset = vec3(0.0, 0.0, 0.0),
        rotation = vec3(0.0, 0.0, 0.0),
        rotOrder = 2,
        boneTag = rageE.PedBoneTag.SKEL_L_Hand
    }
end

CFG.BackgroundBlur = { Enabled = true, FocusEnd = 1.5, BlurFull = 2.0 }

CFG.ThrowReleasePhase = 0.39
CFG.ThrowWindowMargin = 1.3

Modules.Get('inventory'):CFG(CFG)