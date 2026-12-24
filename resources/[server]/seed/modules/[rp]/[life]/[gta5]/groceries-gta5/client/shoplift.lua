--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("groceries-gta5")

local target = Modules.Get("target")

local netEventMod = Modules.Get("net-event")

local PublicGrocery = m.PublicGrocery

local isShoplifting = false

local SHOPLIFT_ANIM_SPEED <const> = 1.3
local SHOPLIFT_LOW_HEIGHT <const> = -0.3

local function shoplift(grocery, placementId, reachCoords, piece)
    local ped <const> = CPlayer().Ped
    local dict <const> = IsPedMale(ped) and "anim@am_hold_up@male" or "anim@am_hold_up@female"
    local anim <const> = reachCoords.z - GetEntityCoords(ped).z < SHOPLIFT_LOW_HEIGHT and "shoplift_low" or "shoplift_mid"

    isShoplifting = true

    local freeAnimDict <const> = GAME.RequestAnimDict(dict)

    TaskPlayAnim(ped, dict, anim, rageE.BlendSpeed.NORMAL_BLEND_IN, rageE.BlendSpeed.NORMAL_BLEND_OUT, -1, rageE.AF.UPPERBODY | rageE.AF.SECONDARY)
    Wait(0)
    SetEntityAnimSpeed(ped, dict, anim, SHOPLIFT_ANIM_SPEED)
    Wait(GetAnimDuration(dict, anim) * 1000 / SHOPLIFT_ANIM_SPEED)
    freeAnimDict()

    m:EmitServerCb("shoplift", function(errorKey, label, amount)
        if errorKey then
            GAME.Notification(i18n(errorKey))

            return
        end

        if not label then
            return
        end

        GAME.Notification(i18n("groceries_shoplift_success", amount > 1 and ("%dx %s"):format(amount, label) or label))
    end, grocery.id, placementId, piece)

    isShoplifting = false
end

local PIECE_DISTANCE <const> = 1.5
local PIECE_HINT_DISTANCE <const> = 3.0
local TOP_ROW_HEIGHT <const> = 0.03
local FACINGS <const> = {
    { axis = "x", side = 1.0 },
    { axis = "x", side = -1.0 },
    { axis = "y", side = 1.0 },
    { axis = "y", side = -1.0 },
}

local function updatePieceTarget(grocery, product, placementId, group)
    if product.targets[group] then
        product.targets[group]:Destroy()
        product.targets[group] = nil
    end

    if product.backTargets[group] then
        product.backTargets[group]:Destroy()
        product.backTargets[group] = nil
    end

    local placement <const> = m.ProductPlacements[placementId]
    local model <const> = placement.model
    local pieces <const> = m.PieceProps[model].pieces
    local min <const>, max <const> = GetModelDimensions(model)
    local facing = nil

    for _, piece in ipairs(pieces) do
        if piece.group == group and piece.facing then
            facing = FACINGS[piece.facing]

            break
        end
    end

    local axis <const> = facing and facing.axis or ((max.x - min.x) < (max.y - min.y) and "x" or "y")
    local along <const> = axis == "x" and "y" or "x"
    local side = facing and facing.side or 0.0
    local lowest = math.huge
    local highest = -math.huge
    local top = -math.huge

    for i, piece in ipairs(pieces) do
        if piece.group == group and product.objects[i] then
            lowest = math.min(lowest, piece.offset[along])
            highest = math.max(highest, piece.offset[along])
            top = math.max(top, piece.offset.z)

            if not facing then
                side = side + piece.offset[axis]
            end
        end
    end

    side = side > 0.0 and 1.0 or side < 0.0 and -1.0 or 0.0

    local middle <const> = (lowest + highest) / 2
    local front = nil
    local frontScore = nil

    for i, piece in ipairs(pieces) do
        if piece.group == group and product.objects[i] and piece.offset.z >= top - TOP_ROW_HEIGHT then
            local score <const> = piece.offset[axis] * side - math.abs(piece.offset[along] - middle)

            if not front or score > frontScore then
                front = i
                frontScore = score
            end
        end
    end

    if not front then
        return
    end

    local piece <const> = pieces[front]
    local object <const> = product.objects[front]
    local pieceProp <const> = m.PieceProps[model]
    local point <const> = pieceProp.points[group]
    local back <const> = pieceProp.backs and pieceProp.backs[group]
    local depth <const> = back and (point[axis] + back[axis]) / 2
    local unturned <const> = quat(placement.rotation.w, -placement.rotation.x, -placement.rotation.y, -placement.rotation.z)

    local function addTarget(offset, faceSide)
        local coords <const> = placement.coords + placement.rotation * offset
        local rise <const> = coords.z - GetEntityCoords(CPlayer().Ped).z
        local options <const> = {
            mode = "prompt",
            distance = math.max(piece.reach or 0.0, math.sqrt(PIECE_DISTANCE ^ 2 + rise ^ 2)),
            hintDistance = PIECE_HINT_DISTANCE,
            promptOffset = GetOffsetFromEntityGivenWorldCoords(object, coords.x, coords.y, coords.z),
        }
        local pieceTarget <const> = target.Entity(object, options)

        pieceTarget:AddOption(i18n("groceries_shoplift"), "hand"):on("select", function()
            shoplift(grocery, placementId, placement.coords + placement.rotation * piece.offset, front)
        end)

        pieceTarget:ShowWhen(function()
            local playerLocal <const> = unturned * (GetEntityCoords(CPlayer().Ped) - placement.coords)

            if isShoplifting or not facing and playerLocal[axis] * side < 0.0 then
                return false
            end

            if depth then
                local camLocal <const> = unturned * (GetFinalRenderedCamCoord() - placement.coords)

                if (camLocal[axis] - depth) * faceSide < 0.0 then
                    return false
                end
            end

            return playerLocal[along] >= lowest - PIECE_DISTANCE and playerLocal[along] <= highest + PIECE_DISTANCE
        end)

        return pieceTarget
    end

    product.targets[group] = addTarget(point, side)

    if back then
        product.backTargets[group] = addTarget(back, -side)
    end
