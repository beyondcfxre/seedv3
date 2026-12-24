--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('rage-menu')

local Grid = {
    Background = { Dictionary = "commonmenu", Texture = "gradient_bgd", Y = 4, Width = 431, Height = 200 },
    Grid = { Dictionary = "pause_menu_pages_char_mom_dad", Texture = "nose_grid", X = 115.5, Y = 47.5, Width = 200, Height = 100 },
    Text = {
        Top = { X = 215.5, Y = 15, Scale = 0.35 },
        Bottom = { X = 215.5, Y = 250, Scale = 0.35 },
        Left = { X = 57.75, Y = 130, Scale = 0.35 },
        Right = { X = 373.25, Y = 130, Scale = 0.35 }
    }
}

local weaponsData = {
    [`WEAPON_FIREEXTINGUISHER`] = {
        base = { "mpweaponsunusedfornow", "w_am_fire_exting" },
        silhouette = { "mpweaponsunusedfornow", "w_am_fire_exting_silhouette" }
    },
    [`WEAPON_PETROLCAN`] = {
        base = { "mpweaponsunusedfornow", "w_am_jerrycan" },
        silhouette = { "mpweaponsunusedfornow", "w_am_jerrycan_silhouette" }
    },
    [`GADGET_PARACHUTE`] = {
        base = { "mpweaponsunusedfornow", "w_am_parachute" },
        silhouette = { "mpweaponsunusedfornow", "w_am_parachute_silhouette" }
    },
    [`WEAPON_MOLOTOV`] = {
        base = { "mpweaponsunusedfornow", "w_ex_molotov" },
        silhouette = { "mpweaponsunusedfornow", "w_ex_molotov_silhouette" }
    },
    [`WEAPON_BAT`] = {
        base = { "mpweaponsunusedfornow", "w_me_bat" },
        silhouette = { "mpweaponsunusedfornow", "w_me_bat" }
    },
    [`WEAPON_CROWBAR`] = {
        base = { "mpweaponsunusedfornow", "w_me_crowbar" },
        silhouette = { "mpweaponsunusedfornow", "w_me_crowbar_silhouette" }
    },
    [`WEAPON_GOLFCLUB`] = {
        base = { "mpweaponsunusedfornow", "w_me_gclub" },
        silhouette = { "mpweaponsunusedfornow", "w_me_gclub_silhouette" }
    },
    [`WEAPON_HAMMER`] = {
        base = { "mpweaponsunusedfornow", "w_me_hammer" },
        silhouette = { "mpweaponsunusedfornow", "w_me_hammer_silhouette" }
    },
    [`WEAPON_KNIFE`] = {
        base = { "mpweaponsunusedfornow", "w_me_knife_01" },
        silhouette = { "mpweaponsunusedfornow", "w_me_knife_silhouette" }
    },
    [`WEAPON_NIGHTSTICK`] = {
        base = { "mpweaponsunusedfornow", "w_me_nightstick" },
        silhouette = { "mpweaponsunusedfornow", "w_me_nightstick_silhouette" }
    },
    [`WEAPON_WRENCH`] = {
        base = { "mpweaponsunusedfornow", "w_me_wrench" },
        silhouette = { "mpweaponsunusedfornow", "w_me_wrench_silhouette" }
    },
    [`WEAPON_SMOKEGRENADE`] = {
        base = { "mpweaponscommon", "w_ex_grenadesmoke" },
        silhouette = { "mpweaponscommon", "w_ex_grenadesmoke_silhouette" }
    },
    [`WEAPON_STICKYBOMB`] = {
        base = { "mpweaponscommon", "w_ex_pe" },
        silhouette = { "mpweaponscommon", "w_ex_pe_silhouette" }
    },
    [`WEAPON_RPG`] = {
        base = { "mpweaponscommon", "w_lr_rpg" },
        silhouette = { "mpweaponscommon", "w_lr_rpg_silhouette" }
    },
    [`WEAPON_PISTOL`] = {
        base = { "mpweaponsgang1", "w_pi_pistol_silhouette_overlay" },
        components = {
            ["component_pistol_clip_01"] = "w_pi_pistol_mag1_silhouette",
            ["component_pistol_clip_02"] = "w_pi_pistol_mag2_silhouette",
            ["component_at_pi_supp_02"] = "w_pi_pistol_supp_silhouette",
            ["component_at_pi_flsh"] = "w_pi_pistol_flash_silhouette"
        }
    },
    [`weapon_pumpshotgun`] = {
        base = { "mpweaponscommon", "w_sg_pumpshotgun_silhouette_overlay" },
        components = {
            ["component_at_ar_flsh"] = "w_sg_pumpshotgun_flash_silhouette",
            ["component_at_sr_supp"] = "w_sg_pumpshotgun_supp_silhouette"
        }
    },
    [`weapon_microsmg`] = {
        base = { "mpweaponscommon", "w_sb_microsmg_silhouette_overlay" },
        components = {
            ["component_at_pi_flsh"] = "w_sb_microsmg_flash_silhouette",
            ["component_microsmg_clip_01"] = "w_sb_microsmg_mag1_silhouette",
            ["component_microsmg_clip_02"] = "w_sb_microsmg_mag2_silhouette",
            ["component_at_scope_macro"] = "w_sb_microsmg_scope_silhouette",
            ["component_at_ar_supp_02"] = "w_sb_microsmg_supp_silhouette"
        }
    },
    [`weapon_smg`] = {
        base = { "mpweaponsgang0", "w_sb_smg_silhouette_overlay" },
        components = {
            ["component_at_ar_flsh"] = "w_sb_smg_flash_silhouette",
            ["component_smg_clip_01"] = "w_sb_smg_mag1_silhouette",
            ["component_smg_clip_02"] = "w_sb_smg_mag2_silhouette",
            ["component_smg_clip_03"] = "",
            ["component_at_scope_macro_02"] = "w_sb_smg_scope_silhouette",
            ["component_at_pi_supp"] = "w_sb_smg_supp_silhouette"
        }
    },
    [`weapon_assaultrifle`] = {
        base = { "mpweaponsgang1", "w_ar_assaultrifle" },
        silhouette = { "mpweaponsgang1", "w_ar_assaultrifle_silhouette_overlay" },
        components = {
            ["component_assaultrifle_clip_01"] = "w_ar_assaultrifle_mag1_silhouette",
            ["component_assaultrifle_clip_02"] = "w_ar_assaultrifle_mag2_silhouette",
            ["component_assaultrifle_clip_03"] = "",
            ["component_at_ar_supp_02"] = "w_ar_assaultrifle_supp_silhouette",
            ["component_at_ar_flsh"] = "w_ar_assaultrifle_flash_silhouette",
            ["component_at_ar_afgrip"] = "w_ar_assaultrifle_grip_silhouette",
            ["component_at_scope_macro"] = "w_ar_assaultrifle_scope_silhouette"
        }
    },
    [`weapon_carbinerifle`] = {
        base = { "mpweaponsgang0", "w_ar_carbinerifle_silhouette_overlay" },
        components = {
            ["component_carbinerifle_clip_01"] = "w_ar_carbinerifle_mag1_silhouette",
            ["component_carbinerifle_clip_02"] = "w_ar_carbinerifle_mag2_silhouette",
            ["component_carbinerifle_clip_03"] = "",
            ["component_at_ar_supp"] = "w_ar_carbinerifle_supp_silhouette",
            ["component_at_ar_flsh"] = "w_ar_carbinerifle_flash_silhouette",
            ["component_at_ar_afgrip"] = "w_ar_carbinerifle_grip_silhouette",
            ["component_at_scope_medium"] = "w_ar_carbinerifle_scope_silhouette"
        }
    },
    [`weapon_sniperrifle`] = {
        base = { "mpweaponsgang0", "w_sr_sniperrifle_silhouette_overlay" },
        components = {
            ["component_at_scope_large"] = "w_sr_sniperrifle_scope_large_silhouette",
            ["component_at_scope_max"] = "w_sr_sniperrifle_scope_silhouette",
            ["component_at_ar_supp_02"] = "w_sr_sniperrifle_supp_silhouette"
        }
    },
    [`weapon_stungun`] = {
        base = { "mpweaponsgang0", "w_pi_stungun_silhouette" }
    }
}

