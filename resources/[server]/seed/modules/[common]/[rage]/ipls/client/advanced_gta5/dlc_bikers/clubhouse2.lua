--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.BikerClubhouse2 = {
    interiorId = 246529,
    Ipl = {
        Interior = {
            ipl = "bkr_biker_interior_placement_interior_1_biker_dlc_int_02_milo",
            Load = function() m.EnableIpl(m.BikerClubhouse2.Ipl.Interior.ipl, true) end,
            Remove = function() m.EnableIpl(m.BikerClubhouse2.Ipl.Interior.ipl, false) end
        },
    },
    Walls = {
        brick = "walls_01", plain = "walls_02",
        Color = {
            greenAndGray = 1,
            multicolor = 2,
            orangeAndGray = 3,
            blue = 4,
            lightBlueAndSable = 5,
            greenAndRed = 6,
            yellowAndGray = 7,
            red = 8,
            fuchsiaAndGray = 9
        },
        Set = function(walls, color, refresh)
            if color == nil then color = 0 end
            m.BikerClubhouse2.Walls.Clear(false)
            m.SetIplPropState(m.BikerClubhouse2.interiorId, walls, true, refresh)
            SetInteriorPropColor(m.BikerClubhouse2.interiorId, walls, color)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse2.interiorId, {m.BikerClubhouse2.Walls.brick, m.BikerClubhouse2.Walls.plain}, false, refresh)
        end
    },
    LowerWalls = {
        default = "lower_walls_default",
        SetColor = function(color, refresh)
            m.SetIplPropState(m.BikerClubhouse2.interiorId, m.BikerClubhouse2.LowerWalls.default, true, refresh)
            SetInteriorPropColor(m.BikerClubhouse2.interiorId, m.BikerClubhouse2.LowerWalls.default, color)
        end,
    },
    Furnitures = {
        A = "furnishings_01", B = "furnishings_02",
        Color = {
            turquoise = 0,
            darkBrown = 1,
            brown = 2,
            brown2 = 4,
            gray = 5,
            red = 6,
            darkGray = 7,
            black = 8,
            red2 = 9
        },
        Set = function(furn, color, refresh)
            if color == nil then color = 0 end
            m.BikerClubhouse2.Furnitures.Clear(false)
            m.SetIplPropState(m.BikerClubhouse2.interiorId, furn, true, refresh)
            SetInteriorPropColor(m.BikerClubhouse2.interiorId, furn, color)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse2.interiorId, {m.BikerClubhouse2.Furnitures.A, m.BikerClubhouse2.Furnitures.B}, false, refresh)
        end
    },
    Decoration = {
        A = "decorative_01", B = "decorative_02",
        Set = function(deco, refresh)
            m.BikerClubhouse2.Decoration.Clear(false)
            m.SetIplPropState(m.BikerClubhouse2.interiorId, deco, true, refresh)
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse2.interiorId, {m.BikerClubhouse2.Decoration.A, m.BikerClubhouse2.Decoration.B}, false, refresh)
        end
    },
    Mural = {
        none = "", death1 = "mural_01", cityColor1 = "mural_02", death2 = "mural_03", cityColor2 = "mural_04",
        graffitis = "mural_05", cityColor3 = "mural_06", cityColor4 = "mural_07", cityBlack = "mural_08",
        death3 = "mural_09",
        Set = function(mural, refresh)
            m.BikerClubhouse2.Mural.Clear(false)
            if mural ~= "" then
                m.SetIplPropState(m.BikerClubhouse2.interiorId, mural, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerClubhouse2.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse2.interiorId, {m.BikerClubhouse2.Mural.death1, m.BikerClubhouse2.Mural.cityColor1, m.BikerClubhouse2.Mural.death2, m.BikerClubhouse2.Mural.cityColor2,
            m.BikerClubhouse2.Mural.graffitis, m.BikerClubhouse2.Mural.cityColor3, m.BikerClubhouse2.Mural.cityColor4, m.BikerClubhouse2.Mural.cityBlack, m.BikerClubhouse2.Mural.death3}, false, refresh)
        end
    },
    GunLocker = {
        on = "gun_locker", off = "no_gun_locker",
        Set = function(locker, refresh)
            m.BikerClubhouse2.GunLocker.Clear(false)
            if locker ~= "" then m.SetIplPropState(m.BikerClubhouse2.interiorId, locker, true, refresh) end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse2.interiorId, {m.BikerClubhouse2.GunLocker.on, m.BikerClubhouse2.GunLocker.off}, false, refresh)
        end
    },
    ModBooth = {
        none = "", on = "mod_booth", off = "no_mod_booth",
        Set = function(mod, refresh)
            m.BikerClubhouse2.ModBooth.Clear(false)
            if mod ~= "" then
                m.SetIplPropState(m.BikerClubhouse2.interiorId, mod, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerClubhouse2.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse2.interiorId, {m.BikerClubhouse2.ModBooth.on, m.BikerClubhouse2.ModBooth.off}, false, refresh)
        end
    },
    Meth = {
        none = "", stage1 = "meth_small", stage2 = {"meth_small", "meth_medium"}, stage3 = {"meth_small", "meth_medium", "meth_large"},
        Set = function(stage, refresh)
            m.BikerClubhouse2.Meth.Clear(false)
            if stage ~= "" then
                m.SetIplPropState(m.BikerClubhouse2.interiorId, stage, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerClubhouse2.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse2.interiorId, {m.BikerClubhouse2.Meth.stage1, m.BikerClubhouse2.Meth.stage2, m.BikerClubhouse2.Meth.stage3}, false, refresh)
        end
    },
    Cash = {
        none = "", stage1 = "cash_small", stage2 = {"cash_small", "cash_medium"}, stage3 = {"cash_small", "cash_medium", "cash_large"},
        Set = function(stage, refresh)
            m.BikerClubhouse2.Cash.Clear(false)
            if stage ~= "" then
                m.SetIplPropState(m.BikerClubhouse2.interiorId, stage, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerClubhouse2.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse2.interiorId, {m.BikerClubhouse2.Cash.stage1, m.BikerClubhouse2.Cash.stage2, m.BikerClubhouse2.Cash.stage3}, false, refresh)
        end
    },
    Weed = {
        none = "", stage1 = "weed_small", stage2 = {"weed_small", "weed_medium"}, stage3 = {"weed_small", "weed_medium", "weed_large"},
        Set = function(stage, refresh)
            m.BikerClubhouse2.Weed.Clear(false)
            if stage ~= "" then
                m.SetIplPropState(m.BikerClubhouse2.interiorId, stage, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerClubhouse2.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse2.interiorId, {m.BikerClubhouse2.Weed.stage1, m.BikerClubhouse2.Weed.stage2, m.BikerClubhouse2.Weed.stage3}, false, refresh)
        end
    },
    Coke = {
        none = "", stage1 = "coke_small", stage2 = {"coke_small", "coke_medium"}, stage3 = {"coke_small", "coke_medium", "coke_large"},
        Set = function(stage, refresh)
            m.BikerClubhouse2.Coke.Clear(false)
            if stage ~= "" then
                m.SetIplPropState(m.BikerClubhouse2.interiorId, stage, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerClubhouse2.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse2.interiorId, {m.BikerClubhouse2.Coke.stage1, m.BikerClubhouse2.Coke.stage2, m.BikerClubhouse2.Coke.stage3}, false, refresh)
        end
    },
    Counterfeit = {
        none = "", stage1 = "counterfeit_small", stage2 = {"counterfeit_small", "counterfeit_medium"}, stage3 = {"counterfeit_small", "counterfeit_medium", "counterfeit_large"},
        Set = function(stage, refresh)
            m.BikerClubhouse2.Counterfeit.Clear(false)
            if stage ~= "" then
                m.SetIplPropState(m.BikerClubhouse2.interiorId, stage, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerClubhouse2.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse2.interiorId, {m.BikerClubhouse2.Counterfeit.stage1, m.BikerClubhouse2.Counterfeit.stage2, m.BikerClubhouse2.Counterfeit.stage3}, false, refresh)
        end
    },
    Documents = {
        none = "", stage1 = "id_small", stage2 = {"id_small", "id_medium"}, stage3 = {"id_small", "id_medium", "id_large"},
        Set = function(stage, refresh)
            m.BikerClubhouse2.Documents.Clear(false)
            if stage ~= "" then
                m.SetIplPropState(m.BikerClubhouse2.interiorId, stage, true, refresh)
            else
                if refresh then RefreshInterior(m.BikerClubhouse2.interiorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.BikerClubhouse2.interiorId, {m.BikerClubhouse2.Documents.stage1, m.BikerClubhouse2.Documents.stage2, m.BikerClubhouse2.Documents.stage3}, false, refresh)
        end
    },

    LoadDefault = function()
        m.BikerClubhouse2.Ipl.Interior.Load()
        
        m.BikerClubhouse2.Walls.Set(m.BikerClubhouse2.Walls.brick, m.BikerClubhouse2.Walls.Color.red)
        m.BikerClubhouse2.LowerWalls.SetColor(m.BikerClubhouse2.Walls.Color.red)

        m.BikerClubhouse2.Furnitures.Set(m.BikerClubhouse2.Furnitures.B, m.BikerClubhouse2.Furnitures.Color.black)
        m.BikerClubhouse2.Decoration.Set(m.BikerClubhouse2.Decoration.B)
        m.BikerClubhouse2.Mural.Set(m.BikerClubhouse2.Mural.death3)

        m.BikerClubhouse2.ModBooth.Set(m.BikerClubhouse2.ModBooth.off)
        m.BikerClubhouse2.GunLocker.Set(m.BikerClubhouse2.GunLocker.off)

        m.BikerClubhouse2.Meth.Set(m.BikerClubhouse2.Meth.none)
        m.BikerClubhouse2.Cash.Set(m.BikerClubhouse2.Cash.none)
        m.BikerClubhouse2.Coke.Set(m.BikerClubhouse2.Coke.none)
        m.BikerClubhouse2.Weed.Set(m.BikerClubhouse2.Weed.none)
        m.BikerClubhouse2.Counterfeit.Set(m.BikerClubhouse2.Counterfeit.none)
        m.BikerClubhouse2.Documents.Set(m.BikerClubhouse2.Documents.none)
        
        RefreshInterior(m.BikerClubhouse2.interiorId)
    end
}