end

local UP <const> = vec3(0.0, 0.0, 1.0)

local function spawnProductObject(model, placement, piece)
    local coords <const> = piece and placement.coords + placement.rotation * piece.origin or placement.coords
    local rotation <const> = piece and placement.rotation * quat(piece.turn, UP) or placement.rotation
    local object <const> = CreateObjectNoOffset(model, coords.x, coords.y, coords.z, false, false, false)

    SetEntityQuaternion(object, rotation.x, rotation.y, rotation.z, rotation.w)
    FreezeEntityPosition(object, true)

    return object
end

local PRODUCT_HIDE_RADIUS <const> = 0.01
local PRODUCT_RETRY_DELAY <const> = 500

local function getHideCoords(placement, isBuilding)
    if not isBuilding then
        return placement.coords
    end

    local boxMin <const>, boxMax <const> = GetModelDimensions(placement.model)

    return placement.coords + placement.rotation * ((boxMin + boxMax) / 2)
end

local function isMapProductShown(placement, isBuilding)
    if isBuilding then
        return HasModelLoaded(placement.model)
    end

    local coords <const> = placement.coords

    return GetClosestObjectOfType(coords.x, coords.y, coords.z, PRODUCT_HIDE_RADIUS, placement.model, false, false, false) ~= 0
end