local function GetWeaponSprite(weaponHash, silhouette)
    local weapon = SEED.GetWeapons(weaponHash)
    local weaponOverride = weaponsData[weaponHash]

    local weaponModel = weapon.modelHashKey
    local hasComponent = Utils.Table.Length(weapon.components) > 0

    local txd, txn = "", ""

    if weaponOverride then
        txd, txn = weaponOverride.base[1], weaponOverride.base[2]
    elseif weapon then
        txd, txn = weapon.base[1], weapon.base[2]
    end

    return { txd = txd, txn = txn }
end

function m.WeaponPanel(Weapon, Components, Title)
    local CurrentMenu = m.CurrentMenu
    if not CurrentMenu then return end

    if weaponsData[Weapon] then
        local weaponData = weaponsData[Weapon]

        m.RenderSprite(weaponData.base[1], weaponData.base[2], CurrentMenu.X + 85.5 + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Grid.Grid.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 300.0, 150.0, 0.0, 255, 255, 255, 255)
        m.RenderText(Title or "", CurrentMenu.X + Grid.Text.Top.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Grid.Text.Top.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, Grid.Text.Top.Scale, 245, 245, 245, 255, m.Enums.ALIGNMENT_CENTER)

        if Components then
            for i = 1, #Components, 1 do
                if weaponData.components and weaponData.components[i] then
                    m.RenderSprite(weaponData.base[1], weaponData.components[i], CurrentMenu.X + 85.5 + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Grid.Grid.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 300.0, 150.0, 0.0, 255, 0, 0, 255)
                end
            end
        end
    end

    m.RenderSprite(Grid.Background.Dictionary, Grid.Background.Texture, CurrentMenu.X, CurrentMenu.Y + Grid.Background.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Grid.Background.Width + CurrentMenu.WidthOffset, Grid.Background.Height)
    m.ItemOffset = m.ItemOffset + Grid.Background.Height + Grid.Background.Y
end