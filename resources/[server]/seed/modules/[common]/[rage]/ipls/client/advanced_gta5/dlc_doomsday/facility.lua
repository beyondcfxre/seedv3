--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.DoomsdayFacility = {
    interiorId = 269313,
    Ipl = {
        Interior = {
            ipl = "xm_x17dlc_int_placement_interior_33_x17dlc_int_02_milo_",
            Load = function(color)
                m.EnableIpl(m.DoomsdayFacility.Ipl.Interior.ipl, true)
                m.SetIplPropState(m.DoomsdayFacility.interiorId, "set_int_02_shell", true, true)
            end,
            Remove = function() m.EnableIpl(m.DoomsdayFacility.Ipl.Interior.ipl, false) end
        },
        Exterior = {
            ipl = {
                "xm_hatch_01_cutscene",
                "xm_hatch_02_cutscene",
                "xm_hatch_03_cutscene",
                "xm_hatch_04_cutscene",
                "xm_hatch_06_cutscene",
                "xm_hatch_07_cutscene",
                "xm_hatch_08_cutscene",
                "xm_hatch_09_cutscene",
                "xm_hatch_10_cutscene",
                "xm_hatch_closed",
                "xm_siloentranceclosed_x17",
                "xm_bunkerentrance_door",
                "xm_hatches_terrain",
                "xm_hatches_terrain_lod",
            },
            Load = function()
                m.EnableIpl(m.DoomsdayFacility.Ipl.Exterior.ipl, true)
            end,
            Remove = function() m.EnableIpl(m.DoomsdayFacility.Ipl.Exterior.ipl, false) end
        }
    },
    Colors = {
        utility = 1, expertise = 2, altitude = 3,
        power = 4, authority = 5, influence = 6,
        order = 7, empire = 8, supremacy = 9
    },
    Walls = {
        SetColor = function(color, refresh)
            SetInteriorPropColor(m.DoomsdayFacility.interiorId, "set_int_02_shell", color)
            if refresh then RefreshInterior(m.DoomsdayFacility.interiorId) end
        end
    },
    Decals = {
        none = "",
        style01 = "set_int_02_decal_01", style02 = "set_int_02_decal_02", style03 = "set_int_02_decal_03",
        style04 = "set_int_02_decal_04", style05 = "set_int_02_decal_05", style06 = "set_int_02_decal_06",
        style07 = "set_int_02_decal_07", style08 = "set_int_02_decal_08", style09 = "set_int_02_decal_09",
        Set = function(decal, refresh)
            m.DoomsdayFacility.Decals.Clear(refresh)
            if decal ~= "" then
                m.SetIplPropState(m.DoomsdayFacility.interiorId, decal, true, refresh)
            else
                if refresh then RefreshInterior(m.DoomsdayFacility.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.DoomsdayFacility.interiorId, {
                m.DoomsdayFacility.Decals.style01, m.DoomsdayFacility.Decals.style02, m.DoomsdayFacility.Decals.style03,
                m.DoomsdayFacility.Decals.style04, m.DoomsdayFacility.Decals.style05, m.DoomsdayFacility.Decals.style06,
                m.DoomsdayFacility.Decals.style07, m.DoomsdayFacility.Decals.style08, m.DoomsdayFacility.Decals.style09
            }, false, refresh)
        end
    },
    Lounge = {
        utility = "set_int_02_lounge1", prestige = "set_int_02_lounge2", premier = "set_int_02_lounge3",
        Set = function(lounge, color, refresh)
            m.DoomsdayFacility.Lounge.Clear(false)
            m.SetIplPropState(m.DoomsdayFacility.interiorId, lounge, true, refresh)
            SetInteriorPropColor(m.DoomsdayFacility.interiorId, lounge, color)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.DoomsdayFacility.interiorId, {m.DoomsdayFacility.Lounge.utility, m.DoomsdayFacility.Lounge.prestige, m.DoomsdayFacility.Lounge.premier}, false, refresh)
        end
    },
    Sleeping = {
        none = "set_int_02_no_sleep",
        utility = "set_int_02_sleep", prestige = "set_int_02_sleep2", premier = "set_int_02_sleep3",
        Set = function(sleep, color, refresh)
            m.DoomsdayFacility.Sleeping.Clear(false)
            m.SetIplPropState(m.DoomsdayFacility.interiorId, sleep, true, refresh)
            SetInteriorPropColor(m.DoomsdayFacility.interiorId, sleep, color)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.DoomsdayFacility.interiorId, {m.DoomsdayFacility.Sleeping.none, m.DoomsdayFacility.Sleeping.utility, m.DoomsdayFacility.Sleeping.prestige, m.DoomsdayFacility.Sleeping.premier}, false, refresh)
        end
    },
    Security = {
        off = "set_int_02_no_security", on = "set_int_02_security",
        Set = function(security, color, refresh)
            m.DoomsdayFacility.Security.Clear(false)
            m.SetIplPropState(m.DoomsdayFacility.interiorId, security, true, refresh)
            SetInteriorPropColor(m.DoomsdayFacility.interiorId, security, color)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.DoomsdayFacility.interiorId, {m.DoomsdayFacility.Security.off, m.DoomsdayFacility.Security.on}, false, refresh)
        end
    },
    Cannon = {
        off = "set_int_02_no_cannon", on = "set_int_02_cannon",
        Set = function(cannon, color, refresh)
            m.DoomsdayFacility.Cannon.Clear(false)
            m.SetIplPropState(m.DoomsdayFacility.interiorId, cannon, true, refresh)
            SetInteriorPropColor(m.DoomsdayFacility.interiorId, cannon, color)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.DoomsdayFacility.interiorId, {m.DoomsdayFacility.Cannon.off, m.DoomsdayFacility.Cannon.on}, false, refresh)
        end
    },
    PrivacyGlass = {
        controlModelHash = GetHashKey("xm_prop_x17_tem_control_01"),
        Bedroom = {
            Enable = function(state)
                local handle = GetClosestObjectOfType(367.99, 4827.745, -59.0, 1.0, GetHashKey("xm_prop_x17_l_glass_03"), false, false, false)

                if state then
                    if handle == 0 then
                        local model = GetHashKey("xm_prop_x17_l_glass_03")
                        RequestModel(model)
                        while not HasModelLoaded(model) do
                            Wait(0)
                        end
                        
                        local privacyGlass = CreateObject(model, 367.99, 4827.745, -59.0, false, false, false)
                        SetEntityAsMissionEntity(privacyGlass, true, 0)
                        SetEntityCollision_2(privacyGlass, false, 0)
                        SetEntityInvincible(privacyGlass, true)
                        SetEntityAlpha(privacyGlass, 254, false)
                    end
                else
                    if handle ~= 0 then
                        SetEntityAsMissionEntity(handle, false, false)
                        DeleteEntity(handle)
                    end
                end
            end,

            Control = {
                position = {x = 372.115, y = 4827.504, z = -58.47},
                rotation = {x = 0.0, y = 0.0, z = 0.0},
                Enable = function(state)
                    local handle = GetClosestObjectOfType(m.DoomsdayFacility.PrivacyGlass.Bedroom.Control.position.x, m.DoomsdayFacility.PrivacyGlass.Bedroom.Control.position.y, m.DoomsdayFacility.PrivacyGlass.Bedroom.Control.position.z, 1.0, m.DoomsdayFacility.PrivacyGlass.controlModelHash, false, false, false)

                    if state then
                        if handle == 0 then
                            RequestModel(m.DoomsdayFacility.PrivacyGlass.controlModelHash)
                            while not HasModelLoaded(m.DoomsdayFacility.PrivacyGlass.controlModelHash) do
                                Wait(0)
                            end
                
                            local privacyGlass = CreateObjectNoOffset(m.DoomsdayFacility.PrivacyGlass.controlModelHash, m.DoomsdayFacility.PrivacyGlass.Bedroom.Control.position.x, m.DoomsdayFacility.PrivacyGlass.Bedroom.Control.position.y, m.DoomsdayFacility.PrivacyGlass.Bedroom.Control.position.z, false, false, false)
                            SetEntityRotation(privacyGlass, m.DoomsdayFacility.PrivacyGlass.Bedroom.Control.rotation.x, m.DoomsdayFacility.PrivacyGlass.Bedroom.Control.rotation.y, m.DoomsdayFacility.PrivacyGlass.Bedroom.Control.rotation.z, 2, true)
                            FreezeEntityPosition(privacyGlass, true)
                            SetEntityAsMissionEntity(privacyGlass, false, false)
                        end
                    else
                        if handle ~= 0 then
                            SetEntityAsMissionEntity(handle, false, false)
                            DeleteEntity(handle)
                        end
                    end
                end,
            }
        },
        Lounge = {
            Glasses = {
                {modelHash = GetHashKey("xm_prop_x17_l_door_glass_01"), entityHash = GetHashKey("xm_prop_x17_l_door_frame_01"), entityPos = {x = 359.22, y = 4846.043, z = -58.85}},
                {modelHash = GetHashKey("xm_prop_x17_l_door_glass_01"), entityHash = GetHashKey("xm_prop_x17_l_door_frame_01"), entityPos = {x = 369.066, y = 4846.273, z = -58.85}},
                {modelHash = GetHashKey("xm_prop_x17_l_glass_01"), entityHash = GetHashKey("xm_prop_x17_l_frame_01"), entityPos = {x = 358.843, y = 4845.103, z = -60.0}},
                {modelHash = GetHashKey("xm_prop_x17_l_glass_02"), entityHash = GetHashKey("xm_prop_x17_l_frame_02"), entityPos = {x = 366.309, y = 4847.281, z = -60.0}},
                {modelHash = GetHashKey("xm_prop_x17_l_glass_03"), entityHash = GetHashKey("xm_prop_x17_l_frame_03"), entityPos = {x = 371.194, y = 4841.27, z = -60.0}}
            },
            Enable = function(state)
                for key, glass in pairs(m.DoomsdayFacility.PrivacyGlass.Lounge.Glasses) do
                    local handle = GetClosestObjectOfType(glass.entityPos.x, glass.entityPos.y, glass.entityPos.z, 1.0, glass.modelHash, false, false, false)

                    if state then
                        if handle == 0 then
                            local entityToAttach = GetClosestObjectOfType(glass.entityPos.x, glass.entityPos.y, glass.entityPos.z, 1.0, glass.entityHash, false, false, false)

                            if entityToAttach ~= 0 then
                                RequestModel(glass.modelHash)
                                while not HasModelLoaded(glass.modelHash) do
                                    Wait(0)
                                end
                                
                                local privacyGlass = CreateObject(glass.modelHash, glass.entityPos.x, glass.entityPos.y, glass.entityPos.z, false, false, false)
                                SetEntityAsMissionEntity(privacyGlass, true, false)
                                SetEntityCollision_2(privacyGlass, false, 0)
                                SetEntityInvincible(privacyGlass, true)
                                SetEntityAlpha(privacyGlass, 254, false)
                                AttachEntityToEntity(privacyGlass, entityToAttach, -1, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0, 0, 0, 0, 2, 1)
                            end
                        end
                    else
                        if handle ~= 0 then
                            SetEntityAsMissionEntity(handle, false, false)
                            DeleteEntity(handle)
                        end
                    end
                end
            end,
            
            Control = {
                position = {x = 367.317, y = 4846.729, z = -58.448},
                rotation = {x = 0.0, y = 0.0, z = -16.0},
                Enable = function(state)
                    local handle = GetClosestObjectOfType(m.DoomsdayFacility.PrivacyGlass.Lounge.Control.position.x, m.DoomsdayFacility.PrivacyGlass.Lounge.Control.position.y, m.DoomsdayFacility.PrivacyGlass.Lounge.Control.position.z, 1.0, m.DoomsdayFacility.PrivacyGlass.controlModelHash, false, false, false)

                    if state then
                        if handle == 0 then
                            RequestModel(m.DoomsdayFacility.PrivacyGlass.controlModelHash)
                            while not HasModelLoaded(m.DoomsdayFacility.PrivacyGlass.controlModelHash) do
                                Wait(0)
                            end
                
                            local privacyGlass = CreateObjectNoOffset(m.DoomsdayFacility.PrivacyGlass.controlModelHash, m.DoomsdayFacility.PrivacyGlass.Lounge.Control.position.x, m.DoomsdayFacility.PrivacyGlass.Lounge.Control.position.y, m.DoomsdayFacility.PrivacyGlass.Lounge.Control.position.z, false, false, false)
                            SetEntityRotation(privacyGlass, m.DoomsdayFacility.PrivacyGlass.Lounge.Control.rotation.x, m.DoomsdayFacility.PrivacyGlass.Lounge.Control.rotation.y, m.DoomsdayFacility.PrivacyGlass.Lounge.Control.rotation.z, 2, true)
                            FreezeEntityPosition(privacyGlass, true)
                            SetEntityAsMissionEntity(privacyGlass, false, false)
                        end
                    else
                        if handle ~= 0 then
                            SetEntityAsMissionEntity(handle, false, false)
                            DeleteEntity(handle)
                        end
                    end
                end,
            }
        }
    },
    Details = {
        KhanjaliParts = {A = "Set_Int_02_Parts_Panther1", B = "Set_Int_02_Parts_Panther2", C = "Set_Int_02_Parts_Panther3"},
        RiotParts = {A = "Set_Int_02_Parts_Riot1", B = "Set_Int_02_Parts_Riot2", C = "Set_Int_02_Parts_Riot3"},
        ChenoParts = {A = "Set_Int_02_Parts_Cheno1", B = "Set_Int_02_Parts_Cheno2", C = "Set_Int_02_Parts_Cheno3"},
        ThrusterParts = {A = "Set_Int_02_Parts_Thruster1", B = "Set_Int_02_Parts_Thruster2", C = "Set_Int_02_Parts_Thruster3"},
        AvengerParts = {A = "Set_Int_02_Parts_Avenger1", B = "Set_Int_02_Parts_Avenger2", C = "Set_Int_02_Parts_Avenger3"},
        
        Outfits = {
            paramedic = "Set_Int_02_outfit_paramedic", morgue = "Set_Int_02_outfit_morgue", serverFarm = "Set_Int_02_outfit_serverfarm",
            iaa = "Set_Int_02_outfit_iaa", stealAvenger = "Set_Int_02_outfit_steal_avenger", foundry = "Set_Int_02_outfit_foundry",
            riot = "Set_Int_02_outfit_riot_van", stromberg = "Set_Int_02_outfit_stromberg", submarine = "Set_Int_02_outfit_sub_finale",
            predator = "Set_Int_02_outfit_predator", khanjali = "Set_Int_02_outfit_khanjali", volatol = "Set_Int_02_outfit_volatol"
        },

        Trophies = {
            eagle = "set_int_02_trophy1", iaa = "set_int_02_trophy_iaa", submarine = "set_int_02_trophy_sub",
            SetColor = function(color, refresh)
                SetInteriorPropColor(m.DoomsdayFacility.interiorId, "set_int_02_trophy_sub", color)
                if refresh then RefreshInterior(m.DoomsdayFacility.interiorId) end
            end
        },

        Clutter = {A = "set_int_02_clutter1", B = "set_int_02_clutter2", C = "set_int_02_clutter3", D = "set_int_02_clutter4", E = "set_int_02_clutter5"},

        crewEmblem = "set_int_02_crewemblem",

        Enable = function(details, state, refresh)
            m.SetIplPropState(m.DoomsdayFacility.interiorId, details, state, refresh)
        end
    },

    LoadDefault = function()
        m.DoomsdayFacility.Ipl.Exterior.Load()
        
    end
}