local function showProduct(grocery, placementId)
    local placement <const> = m.ProductPlacements[placementId]
    local pieceProp <const> = m.PieceProps[placement.model]
    local product <const> = {
        objects = {},
        targets = {},
        backTargets = {},
        isShown = true,
    }
    local pending <const> = {}

    grocery.shownProducts[placementId] = product

    if pieceProp.base then
        pending[1] = { model = pieceProp.base }
    end

    for i, piece in ipairs(pieceProp.pieces) do
        pending[#pending + 1] = { model = piece.model, piece = i }
    end

    m:Thread(function()
        while product.isShown and not isMapProductShown(placement, pieceProp.isBuilding) do
            Wait(PRODUCT_RETRY_DELAY)
        end

        local coords <const> = getHideCoords(placement, pieceProp.isBuilding)

        product.hideCoords = coords

        if product.isShown and not pieceProp.base then
            CreateModelHideExcludingScriptObjects(coords.x, coords.y, coords.z, PRODUCT_HIDE_RADIUS, placement.model, true)
        end

        while product.isShown and #pending > 0 do
            local isLoading = false
            local filledGroups <const> = {}

            for k = #pending, 1, -1 do
                local entry <const> = pending[k]
                local taken <const> = entry.piece and grocery.takenPieces and grocery.takenPieces[placementId]

                if taken and taken[entry.piece] then
                    SetModelAsNoLongerNeeded(entry.model)
                    table.remove(pending, k)
                elseif entry.isRequested or IsModelInCdimage(entry.model) then
                    if not entry.isRequested then
                        entry.isRequested = true

                        RequestModel(entry.model)
                    end

                    if HasModelLoaded(entry.model) then
                        local object <const> = spawnProductObject(entry.model, placement, entry.piece and pieceProp.pieces[entry.piece])

                        if entry.piece then
                            SetEntityCollision(object, false, false)

                            product.objects[entry.piece] = object
                            filledGroups[pieceProp.pieces[entry.piece].group] = true
                        else
                            product.base = object

                            CreateModelHideExcludingScriptObjects(coords.x, coords.y, coords.z, PRODUCT_HIDE_RADIUS, placement.model, true)
                        end

                        SetModelAsNoLongerNeeded(entry.model)
                        table.remove(pending, k)
                    else
                        isLoading = true
                    end
                end
            end

            for group in pairs(filledGroups) do
                updatePieceTarget(grocery, product, placementId, group)
            end

            if #pending > 0 then
                Wait(isLoading and 0 or PRODUCT_RETRY_DELAY)
            end
        end

        for _, entry in ipairs(pending) do
            SetModelAsNoLongerNeeded(entry.model)
        end
    end)
end

local activeSplitGroceries = {}

local function loadSharedDataFile(relPath)
    local fullPath = ('%s/%s'):format(m:GetPath(), relPath)
    local source = LoadResourceFile(CURRENT_RESOURCE, fullPath)
    if not source then
        IO.Error(('groceries-gta5: missing %s'):format(fullPath))
        return
    end

    local chunk, err = load(source, '@' .. fullPath, 't')
    if not chunk then
        IO.Error(('groceries-gta5: failed to load %s: %s'):format(fullPath, err))
        return
    end

    chunk()
end

local function ensureShopliftData()
    if not m.PieceProps then
        loadSharedDataFile('shared/pieces.lua')
    end

    if not m.ProductPlacements then
        loadSharedDataFile('shared/placements.lua')
    end
end

local function releaseShopliftDataIfIdle()
    if next(activeSplitGroceries) == nil then
        m.PieceProps = nil
        m.ProductPlacements = nil
    end
end

function PublicGrocery:SplitProps()
    ensureShopliftData()
    activeSplitGroceries[self.id] = true

    local center <const> = self.npc.coords.xyz

    self.shownProducts = self.shownProducts or {}

    for placementId, placement in ipairs(m.ProductPlacements) do
        if not self.shownProducts[placementId] and #(placement.coords - center) < m.ShopliftGroceryDistance then
            showProduct(self, placementId)
        end
    end
end

function PublicGrocery:SetPropTaken(placementId, piece)
    self.takenPieces = self.takenPieces or {}
    self.takenPieces[placementId] = self.takenPieces[placementId] or {}
    self.takenPieces[placementId][piece] = true

    local product <const> = self.shownProducts and self.shownProducts[placementId]

    if not product or not product.objects[piece] then
        return
    end

    DeleteEntity(product.objects[piece])
    product.objects[piece] = nil

    updatePieceTarget(self, product, placementId, m.PieceProps[m.ProductPlacements[placementId].model].pieces[piece].group)
end

function PublicGrocery:RestoreHiddenProps()
    for placementId, product in pairs(self.shownProducts or {}) do
        local placement <const> = m.ProductPlacements[placementId]
        local coords <const> = product.hideCoords or placement.coords

        product.isShown = false

        for _, pieceTarget in pairs(product.targets) do
            pieceTarget:Destroy()
        end

        for _, pieceTarget in pairs(product.backTargets) do
            pieceTarget:Destroy()
        end

        for _, object in pairs(product.objects) do
            DeleteEntity(object)
        end

        if product.base then
            DeleteEntity(product.base)
        end

        RemoveModelHide(coords.x, coords.y, coords.z, PRODUCT_HIDE_RADIUS, placement.model, false)
    end

    self.shownProducts = nil
    self.takenPieces = nil

    if activeSplitGroceries[self.id] then
        activeSplitGroceries[self.id] = nil
        releaseShopliftDataIfIdle()
    end
end

netEventMod:OnNet("groceries:propStolen", function(groceryId, placementId, piece)
    m.GetGroceryById(groceryId):SetPropTaken(placementId, piece)
end)
