--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.BikerClubhouse1 = {
    interiorId = 246273,
    Ipl = {
        Interior = {
            ipl = "bkr_biker_interior_placement_interior_0_biker_dlc_int_01_milo",
            Load = function() m.EnableIpl(m.BikerClubhouse1.Ipl.Interior.ipl, true) end,
            Remove = function() m.EnableIpl(m.BikerClubhouse1.Ipl.Interior.ipl, false) end
        },
    },
    Walls = {
        brick = "walls_01", plain = "walls_02",
        Color = {
            sable = 0,
            yellowGray = 1,
            red = 2,
            brown = 3,
            yellow = 4,
            lightYellow = 5,
            lightYellowGray = 6,
            lightGray = 7,
            orange = 8,
            gray = 9
        },
        Set = function(walls, color, refresh)
            if color == nil then color = 0 end
            m.BikerClubhouse1.Walls.Clear(false)
            m.SetIplPropState(m.BikerClubhouse1.interiorId, walls, true, refresh)
            SetInteriorPropColor(m.BikerClubhouse1.interiorId, walls, color)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse1.interiorId, {m.BikerClubhouse1.Walls.brick, m.BikerClubhouse1.Walls.plain}, false, refresh)
        end
    },
    Furnitures = {
        A = "furnishings_01", B = "furnishings_02",
        Set = function(furn, color, refresh)
            if color == nil then color = 0 end
            m.BikerClubhouse1.Furnitures.Clear(false)
            m.SetIplPropState(m.BikerClubhouse1.interiorId, furn, true, refresh)
            SetInteriorPropColor(m.BikerClubhouse1.interiorId, furn, color)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse1.interiorId, {m.BikerClubhouse1.Furnitures.A, m.BikerClubhouse1.Furnitures.B}, false, refresh)
        end
    },
    Decoration = {
        A = "decorative_01", B = "decorative_02",
        Set = function(deco, refresh)
            m.BikerClubhouse1.Decoration.Clear(false)
            m.SetIplPropState(m.BikerClubhouse1.interiorId, deco, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse1.interiorId, {m.BikerClubhouse1.Decoration.A, m.BikerClubhouse1.Decoration.B}, false, refresh)
        end
    },
    Mural = {
        none = "", rideFree = "mural_01", mods = "mural_02", brave = "mural_03", fist = "mural_04",
        forest = "mural_05", mods2 = "mural_06", rideForever = "mural_07", heart = "mural_08",
        route68 = "mural_09",
        Set = function(mural, refresh)
            m.BikerClubhouse1.Mural.Clear(false)
            if mural ~= "" then
                m.SetIplPropState(m.BikerClubhouse1.interiorId, mural, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerClubhouse1.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse1.interiorId, {m.BikerClubhouse1.Mural.rideFree, m.BikerClubhouse1.Mural.mods, m.BikerClubhouse1.Mural.brave, m.BikerClubhouse1.Mural.fist,
            m.BikerClubhouse1.Mural.forest, m.BikerClubhouse1.Mural.mods2, m.BikerClubhouse1.Mural.rideForever, m.BikerClubhouse1.Mural.heart, m.BikerClubhouse1.Mural.route68}, false, refresh)
        end
    },
    GunLocker = {
        none = "", on = "gun_locker", off = "no_gun_locker",
        Set = function(locker, refresh)
            m.BikerClubhouse1.GunLocker.Clear(false)
            if locker ~= "" then
                m.SetIplPropState(m.BikerClubhouse1.interiorId, locker, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerClubhouse1.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse1.interiorId, {m.BikerClubhouse1.GunLocker.on, m.BikerClubhouse1.GunLocker.off}, false, refresh)
        end
    },
    ModBooth = {
        none = "", on = "mod_booth", off = "no_mod_booth",
        Set = function(mod, refresh)
            m.BikerClubhouse1.ModBooth.Clear(false)
            if mod ~= "" then
                m.SetIplPropState(m.BikerClubhouse1.interiorId, mod, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerClubhouse1.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse1.interiorId, {m.BikerClubhouse1.ModBooth.on, m.BikerClubhouse1.ModBooth.off}, false, refresh)
        end
    },
    Meth = {
        none = "", stage1 = "meth_stash1", stage2 = {"meth_stash1", "meth_stash2"}, stage3 = {"meth_stash1", "meth_stash2", "meth_stash3"},
        Set = function(stage, refresh)
            m.BikerClubhouse1.Meth.Clear(false)
            if stage ~= "" then
                m.SetIplPropState(m.BikerClubhouse1.interiorId, stage, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerClubhouse1.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse1.interiorId, {m.BikerClubhouse1.Meth.stage1, m.BikerClubhouse1.Meth.stage2, m.BikerClubhouse1.Meth.stage3}, false, refresh)
        end
    },
    Cash = {
        none = "", stage1 = "cash_stash1", stage2 = {"cash_stash1", "cash_stash2"}, stage3 = {"cash_stash1", "cash_stash2", "cash_stash3"},
        Set = function(stage, refresh)
            m.BikerClubhouse1.Cash.Clear(false)
            if stage ~= "" then
                m.SetIplPropState(m.BikerClubhouse1.interiorId, stage, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerClubhouse1.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse1.interiorId, {m.BikerClubhouse1.Cash.stage1, m.BikerClubhouse1.Cash.stage2, m.BikerClubhouse1.Cash.stage3}, false, refresh)
        end
    },
    Weed = {
        none = "", stage1 = "weed_stash1", stage2 = {"weed_stash1", "weed_stash2"}, stage3 = {"weed_stash1", "weed_stash2", "weed_stash3"},
        Set = function(stage, refresh)
            m.BikerClubhouse1.Weed.Clear(false)
            if stage ~= "" then
                m.SetIplPropState(m.BikerClubhouse1.interiorId, stage, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerClubhouse1.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse1.interiorId, {m.BikerClubhouse1.Weed.stage1, m.BikerClubhouse1.Weed.stage2, m.BikerClubhouse1.Weed.stage3}, false, refresh)
        end
    },
    Coke = {
        none = "", stage1 = "coke_stash1", stage2 = {"coke_stash1", "coke_stash2"}, stage3 = {"coke_stash1", "coke_stash2", "coke_stash3"},
        Set = function(stage, refresh)
            m.BikerClubhouse1.Coke.Clear(false)
            if stage ~= "" then
                m.SetIplPropState(m.BikerClubhouse1.interiorId, stage, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerClubhouse1.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse1.interiorId, {m.BikerClubhouse1.Coke.stage1, m.BikerClubhouse1.Coke.stage2, m.BikerClubhouse1.Coke.stage3}, false, refresh)
        end
    },
    Counterfeit = {
        none = "", stage1 = "counterfeit_stash1", stage2 = {"counterfeit_stash1", "counterfeit_stash2"}, stage3 = {"counterfeit_stash1", "counterfeit_stash2", "counterfeit_stash3"},
        Set = function(stage, refresh)
            m.BikerClubhouse1.Counterfeit.Clear(false)
            if stage ~= "" then
                m.SetIplPropState(m.BikerClubhouse1.interiorId, stage, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerClubhouse1.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse1.interiorId, {m.BikerClubhouse1.Counterfeit.stage1, m.BikerClubhouse1.Counterfeit.stage2, m.BikerClubhouse1.Counterfeit.stage3}, false, refresh)
        end
    },
    Documents = {
        none = "", stage1 = "id_stash1", stage2 = {"id_stash1", "id_stash2"}, stage3 = {"id_stash1", "id_stash2", "id_stash3"},
        Set = function(stage, refresh)
            m.BikerClubhouse1.Documents.Clear(false)
            if stage ~= "" then
                m.SetIplPropState(m.BikerClubhouse1.interiorId, stage, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerClubhouse1.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse1.interiorId, {m.BikerClubhouse1.Documents.stage1, m.BikerClubhouse1.Documents.stage2, m.BikerClubhouse1.Documents.stage3}, false, refresh)
        end
    },

    LoadDefault = function()
        m.BikerClubhouse1.Ipl.Interior.Load()
        
        m.BikerClubhouse1.Walls.Set(m.BikerClubhouse1.Walls.plain, m.BikerClubhouse1.Walls.Color.brown)

        m.BikerClubhouse1.Furnitures.Set(m.BikerClubhouse1.Furnitures.A, 3)
        m.BikerClubhouse1.Decoration.Set(m.BikerClubhouse1.Decoration.A)
        m.BikerClubhouse1.Mural.Set(m.BikerClubhouse1.Mural.rideFree)

        m.BikerClubhouse1.ModBooth.Set(m.BikerClubhouse1.ModBooth.none)
        m.BikerClubhouse1.GunLocker.Set(m.BikerClubhouse1.GunLocker.none)

        m.BikerClubhouse1.Meth.Set(m.BikerClubhouse1.Meth.none)
        m.BikerClubhouse1.Cash.Set(m.BikerClubhouse1.Cash.none)
        m.BikerClubhouse1.Coke.Set(m.BikerClubhouse1.Coke.none)
        m.BikerClubhouse1.Weed.Set(m.BikerClubhouse1.Weed.none)
        m.BikerClubhouse1.Counterfeit.Set(m.BikerClubhouse1.Counterfeit.none)
        m.BikerClubhouse1.Documents.Set(m.BikerClubhouse1.Documents.none)

        RefreshInterior(m.BikerClubhouse1.interiorId)
    end
}
