--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicCasino = m.PublicCasino

function PublicCasino.New(baseNode, label, insideCoords, chipsPedModel, chipsPedCoords, rouletteTables, blackjackTables, insideTrackScreens, insideTrackBigScreenCoords, holdemTables)
    local self = PublicCasino:Adopt(baseNode)
    self.label = label
    self.insideCoords = insideCoords
    self.chipsPedModel = chipsPedModel
    self.chipsPedCoords = chipsPedCoords
    self.rouletteTables = rouletteTables or {}
    self.blackjackTables = blackjackTables or {}
    self.holdemTables = holdemTables or {}
    self.insideTrackScreens = insideTrackScreens or {}
    self.insideTrackBigScreenCoords = insideTrackBigScreenCoords

    self:Spawn()

    return self
end

function PublicCasino:Spawn()
    m.SpawnCasinoChips(self)

    for i = 1, #self.rouletteTables do
        m.SpawnRouletteTable(self, i)
    end

    for i = 1, #self.blackjackTables do
        m.SpawnBlackjackTable(self, i)
    end

    for i = 1, #self.holdemTables do
        m.SpawnHoldemTable(self, i)
    end

    m.SpawnInsideTrackForCasino(self)
end

function PublicCasino:Destroy()
    PublicCasino.Super.Destroy(self)

    m.DestroyCasinoChips(self)

    for i = 1, #self.rouletteTables do
        m.DestroyRouletteTable(self, i)
    end

    for i = 1, #self.blackjackTables do
        m.DestroyBlackjackTable(self, i)
    end

    for i = 1, #self.holdemTables do
        m.DestroyHoldemTable(self, i)
    end

    m.DestroyInsideTrackForCasino(self)
end

function PublicCasino.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)

    local rouletteTables = {}
    for i = 1, #(clData.rouletteTables or {}) do
        local t = clData.rouletteTables[i]
        rouletteTables[i] = {
            model = t.model,
            coords = vector3(t.coords.x, t.coords.y, t.coords.z),
            heading = t.heading,
            pedModel = t.pedModel,
            pedVariation = t.pedVariation,
            spawn = t.spawn,
        }
    end

    local blackjackTables = {}
    for i = 1, #(clData.blackjackTables or {}) do
        local t = clData.blackjackTables[i]
        blackjackTables[i] = {
            model = t.model,
            coords = vector3(t.coords.x, t.coords.y, t.coords.z),
            heading = t.heading,
            spawn = t.spawn,
            pedModel = t.pedModel,
            pedVariation = t.pedVariation,
        }
    end

    local holdemTables = {}
    for i = 1, #(clData.holdemTables or {}) do
        local t = clData.holdemTables[i]
        holdemTables[i] = {
            model = t.model,
            coords = vector3(t.coords.x, t.coords.y, t.coords.z),
            heading = t.heading,
            spawn = t.spawn,
            pedModel = t.pedModel,
            pedVariation = t.pedVariation,
            smallBlind = t.smallBlind,
            bigBlind = t.bigBlind,
            minBuyIn = t.minBuyIn,
            maxBuyIn = t.maxBuyIn,
        }
    end

    local insideTrackScreens = {}
    for i = 1, #(clData.insideTrackScreens or {}) do
        insideTrackScreens[i] = vector3(clData.insideTrackScreens[i].x, clData.insideTrackScreens[i].y, clData.insideTrackScreens[i].z)
    end

    return PublicCasino.New(
        baseNode,
        clData.label,
        clData.insideCoords and vector3(clData.insideCoords.x, clData.insideCoords.y, clData.insideCoords.z) or nil,
        clData.chipsPedModel,
        clData.chipsPedCoords and vector4(clData.chipsPedCoords.x, clData.chipsPedCoords.y, clData.chipsPedCoords.z, clData.chipsPedCoords.w) or nil,
        rouletteTables,
        blackjackTables,
        insideTrackScreens,
        clData.insideTrackBigScreenCoords and vector3(clData.insideTrackBigScreenCoords.x, clData.insideTrackBigScreenCoords.y, clData.insideTrackBigScreenCoords.z) or nil,
        holdemTables
    )
end

m.PublicCasino = PublicCasino