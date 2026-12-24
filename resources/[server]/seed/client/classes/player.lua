--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local Player = { }

Player.ID = PlayerId()
Player.ServerID = GetPlayerServerId(Player.ID)
Player.Name = GetPlayerName(Player.ID)
Player.Ped = 0

Player.Exist = false
Player.RoutingBucket = 0
Player.Coords = vector3(0.0, 0.0, 0.0)
Player.Rotation = vector3(0.0, 0.0, 0.0)
Player.Heading = 0.0
Player.Dead = false
Player.Health = 200
Player.Armor = 100
Player.Shooting = false
Player.Fighting = false
Player.OnFoot = true
Player.Weapon = `weapon_unarmed`

Player.InVehicle = false
Player.Vehicle = 0
Player.Seat = nil
Player.IsDriver = false
Player.IsEnteringVehicle = false
Player.IsExitingVehicle = false
Player.LastVehicleExit = 0

if IS_GTA5 then
    Player.Skin = {
        model = `player_zero`,
        head = {
            motherId = 1,
            fatherId = 1,
            shapeMix = 0.5,
            skinMix = 0.5
        },
        faceFeatures = { },
        headOverlays = { },
        components = { },
        props = { },
        extra = { },
        decorations = { }
    }
else
    Player.Skin = {
        model = `mp_male`
    }
end

Player.Flags = { }
Player.ResetFlags = { }

Player.GM = { }

Player.KnockedOut = false

Player.Init = true

function Player.Get(k)
    return Player[k]
end

function Player.Set(k, v)
    Player[k] = v
end

function Player.GetFlag(flag)
    if flag < 0 or flag >= E.PlayerFlagsNUM then
        return false
    end

    return Player.Flags[flag] == true
end

function Player.SetFlag(flag, value)
    if flag < 0 or flag >= E.PlayerFlagsNUM then
        return
    end

    if not value then
        Player.Flags[flag] = nil
        return
    end

    Player.Flags[flag] = true
end

function Player.GetResetFlag(flag)
    if flag < 0 or flag >= E.PlayerResetFlagsNUM then
        return false
    end

    return Utils.IsFlagThisFrame(Player.ResetFlags[flag])
end

function Player.SetResetFlag(flag, value)
    if flag < 0 or flag >= E.PlayerResetFlagsNUM then
        return
    end

    Player.ResetFlags[flag] = Utils.FlagNextFrame(Player.ResetFlags[flag], value)
end

local updatePlayer = nil

if IS_GTA5 then
    updatePlayer = function()
        local resetFlags <const> = Player.ResetFlags

        for flag = 0, E.PlayerResetFlagsNUM - 1 do
            local value <const> = resetFlags[flag]

            if value ~= nil then
                resetFlags[flag] = value ~= 2 and 2 or nil
            end
        end

        local PlayerPed = PlayerPedId()
        Player.Ped = PlayerPed

        local wasInVehicle = Player.InVehicle
        local lastVehicle = Player.Vehicle

        if DoesEntityExist(Player.Ped) and Player.Ped > 0 then
            Player.Exist = true
            local PlayerCoords = GetEntityCoords(Player.Ped, false)
            Player.Coords = PlayerCoords
            Player.Rotation = GetEntityRotation(Player.Ped, rageE.EulerRotOrder.YXZ)
            Player.Heading = GetEntityPhysicsHeading(Player.Ped)

            local wasDead = Player.Dead
            local PlayerDead = IsEntityDead(PlayerPed)
            Player.Dead = PlayerDead

            if wasDead ~= PlayerDead and PlayerDead then
                local data = {}

                local deathSource, deathCause = GetPedSourceOfDeath(PlayerPed), GetPedCauseOfDeath(PlayerPed)

                data.victimCoords = PlayerCoords
                data.deathCause = deathCause

                if deathSource ~= PlayerPed then
                    local killer = NetworkGetPlayerIndexFromPed(deathSource)

                    if killer and NetworkIsPlayerActive(killer) then
                        data.killedByPlayer = true
                        data.killer = killer
                        data.killerServerId = GetPlayerServerId(killer)
                        data.killerCoords = GetEntityCoords(GetPlayerPed(killer), false)
                        data.deathCause = deathCause
                        data.deathSource = deathSource
                    end
                end

                data.killedByPlayer = data.killer ~= nil

                SEED.Emit('playerDied', data)
            end

            Player.Health = GetEntityHealth(Player.Ped)
            Player.Armor = GetPedArmour(Player.Ped)
            Player.Shooting = IsPedShooting(Player.Ped)
            Player.Fighting = IsPedInMeleeCombat(Player.Ped)
            Player.OnFoot = IsPedOnFoot(Player.Ped)
            Player.Weapon = GetSelectedPedWeapon(Player.Ped)

            Player.IsEnteringVehicle = GetIsTaskActive(Player.Ped, rageE.TaskTypes.EnterVehicle)
            Player.IsExitingVehicle = GetIsTaskActive(Player.Ped, rageE.TaskTypes.ExitVehicle) or GetIsTaskActive(Player.Ped, rageE.TaskTypes.ExitVehicleSeat)

            if Player.IsExitingVehicle then
                Player.LastVehicleExit = GetGameTimer()
            end

            if IsPedInAnyVehicle(Player.Ped, false) then
                local vehicle = GetVehiclePedIsUsing(Player.Ped)

                if vehicle > 0 then
                    Player.InVehicle = true
                    Player.Vehicle = vehicle

                    if Player.Seat == nil or GetPedInVehicleSeat(vehicle, Player.Seat) ~= Player.Ped then
                        local vehicleHash = GetEntityModel(vehicle)
                        local vehicleSeatsNum = GetVehicleModelNumberOfSeats(vehicleHash)

                        for seatIndex = -1, vehicleSeatsNum - 2 do
                            local pedInSeat = GetPedInVehicleSeat(vehicle, seatIndex)
                            if pedInSeat == Player.Ped then
                                Player.Seat = seatIndex
                            end
                        end
                    end

                    Player.IsDriver = Player.Seat == -1

                else
                    Player.InVehicle = false
                    Player.Vehicle = 0
                    Player.IsDriver = false
                    Player.Seat = nil
                end
            else
                Player.InVehicle = false
                Player.Vehicle = 0
                Player.IsDriver = false
            end
        else
            Player.Exist = false
            Player.Coords = vector3(0.0, 0.0, 0.0)
            Player.Heading = 0.0
            Player.Dead = false
            Player.Health = 200
            Player.Armor = 100
            Player.Shooting = false
            Player.Fighting = false
            Player.OnFoot = true
            Player.Weapon = `weapon_unarmed`
            Player.InVehicle = false
            Player.Vehicle = 0
            Player.IsDriver = false
        end

        if wasInVehicle and Player.Vehicle ~= lastVehicle then
            SEED.Emit('playerExitedVehicle', lastVehicle, Player.Seat)
        end

        if Player.InVehicle and Player.Vehicle ~= lastVehicle then
            SEED.EmitSync('playerEnteredVehicleNow', Player.Vehicle)
            SEED.Emit('playerEnteredVehicle', Player.Vehicle)
        end
    end
elseif IS_RDR3 then
    updatePlayer = function()
        local PlayerPed = PlayerPedId()
        Player.Ped = PlayerPed

        local wasInVehicle = Player.InVehicle
        local lastVehicle = Player.Vehicle

        if DoesEntityExist(PlayerPed) and PlayerPed > 0 then
            Player.Exist = true
            local PlayerCoords = GetEntityCoords(PlayerPed, false, true)
            Player.Coords = PlayerCoords
            Player.Rotation = GetEntityRotation(Player.Ped, rageE.EulerRotOrder.YXZ)
            Player.Heading = GetEntityHeading(PlayerPed)

            local wasDead = Player.Dead
            local PlayerDead = IsEntityDead(PlayerPed)
            Player.Dead = PlayerDead

            if wasDead ~= PlayerDead and PlayerDead then
                local data = {}

                local deathSource, deathCause = GetPedSourceOfDeath(PlayerPed), GetPedCauseOfDeath(PlayerPed)

                if deathCause ~= `weapon_unarmed` then
                    data.victimCoords = PlayerCoords
                    data.deathCause = deathCause

                    if deathSource ~= PlayerPed then
                        local killer = NetworkGetPlayerIndexFromPed(deathSource)

                        if killer and NetworkIsPlayerActive(killer) then
                            data.killedByPlayer = true
                            data.killer = killer
                            data.killerServerId = GetPlayerServerId(killer)
                            data.killerCoords = GetEntityCoords(GetPlayerPed(killer), false, true)
                            data.deathCause = deathCause
                            data.deathSource = deathSource
                        end
                    end

                    data.killedByPlayer = data.killer ~= nil

                    SEED.Emit('playerDied', data)
                end
            end

            Player.Health = GetEntityHealth(PlayerPed)
            Player.Shooting = IsPedShooting(PlayerPed)
            Player.Fighting = IsPedInMeleeCombat(PlayerPed)
            Player.OnFoot = IsPedOnFoot(PlayerPed)
            local _, weapon = GetCurrentPedWeapon(PlayerPed, true, 0, false)
            Player.Weapon = weapon

            if IsPedInAnyVehicle(PlayerPed, false) then
                local vehicle = GetVehiclePedIsUsing(PlayerPed)

                if vehicle > 0 then
                    Player.InVehicle = true
                    Player.Vehicle = vehicle
                    Player.IsDriver = GetPedInVehicleSeat(Player.Vehicle, -1) == PlayerPed
                else
                    Player.InVehicle = false
                    Player.Vehicle = 0
                    Player.IsDriver = false
                end
            else
                Player.InVehicle = false
                Player.Vehicle = 0
                Player.IsDriver = false
            end
        else
            Player.Exist = false
            Player.Coords = vector3(0.0, 0.0, 0.0)
            Player.Heading = 0.0
            Player.Dead = false
            Player.Health = 200
            Player.Shooting = false
            Player.Fighting = false
            Player.OnFoot = true
            Player.Weapon = `weapon_unarmed`
            Player.InVehicle = false
            Player.Vehicle = 0
            Player.IsDriver = false
        end

        if wasInVehicle and Player.Vehicle ~= lastVehicle then
            SEED.Emit('playerExitedVehicle', lastVehicle)
        end

        if Player.InVehicle and Player.Vehicle ~= lastVehicle then
            SEED.Emit('playerEnteredVehicle', Player.Vehicle)
        end
    end
end

SEED.On('internal:player:init', function()
    Player.Name = GetPlayerName(Player.ID)
    updatePlayer()

    if Player.Init then
        Player.Init = nil
        SEED.Emit("player:init")
    end

    SEED.Thread(function()
        while true do
            updatePlayer()
            Wait(0)
        end
    end)

    SEED.EmitSync("player:init:done")
end)

function Player.GetModel(forced)
    if forced then
        return GetEntityModel(Player.Ped)
    end

    return Player.Skin.model
end

if IS_GTA5 then
    function Player.SetModel(modelName, noComponent, forced)
        local model = type(modelName) == "number" and modelName or GetHashKey(modelName)
        if not forced and model == Player.Skin.model then
            return
        end

        if not IsModelInCdimage(model) then
            IO.Warn(("Attempted to set Player to an invalid model : %i"):format(model))
            return
        end

        local playerSkin = Player.Skin
        local oldModel = playerSkin.model

        local freeModel = GAME.RequestModel(model)
        SetPlayerModel(Player.ID, model)
        freeModel()

        playerSkin.model = model

        Wait(0)

        if not noComponent then
            SetPedDefaultComponentVariation(Player.Ped)
        end

        playerSkin.head.motherId = 1
        playerSkin.head.fatherId = 1
        playerSkin.head.shapeMix = 0.5
        playerSkin.head.skinMix = 0.5

        table.wipe(playerSkin.faceFeatures)
        table.wipe(playerSkin.headOverlays)
        table.wipe(playerSkin.components)
        table.wipe(playerSkin.props)
        table.wipe(playerSkin.decorations)
        table.wipe(playerSkin.extra)

        if Player.IsPedFreemode() then
            Player.SetPedFreemodeDefaultValues()
        end

        SEED.Emit('modelUpdated', model, oldModel)
    end
elseif IS_RDR3 then
    function Player.SetModel(modelName, noComponent, forced)
        local model = type(modelName) == "number" and modelName or GetHashKey(modelName)
        if not forced and model == Player.Skin.model then
            return
        end

        if not IsModelInCdimage(model) then
            IO.Warn(("Attempted to set Player to an invalid model : %i"):format(model))
            return
        end

        local playerSkin = Player.Skin
        local oldModel = playerSkin.model

        local freeModel = GAME.RequestModel(model)
        SetPlayerModel(Player.ID, model, false)
        freeModel()

        playerSkin.model = model

        Wait(0)

        if not noComponent then
            SetRandomOutfitVariation(Player.Ped, true)
        end

        if IS_GTA5 then
            table.wipe(playerSkin.faceFeatures)
        end

        SEED.Emit('modelUpdated', model, oldModel)
    end
end

if IS_GTA5 then
    function Player.GetPedHead(forced)
        if forced then
            local success, headBlendData = GAME.GetPedHeadBlendData(Player.Ped)

            if success and headBlendData and headBlendData.shapeFirst then
                return {
                    motherId = headBlendData.shapeFirst,
                    fatherId = headBlendData.shapeSecond,
                    shapeMix = headBlendData.shapeMix + 0.0,
                    skinMix = headBlendData.skinMix + 0.0
                }
            end
        end

        return Player.Skin.head
    end

    function Player.SetPedHead(motherId, fatherId, shapeMix, skinMix, forced)
        local playerSkinHead = Player.Skin.head

        motherId = motherId or playerSkinHead.motherId
        fatherId = fatherId or playerSkinHead.fatherId
        shapeMix = shapeMix and (shapeMix + 0.0) or playerSkinHead.shapeMix
        skinMix = skinMix and (skinMix + 0.0) or playerSkinHead.skinMix

        if not forced and
            motherId == playerSkinHead.motherId and
            fatherId == playerSkinHead.fatherId and
            shapeMix == playerSkinHead.shapeMix and
            skinMix == playerSkinHead.skinMix
        then
            return
        end

        SetPedHeadBlendData(Player.Ped, motherId, fatherId, 0, GTA5.GetHeadBlendSkinId(motherId), GTA5.GetHeadBlendSkinId(fatherId), 0, shapeMix, skinMix, 0.0, true)
        playerSkinHead.motherId = motherId
        playerSkinHead.fatherId = fatherId
        playerSkinHead.shapeMix = shapeMix
        playerSkinHead.skinMix = skinMix
    end

    function Player.GetPedDecorations()
        return Player.Skin.decorations
    end

    function Player.HasPedDecoration(collectionHash, nameHash)
        local playerDecorations = Player.Skin.decorations

        for i = 1, #playerDecorations do
            local decoration = playerDecorations[i]
            if decoration.collectionHash == collectionHash and decoration.nameHash == nameHash then
                return true
            end
        end

        return false
    end

    function Player.AddPedDecoration(collectionHash, nameHash)
        local playerDecorations = Player.Skin.decorations
        IO.Debug(("Decoration added (Collection: %d | Overlay: %d)"):format(collectionHash, nameHash))
        AddPedDecorationFromHashes(Player.Ped, collectionHash, nameHash)
        playerDecorations[#playerDecorations + 1] = {
            collectionHash = collectionHash,
            nameHash = nameHash
        }
    end
    
    function Player.ClearPedDecorations()
        ClearPedDecorations(Player.Ped)
        Player.Skin.decorations = {}
    end

    function Player.RemovePedDecoration(collectionHash, nameHash)
        local playerDecorations = Player.Skin.decorations

        for i = 1, #playerDecorations do
            local decoration = playerDecorations[i]

            if decoration.collectionHash == collectionHash and decoration.nameHash == nameHash then
                table.remove(playerDecorations, i)
                IO.Debug(("Decoration removed (Collection: %d | Overlay: %d)"):format(collectionHash, nameHash))
                break
            end
        end

        ClearPedDecorations(Player.Ped)

        for i = 1, #playerDecorations do
            local decoration = playerDecorations[i]
            AddPedDecorationFromHashes(Player.Ped, decoration.collectionHash, decoration.nameHash)
        end
    end

    function Player.GetPedDecorationHairOverlay()
        local playerDecorations = Player.GetPedDecorations()
        local pedDecorationFaction = GAME.GetPedModelDecorationFaction(Player.GetModel())

        for i = 1, #playerDecorations do
            local decoration = playerDecorations[i]
            local decorationIndex = GetTattooShopDlcItemIndex(pedDecorationFaction, decoration.collectionHash, decoration.nameHash)
            if decorationIndex ~= -1 then
                local _, tattooShopDlcItem = GAME.GetTattooShopDlcItemData(pedDecorationFaction, decorationIndex)
                if tattooShopDlcItem.updateGroup == `hairOverlay` then
                    return decoration
                end
            end
        end

        return nil
    end

    function Player.RestorePedDecorations(filter)
        local decorations <const> = Player.GetPedDecorations()

        local playerPed <const> = Player.Ped
        ClearPedDecorations(playerPed)

        if filter then
            for i = 1, #decorations do
                local decoration <const> = decorations[i]

                if filter(decoration) then
                    AddPedDecorationFromHashes(playerPed, decoration.collectionHash, decoration.nameHash)
                end
            end

            return
        end

        for i = 1, #decorations do
            local decoration <const> = decorations[i]
            AddPedDecorationFromHashes(playerPed, decoration.collectionHash, decoration.nameHash)
        end
    end

    function Player.GetPedFaceFeature(featureIndex, forced)
        featureIndex = tonumber(featureIndex)
        if featureIndex < 0 or featureIndex > (rageE.FaceFeatureNUM - 1) then
            return
        end

        if forced then
            return GetPedFaceFeature(Player.Ped, featureIndex)
        end

        local featureKey = tostring(featureIndex)
        if not featureKey then
            return
        end

        local playerSkinFaceFeatures = Player.Skin.faceFeatures
        local playerSkinFaceFeature = playerSkinFaceFeatures[featureKey]

        if not playerSkinFaceFeature then
            playerSkinFaceFeature = 0.0
            playerSkinFaceFeatures[featureKey] = playerSkinFaceFeature
        end

        return playerSkinFaceFeature
    end

    function Player.SetPedFaceFeature(featureIndex, featureScale, forced)
        featureIndex = tonumber(featureIndex)
        if featureIndex < 0 or featureIndex > (rageE.FaceFeatureNUM - 1) then
            return
        end

        local featureKey = tostring(featureIndex)
        if not featureKey then
            return
        end

        local playerSkinFaceFeatures = Player.Skin.faceFeatures
        local playerSkinFaceFeature = playerSkinFaceFeatures[featureKey]

        if not playerSkinFaceFeature then
            playerSkinFaceFeature = 0.0
            playerSkinFaceFeatures[featureKey] = playerSkinFaceFeature
        end

        featureScale = featureScale and (featureScale + 0.0) or playerSkinFaceFeature

        if not forced and featureScale == playerSkinFaceFeature then
            return
        end

        SetPedFaceFeature(Player.Ped, featureIndex, featureScale)
        playerSkinFaceFeatures[featureKey] = featureScale
    end

    function Player.GetPedHeadOverlay(overlayIndex, forced)
        overlayIndex = tonumber(overlayIndex)
        if overlayIndex < 0 or overlayIndex > (rageE.PedOverlayNUM - 1) then
            return
        end

        if forced then
            local _, olValue, olColourType, olFirstColor, olSecondColor, olOpacity = GetPedHeadOverlayData(Player.Ped, overlayIndex)

            return {
                value = olValue,
                colourType = olColourType,
                firstColor = olFirstColor,
                secondColor = olSecondColor,
                opacity = olOpacity + 0.0
            }
        end

        local overlayKey = tostring(overlayIndex)
        if not overlayKey then
            return
        end

        local playerSkinHeadOverlays = Player.Skin.headOverlays
        local playerSkinHeadOverlay = playerSkinHeadOverlays[overlayKey]

        if not playerSkinHeadOverlay then
            local _, olValue, olColourType, olFirstColor, olSecondColor, olOpacity = GetPedHeadOverlayData(Player.Ped, overlayIndex)

            playerSkinHeadOverlay = {
                value = olValue,
                colourType = olColourType,
                firstColor = olFirstColor,
                secondColor = olSecondColor,
                opacity = olOpacity + 0.0
            }

            playerSkinHeadOverlays[overlayKey] = playerSkinHeadOverlay
        end

        return playerSkinHeadOverlay
    end

    function Player.SetPedHeadOverlay(overlayIndex, overlayValue, overlayOpacity, forced)
        overlayIndex = tonumber(overlayIndex)
        if overlayIndex < 0 or overlayIndex > (rageE.PedOverlayNUM - 1) then
            return
        end

        local overlayKey = tostring(overlayIndex)
        if not overlayKey then
            return
        end

        local playerSkinHeadOverlays = Player.Skin.headOverlays
        local playerSkinHeadOverlay = playerSkinHeadOverlays[overlayKey]

        if not playerSkinHeadOverlay then
            local _, olValue, olColourType, olFirstColor, olSecondColor, olOpacity = GetPedHeadOverlayData(Player.Ped, overlayIndex)

            playerSkinHeadOverlay = {
                value = olValue,
                colourType = olColourType,
                firstColor = olFirstColor,
                secondColor = olSecondColor,
                opacity = olOpacity + 0.0
            }

            playerSkinHeadOverlays[overlayKey] = playerSkinHeadOverlay
        end

        overlayValue = overlayValue or playerSkinHeadOverlay.value
        overlayOpacity = overlayOpacity and (overlayOpacity + 0.0) or playerSkinHeadOverlay.opacity

        if not forced and
            overlayValue == playerSkinHeadOverlay.value and
            overlayOpacity == playerSkinHeadOverlay.opacity
        then
            return
        end

        SetPedHeadOverlay(Player.Ped, overlayIndex, overlayValue, overlayOpacity)
        playerSkinHeadOverlay.value = overlayValue
        playerSkinHeadOverlay.opacity = overlayOpacity
    end

    function Player.SetPedHeadOverlayColor(overlayIndex, firstColorId, secondColorId, forced)
        overlayIndex = tonumber(overlayIndex)
        if overlayIndex < 0 or overlayIndex > (rageE.PedOverlayNUM - 1) then
            return
        end

        local overlayKey = tostring(overlayIndex)
        if not overlayKey then
            return
        end

        local playerSkinHeadOverlays = Player.Skin.headOverlays
        local playerSkinHeadOverlay = playerSkinHeadOverlays[overlayKey]

        if not playerSkinHeadOverlay then
            local _, olValue, olColourType, olFirstColor, olSecondColor, olOpacity = GetPedHeadOverlayData(Player.Ped, overlayIndex)

            playerSkinHeadOverlay = {
                value = olValue,
                colourType = olColourType,
                firstColor = olFirstColor,
                secondColor = olSecondColor,
                opacity = olOpacity + 0.0
            }

            playerSkinHeadOverlays[overlayKey] = playerSkinHeadOverlay
        end

        firstColorId = firstColorId or playerSkinHeadOverlay.firstColor
        secondColorId = secondColorId or playerSkinHeadOverlay.secondColor

        if not forced and
            firstColorId == playerSkinHeadOverlay.firstColor and
            secondColorId == playerSkinHeadOverlay.secondColor and
            rageE.PedOverlayColorType[overlayIndex] == playerSkinHeadOverlay.colourType
        then
            return
        end

        SetPedHeadOverlayColor(Player.Ped, overlayIndex, rageE.PedOverlayColorType[overlayIndex] or 0, firstColorId, secondColorId)
        playerSkinHeadOverlay.firstColor = firstColorId
        playerSkinHeadOverlay.secondColor = secondColorId
    end

    function Player.GetPedComponentVariation(componentId, forced)
        componentId = tonumber(componentId)
        if componentId < 0 or componentId > (rageE.PedComponentNUM - 1) then
            return
        end

        if forced then
            return {
                drawable = GetPedDrawableVariation(Player.Ped, componentId),
                texture = GetPedTextureVariation(Player.Ped, componentId),
                palette = GetPedPaletteVariation(Player.Ped, componentId)
            }
        end

        local componentKey = tostring(componentId)
        if not componentKey then
            return
        end

        local playerSkinComponents = Player.Skin.components
        local playerSkinComponent = playerSkinComponents[componentKey]

        if not playerSkinComponent then
            playerSkinComponent = {
                drawable = GetPedDrawableVariation(Player.Ped, componentId),
                texture = GetPedTextureVariation(Player.Ped, componentId),
                palette = GetPedPaletteVariation(Player.Ped, componentId)
            }

            playerSkinComponents[componentKey] = playerSkinComponent
        end

        return playerSkinComponent
    end

    function Player.SetPedComponentVariation(componentId, drawableId, textureId, paletteId, forced)
        componentId = tonumber(componentId)
        if componentId < 0 or componentId > (rageE.PedComponentNUM - 1) then
            return false
        end

        local componentKey = tostring(componentId)
        if not componentKey then
            return false
        end

        if paletteId and (paletteId < 0 or paletteId > 3) then
            return false
        end

        local playerSkinComponents = Player.Skin.components
        local playerSkinComponent = playerSkinComponents[componentKey]

        if not playerSkinComponent then
            playerSkinComponent = {
                drawable = GetPedDrawableVariation(Player.Ped, componentId),
                texture = GetPedTextureVariation(Player.Ped, componentId),
                palette = GetPedPaletteVariation(Player.Ped, componentId)
            }

            playerSkinComponents[componentKey] = playerSkinComponent
        end

        drawableId = drawableId or playerSkinComponent.drawable
        textureId = textureId or playerSkinComponent.texture
        paletteId = paletteId or playerSkinComponent.palette

        if not forced and
            drawableId == playerSkinComponent.drawable and
            textureId == playerSkinComponent.texture and
            paletteId == playerSkinComponent.palette
        then
            return true
        end

        local drawableNum = GetNumberOfPedDrawableVariations(Player.Ped, componentId)
        if drawableNum == 0 or drawableId >= drawableNum then
            print(('SetPedComponentVariation: Ped model 0x%08X has no drawable %d in component %d (has %d)'):format(ujoaat(Player.GetModel()), drawableId, componentId, drawableNum))
            print(debug.traceback())
            return false
        end

        local textureNum = GetNumberOfPedTextureVariations(Player.Ped, componentId, drawableId)
        if textureNum == 0 or textureId >= textureNum then
            print(('SetPedComponentVariation: Ped model 0x%08X has no texture %d for drawable %d in component %d (has %d)'):format(ujoaat(Player.GetModel()), textureId, drawableId, componentId, textureNum))
            print(debug.traceback())
            return false
        end

        SetPedComponentVariation(Player.Ped, componentId, drawableId, textureId, paletteId)
        playerSkinComponent.drawable = drawableId
        playerSkinComponent.texture = textureId
        playerSkinComponent.palette = paletteId
        return true
    end

    function Player.SetPedFreemodeDefaultValues()
        Player.SetPedHead(21, 0, 0.5, 0.5, true)
        Player.SetPedHairColor(0, 0, true)
        for overlayIndex = 0, rageE.PedOverlayNUM - 1, 1 do
            if rageE.PedOverlayColorType[overlayIndex] then
                Player.SetPedHeadOverlayColor(overlayIndex, 0, 0, true)
            end
        end
    end

    function Player.GetPedPropIndex(propId, forced)
        propId = tonumber(propId)
        if propId < 0 or propId > (rageE.PedPropNUM - 1) then
            return
        end

        if forced then
            return {
                drawable = GetPedPropIndex(Player.Ped, propId),
                texture = GetPedPropTextureIndex(Player.Ped, propId),
                attach = false
            }
        end

        local propKey = tostring(propId)
        if not propKey then
            return
        end

        local playerSkinProps = Player.Skin.props
        local playerSkinProp = playerSkinProps[propKey]

        if not playerSkinProp then
            playerSkinProp = {
                drawable = GetPedPropIndex(Player.Ped, propId),
                texture = GetPedPropTextureIndex(Player.Ped, propId),
                attach = false
            }

            playerSkinProps[propKey] = playerSkinProp
        end

        return playerSkinProp
    end

    function Player.SetPedPropIndex(propId, drawableId, textureId, attach, forced)
        propId = tonumber(propId)
        if propId < 0 or propId > (rageE.PedPropNUM - 1) then
            return false
        end

        local propKey = tostring(propId)
        if not propKey then
            return false
        end

        if drawableId and drawableId == -1 then
            textureId, attach = -1, false
        end

        local playerSkinProps = Player.Skin.props
        local playerSkinProp = playerSkinProps[propKey]

        if not playerSkinProp then
            playerSkinProp = {
                drawable = GetPedPropIndex(Player.Ped, propId),
                texture = GetPedPropTextureIndex(Player.Ped, propId),
                attach = false
            }

            playerSkinProps[propKey] = playerSkinProp
        end

        drawableId = drawableId or playerSkinProp.drawable
        textureId = textureId or playerSkinProp.texture
        attach = attach or playerSkinProp.attach

        if not forced and
            drawableId == playerSkinProp.drawable and
            textureId == playerSkinProp.texture and
            attach == playerSkinProp.attach
        then
            return true
        end

        if drawableId == -1 then
            ClearPedProp(Player.Ped, propId)
        else
            local drawableNum = GetNumberOfPedPropDrawableVariations(Player.Ped, propId)
            if drawableNum == 0 or drawableId >= drawableNum then
                print(('SetPedPropIndex: Ped model 0x%08X has no drawable %d in component %d (has %d)'):format(ujoaat(Player.GetModel()), drawableId, propId, drawableNum))
                print(debug.traceback())
                return false
            end

            local textureNum = GetNumberOfPedPropTextureVariations(Player.Ped, propId, drawableId)
            if textureNum == 0 or textureId >= textureNum then
                print(('SetPedPropIndex: Ped model 0x%08X has no texture %d for drawable %d in component %d (has %d)'):format(ujoaat(Player.GetModel()), textureId, drawableId, propId, textureNum))
                print(debug.traceback())
                return false
            end

            SetPedPropIndex(Player.Ped, propId, drawableId, textureId, attach)
        end

        playerSkinProp.drawable = drawableId
        playerSkinProp.texture = textureId
        playerSkinProp.attach = attach
        return true
    end

    function Player.GetPedHairColor(forced)
        if forced then
            return GetPedHairColor(Player.Ped)
        end

        local playerSkinExtra = Player.Skin.extra

        if not playerSkinExtra.hairColor then
            local color = GetPedHairColor(Player.Ped)
            playerSkinExtra.hairColor = color
        end

        return playerSkinExtra.hairColor
    end

    function Player.GetPedHairHighlightColor(forced)
        if forced then
            return GetPedHairHighlightColor(Player.Ped)
        end

        local playerSkinExtra = Player.Skin.extra

        if not playerSkinExtra.hairHighlightColor then
            local highlightColor = GetPedHairHighlightColor(Player.Ped)
            playerSkinExtra.hairHighlightColor = highlightColor
        end

        return playerSkinExtra.hairHighlightColor
    end

    function Player.SetPedHairColor(colorId, highlightColorId, forced)
        local playerSkinExtra = Player.Skin.extra

        if not playerSkinExtra.hairColor then
            local color = GetPedHairColor(Player.Ped)
            playerSkinExtra.hairColor = color
        end

        if not playerSkinExtra.hairHighlightColor then
            local highlightColor = GetPedHairHighlightColor(Player.Ped)
            playerSkinExtra.hairHighlightColor = highlightColor
        end

        colorId = colorId or playerSkinExtra.hairColor
        highlightColorId = highlightColorId or playerSkinExtra.hairHighlightColor

        if not forced and
            colorId == playerSkinExtra.hairColor and
            highlightColorId == playerSkinExtra.hairHighlightColor
        then
            return
        end

        SetPedHairColor(Player.Ped, colorId, highlightColorId)
        playerSkinExtra.hairColor = colorId
        playerSkinExtra.hairHighlightColor = highlightColorId
    end

    function Player.GetPedEyeColor(forced)
        if forced then
            return GetPedEyeColor(Player.Ped)
        end

        local playerSkinExtra = Player.Skin.extra

        if not playerSkinExtra.eyeColor then
            local color = GetPedEyeColor(Player.Ped)
            playerSkinExtra.eyeColor = color
        end

        return playerSkinExtra.eyeColor
    end

    function Player.RedrawPedHeadBlend()
        local success, blend = GAME.GetPedHeadBlendData(Player.Ped)
        if not success or not blend.shapeFirst then
            return
        end

        SetPedHeadBlendData(Player.Ped, blend.shapeFirst == 0 and 1 or 0, blend.shapeSecond, blend.shapeThird, blend.skinFirst, blend.skinSecond, blend.skinThird, blend.shapeMix + 0.0, blend.skinMix + 0.0, blend.thirdMix + 0.0, true)
        SetPedHeadBlendData(Player.Ped, blend.shapeFirst, blend.shapeSecond, blend.shapeThird, blend.skinFirst, blend.skinSecond, blend.skinThird, blend.shapeMix + 0.0, blend.skinMix + 0.0, blend.thirdMix + 0.0, true)
    end

    function Player.SetPedEyeColor(colorId, forced)
        local playerSkinExtra = Player.Skin.extra
        if not playerSkinExtra.eyeColor then
            local color = GetPedEyeColor(Player.Ped)
            playerSkinExtra.eyeColor = color
        end

        colorId = colorId or playerSkinExtra.eyeColor
        if not forced and colorId == playerSkinExtra.eyeColor then
            return
        end

        SetPedEyeColor(Player.Ped, colorId)
        playerSkinExtra.eyeColor = colorId
        Player.RedrawPedHeadBlend()
    end

    local Components = {
        ['model'] = {
            type = 'model',
            get = function(forced)
                return Player.GetModel(forced)
            end,
            set = function(value, forced)
                Player.SetModel(value, true, forced)
            end
        },
        ['mother'] = {
            type = 'head',
            get = function(forced)
                return Player.GetPedHead(forced).motherId
            end,
            set = function(value, forced)
                Player.SetPedHead(value, nil, nil, nil, forced)
            end
        },
        ['father'] = {
            type = 'head',
            get = function(forced)
                return Player.GetPedHead(forced).fatherId
            end,
            set = function(value, forced)
                Player.SetPedHead(nil, value, nil, nil, forced)
            end
        },
        ['shapeMix'] = {
            type = 'head',
            get = function(forced)
                return Player.GetPedHead(forced).shapeMix
            end,
            set = function(value, forced)
                Player.SetPedHead(nil, nil, value, nil, forced)
            end
        },
        ['skinMix'] = {
            type = 'head',
            get = function(forced)
                return Player.GetPedHead(forced).skinMix
            end,
            set = function(value, forced)
                Player.SetPedHead(nil, nil, nil, value, forced)
            end
        },
        ['hairColor'] = {
            type = 'extra',
            get = Player.GetPedHairColor,
            set = function(value, forced)
                Player.SetPedHairColor(value, nil, forced)
            end
        },
        ['hairSecondColor'] = {
            type = 'extra',
            get = Player.GetPedHairHighlightColor,
            set = function(value, forced)
                Player.SetPedHairColor(nil, value, forced)
            end
        },
        ['eyeColor'] = {
            type = 'extra',
            get = Player.GetPedEyeColor,
            set = Player.SetPedEyeColor
        }
    }

    for k, v in pairs(rageE.PedComponent) do
        Components[k:lowerFirst()] = {
            type = 'component',
            componentId = v,
            get = function(forced)
                return Player.GetPedComponentVariation(v, forced).drawable
            end,
            set = function(value, forced)
                if k == "Mask" then
                    Player.AdaptFaceToMask(value)
                end
                Player.SetPedComponentVariation(v, value, nil, nil, forced)
            end
        }

        Components[('%sTexture'):format(k:lowerFirst())] = {
            type = 'component',
            componentId = v,
            get = function(forced)
                return Player.GetPedComponentVariation(v, forced).texture
            end,
            set = function(value, forced)
                Player.SetPedComponentVariation(v, nil, value, nil, forced)
            end
        }

        Components[('%sPalette'):format(k:lowerFirst())] = {
            type = 'component',
            componentId = v,
            get = function(forced)
                return Player.GetPedComponentVariation(v, forced).palette
            end,
            set = function(value, forced)
                Player.SetPedComponentVariation(v, nil, nil, value, forced)
            end
        }
    end

    for k, v in pairs(rageE.PedProp) do
        Components[k:lowerFirst()] = {
            type = 'prop',
            propId = v,
            get = function(forced)
                return Player.GetPedPropIndex(v, forced).drawable
            end,
            set = function(value, forced)
                Player.SetPedPropIndex(v, value, nil, nil, forced)
            end
        }

        Components[('%sTexture'):format(k:lowerFirst())] = {
            type = 'prop',
            propId = v,
            get = function(forced)
                return Player.GetPedPropIndex(v, forced).texture
            end,
            set = function(value, forced)
                Player.SetPedPropIndex(v, nil, value, nil, forced)
            end
        }
    end

    for k, v in pairs(rageE.PedOverlay) do
        Components[k:lowerFirst()] = {
            type = 'headOverlay',
            get = function(forced)
                return Player.GetPedHeadOverlay(v, forced).value
            end,
            set = function(value, forced)
                Player.SetPedHeadOverlay(v, value, nil, forced)
            end
        }

        Components[('%sOpacity'):format(k:lowerFirst())] = {
            type = 'headOverlay',
            get = function(forced)
                return Player.GetPedHeadOverlay(v, forced).opacity
            end,
            set = function(value, forced)
                Player.SetPedHeadOverlay(v, nil, value, forced)
            end
        }

        if rageE.PedOverlayColorType[v] then
            Components[('%sColor'):format(k:lowerFirst())] = {
                type = 'headOverlay',
                get = function(forced)
                    return Player.GetPedHeadOverlay(v, forced).firstColor
                end,
                set = function(value, forced)
                    Player.SetPedHeadOverlayColor(v, value, nil, forced)
                end
            }

            Components[('%sSecondColor'):format(k:lowerFirst())] = {
                type = 'headOverlay',
                get = function(forced)
                    return Player.GetPedHeadOverlay(v, forced).secondColor
                end,
                set = function(value, forced)
                    Player.SetPedHeadOverlayColor(v, nil, value, forced)
                end
            }
        end
    end

    for k, v in pairs(rageE.FaceFeature) do
        Components[k:lowerFirst()] = {
            type = 'faceFeature',
            get = function(forced)
                return Player.GetPedFaceFeature(v, forced)
            end,
            set = function(value, forced)
                Player.SetPedFaceFeature(v, value, forced)
            end
        }
    end

    function Player.GetPartialSkinIdsFromType(_type)
        local ids = {}

        for id, value in pairs(Components) do
            if value.type == _type then
                ids[#ids + 1] = id
            end
        end

        return ids
    end

    function Player.GetPartialSkinIdsFromComponentId(componentId)
        local ids = {}

        for k, v in pairs(Components) do
            if v.type == 'component' and v.componentId == componentId then
                ids[#ids + 1] = k
            end
        end

        return ids
    end

    function Player.GetPartialSkinIdsFromPropId(propId)
        local ids = {}

        for k, v in pairs(Components) do
            if v.type == 'prop' and v.propId == propId then
                ids[#ids + 1] = k
            end
        end

        return ids
    end

    local liveSnapshots = setmetatable({}, { __mode = "k" })

    function Player.PatchPartialSkins(componentType, componentOrPropId, drawable, texture, palette)
        for id, component in pairs(Components) do
            if component.type == componentType and (component.componentId or component.propId) == componentOrPropId then
                local value = drawable
                if id:sub(-7) == "Texture" then
                    value = texture
                elseif id:sub(-7) == "Palette" then
                    value = palette
                end

                if value ~= nil then
                    for snapshot in pairs(liveSnapshots) do
                        if snapshot[id] ~= nil then
                            snapshot[id] = value
                        end
                    end
                end
            end
        end
    end

    function Player.GetPartialSkin(ids, forced)
        local partialSkin = { }

        for i = 1, #ids do
            local id = ids[i]
            if Components[id] then
                partialSkin[id] = Components[id].get(forced)
            end
        end

        liveSnapshots[partialSkin] = true

        return partialSkin
    end

    function Player.GetPartialSkinByType(type, forced)
        local partialSkin = { }

        local ids = Player.GetPartialSkinIdsFromType(type)

        for i = 1, #ids do
            local id = ids[i]
            if Components[id] then
                partialSkin[id] = Components[id].get(forced)
            end
        end

        liveSnapshots[partialSkin] = true

        return partialSkin
    end

    function Player.ApplyPartialSkin(partialSkin, forced)
        local groups = {}

        local function getOrCreateGroup(baseId, fallbackType)
            local group = groups[baseId]
            if not group then
                group = {
                    componentId = nil,
                    propId = nil,
                    drawable = nil,
                    texture = nil,
                    palette = nil,
                    type = fallbackType
                }

                groups[baseId] = group
            end

            local baseComponent = Components[baseId]
            if baseComponent then
                if baseComponent.type == 'component' then
                    group.componentId = baseComponent.componentId
                elseif baseComponent.type == 'prop' then
                    group.propId = baseComponent.propId
                end
            end

            if not group.type then
                group.type = fallbackType
            end

            return group
        end

        for id, value in pairs(partialSkin) do
            local component = Components[id]
            if component then
                if id:sub(-7) == 'Texture' then
                    local baseId = id:sub(1, -8)
                    local baseType = Components[baseId] and Components[baseId].type or component.type
                    getOrCreateGroup(baseId, baseType).texture = value
                elseif id:sub(-7) == 'Palette' then
                    local baseId = id:sub(1, -8)
                    local baseType = Components[baseId] and Components[baseId].type or component.type
                    getOrCreateGroup(baseId, baseType).palette = value
                elseif component.type == 'component' or component.type == 'prop' then
                    getOrCreateGroup(id, component.type).drawable = value
                else
                    Components[id].set(value, forced)
                end
            end
        end

        for baseId, group in pairs(groups) do
            local isProp = group.type == 'prop'
            local drawable = group.drawable
            local resolved = true

            if type(drawable) == 'string' then
                drawable = GAME.ResolveOutfitValue(Player.Ped, isProp, isProp and group.propId or group.componentId, drawable)
                resolved = drawable ~= nil
            end

            if not resolved then
                IO.Warn(('ApplyPartialSkin: no drawable for %s = %s on this ped'):format(baseId, tostring(group.drawable)))
            elseif group.type == 'component' then
                Player.SetPedComponentVariation(group.componentId, drawable, group.texture, group.palette, forced)
            elseif isProp then
                Player.SetPedPropIndex(group.propId, drawable, group.texture, false, forced)
            end
        end
    end

    function Player.GetSkin()
        return Player.Skin
    end

    function Player.ApplySkin(skin, forced)
        if skin.head then
            Player.SetPedHead(skin.head.motherId, skin.head.fatherId, skin.head.shapeMix, skin.head.skinMix, forced)
        end

        for k, v in pairs(skin.faceFeatures) do
            Player.SetPedFaceFeature(k, v, forced)
        end

        for k, v in pairs(skin.headOverlays) do
            Player.SetPedHeadOverlay(k, v.value, v.opacity, forced)
            Player.SetPedHeadOverlayColor(k, v.firstColor, v.secondColor, forced)
        end

        for k, v in pairs(skin.components) do
            if tonumber(k) == rageE.PedComponent.Mask then
                Player.AdaptFaceToMask(v.drawable)
            end
            Player.SetPedComponentVariation(k, v.drawable, v.texture, v.palette, forced)
        end

        for k, v in pairs(skin.props) do
            Player.SetPedPropIndex(k, v.drawable, v.texture, v.attach, forced)
        end

        Player.ClearPedDecorations()

        for _, v in pairs(skin.decorations) do
            Player.AddPedDecoration(v.collectionHash, v.nameHash)
        end

        if skin.extra then
            Player.SetPedHairColor(skin.extra.hairColor, skin.extra.hairHighlightColor, forced)
            Player.SetPedEyeColor(skin.extra.eyeColor, forced)
        end
    end
end

function Player.AdaptFaceToMask(drawableId)
    local playerModel = tostring(Player.GetModel())
    local pedMaskCfg = SEED.Global.MasksCFG[playerModel]
    if not pedMaskCfg then
        return
    end

    local drawableDlcString = GAME.GetPedDrawableDlcUniqueId(Player.Ped, rageE.PedComponent.Mask, drawableId)
    local maskCfg = pedMaskCfg[drawableDlcString]

    local requireSmallHead = maskCfg?.smallHead
    local resetHair = false

    local playerHead = Player.GetPedHead(false)

    if requireSmallHead then
        local firstShapeId = Player.IsPedMale() and 0 or 21
        SetPedHeadBlendData(Player.Ped, firstShapeId, 0, 0, GTA5.GetHeadBlendSkinId(playerHead.motherId), GTA5.GetHeadBlendSkinId(playerHead.fatherId), 0, 0.0, playerHead.skinMix, 0.0)
    else
        Player.SetPedHead(playerHead.motherId, playerHead.fatherId, playerHead.shapeMix, playerHead.skinMix, true)
        resetHair = true
    end

    local keepFaceFeatures = maskCfg?.keepFaceFeatures or {}
    local keepFaceFeaturesMap = Utils.Table.MakeSet(keepFaceFeatures)

    for i = 0, rageE.FaceFeatureNUM - 1 do
        local keepFaceFeature = keepFaceFeaturesMap[i]
        if requireSmallHead and not keepFaceFeature then
            SetPedFaceFeature(Player.Ped, i, 0.0)
        else
            local faceFeature = Player.GetPedFaceFeature(i, false)
            Player.SetPedFaceFeature(i, faceFeature, true)
        end
    end

    if resetHair then
        local partialSkin = Player.GetPartialSkin({'hair', 'hairColor', 'hairSecondColor'})
        Player.ApplyPartialSkin(partialSkin, true)
    end
end

function Player.IsPedFreemode()
    return Player.Skin.model == `mp_m_freemode_01` or Player.Skin.model == `mp_f_freemode_01`
end

function Player.IsPedMale()
    return GlobalCFG.PedsByHash[Player.Skin.model] ~= nil and GlobalCFG.PedsByHash[Player.Skin.model].male == true
end

function Player.IsPedFemale()
    return GlobalCFG.PedsByHash[Player.Skin.model] ~= nil and GlobalCFG.PedsByHash[Player.Skin.model].female == true
end

function Player.IsOwner()
    return Player.GM.isOwner
end

function Player.HasPermission(permissionId)
    if Player.IsOwner() then
        return true
    end

    if not Player.GM?.roles then
        return false
    end

    local adminMod = Modules.Get('admin')

    if adminMod then
        for i = 1, #Player.GM.roles do
            local playerRole = Player.GM.roles[i]
            local role = adminMod.GetRole(playerRole.id)

            if role:HasPermission(permissionId) then
                return not adminMod.IsPermissionStopped(permissionId)
            end
        end
    end

    return false
end

function Player.AccountHasAddonGroup(groupName)
    local addonGroups = Player.GM.account?.addonGroups

    if not addonGroups then
        return false
    end

    for i = 1, #addonGroups do
        if addonGroups[i].name == groupName then
            return true
        end
    end

    return false
end

function Player.HasServerAddonGroup(groupName)
    local serverAddonGroups = Player.GM.serverAddonGroups

    if not serverAddonGroups then
        return false
    end

    for i = 1, #serverAddonGroups do
        if serverAddonGroups[i].name == groupName then
            return true
        end
    end

    return false
end

function Player.HasAddonGroup(groupName)
    return Player.AccountHasAddonGroup(groupName) or Player.HasServerAddonGroup(groupName)
end

function Player.IsRank(rank, noLimited)
    if rank == 'vip' then
        return Player.HasAddonGroup('vip') or
            (not noLimited and Player.HasAddonGroup('vip_limited')) or Player.IsRank('vip+', noLimited)
    elseif rank == 'vip+' then
        return Player.HasAddonGroup('vip+') or
            (not noLimited and Player.HasAddonGroup('vip+_limited')) or Player.IsRank('mvp', noLimited)
    elseif rank == 'mvp' then
        return Player.HasAddonGroup('mvp') or
            (not noLimited and Player.HasAddonGroup('mvp_limited')) or Player.IsRank('elite', noLimited)
    elseif rank == 'elite' then
        return Player.HasAddonGroup('elite') or
            (not noLimited and Player.HasAddonGroup('elite_limited')) or Player.IsRank('prestige', noLimited)
    elseif rank == 'prestige' then
        return Player.HasAddonGroup('prestige') or
            (not noLimited and Player.HasAddonGroup('prestige_limited'))
    end

    return false
end

function Player.GetHighestRank(noLimited)
    if Player.HasAddonGroup('prestige') or (not noLimited and Player.HasAddonGroup('prestige_limited')) then
        return 'prestige'
    elseif Player.HasAddonGroup('elite') or (not noLimited and Player.HasAddonGroup('elite_limited')) then
        return 'elite'
    elseif Player.HasAddonGroup('mvp') or (not noLimited and Player.HasAddonGroup('mvp_limited')) then
        return 'mvp'
    elseif Player.HasAddonGroup('vip+') or (not noLimited and Player.HasAddonGroup('vip+_limited')) then
        return 'vip+'
    elseif Player.HasAddonGroup('vip') or (not noLimited and Player.HasAddonGroup('vip_limited')) then
        return 'vip'
    end

    return nil
end

function Player.AccountGetUsername()
    return Player.GM.account?.username
end

function Player.AccountGetMail()
    return Player.GM.account?.mail
end

function Player.AccountGetNickname()
    return Player.GM.account?.nickname
end

function Player.GetCfxAccountId()
    local altIdentifiers = Player.GM.altIdentifiers
    if not altIdentifiers then
        return nil
    end

    local prefix = ('%s:'):format(E.Identifiers.FiveM)

    for i = 1, #altIdentifiers do
        local altIdentifier = altIdentifiers[i]

        if altIdentifier:sub(1, #prefix) == prefix then
            return tonumber(altIdentifier:sub(#prefix + 1))
        end
    end

    return nil
end

function Player.AccountIsTemporary()
    return not not Player.GM.account?.isTemporary
end

function Player.AccountGetShopTokens()
    return Player.GM.account?.shopTokens or 0
end

function Player.GetSessionPlayTime()
    return GetGameTimer() - Player.GM.joinedAt
end

function Player.GetPlayTime()
    if not Player.GM.playTime then
        return 0
    end

    return Player.GM.playTime + Player.GetSessionPlayTime()
end

function Player.GetCharacterIdentifier()
    if not Player.GM.character then
        return nil
    end

    local character = Player.GM.character
    local identifier = character.identifier or character.id

    return identifier ~= nil and tostring(identifier) or nil
end

function Player.GetCharacterSocieties()
    if not Player.GM.character then
        return nil
    end

    return Player.GM.character.societies
end

function Player.IsCharacterInSociety(societyId)
    return Player.GetCharacterSociety(societyId) ~= nil
end

function Player.GetCharacterSociety(societyId)
    if not Player.GM.character or not Player.GM.character.societiesById then
        return nil
    end

    return Player.GM.character.societiesById[societyId]
end

function Player.GetCharacterSocietiesOfType(_type)
    local societies = Player.GetCharacterSocieties()
    local t, tLen = {}, 0

    if not societies then
        return t, tLen
    end

    for i = 1, #societies do
        local society = societies[i]
        if society.type == _type then
            tLen = tLen + 1
            t[tLen] = society
        end
    end

    return t, tLen
end

function Player.GetCharacterSocietyGrade(society, gradeId)
    local grades = society and society.grades or {}

    for i = 1, #grades do
        if grades[i].id == gradeId then
            return i, grades[i]
        end
    end

    return -1, nil
end

function Player.GetCharacterCurrency(currencyName)
    return Player.GM.character.currencies[currencyName]
end

function Player.HasSocietyManageVehiclesPermission(society)
    if not society then
        return false
    end

    local gradeIdx, grade = Player.GetCharacterSocietyGrade(society, society.gradeId)
    return gradeIdx ~= -1 and (grade.permissions & E.SGPermissions.MANAGE_VEHICLES) ~= 0
end

function Player.GetCharacterOwnedVehicle(vehicleId)
    if not Player.GM.character.vehiclesById then
        return nil
    end

    return Player.GM.character.vehiclesById[vehicleId]
end

function Player.GetCharacterOwnedVehicleByPlate(plate)
    local vehicles = Player.GM.character.vehicles
    if not vehicles then
        return nil
    end

    for i = 1, #vehicles do
        local vehicle = vehicles[i]
        if vehicle.props and vehicle.props.plate == plate then
            return vehicle
        end
    end

    return nil
end

function Player.OwnsVehicle(vehicleId)
    return Player.GetCharacterOwnedVehicle(vehicleId) ~= nil
end

function Player.GetCharacterExclusiveKvpKey(key)
    local characterIdentifier <const> = Player.GetCharacterIdentifier()
    if not characterIdentifier then
        return nil
    end

    return characterIdentifier .. ':' .. key
end

function Player.GetCharacterStatus(statusType)
    local character = Player.GM.character
    if not character then
        return
    end

    return character.statuses[statusType]
end

function Player.Init()
    while not NetworkIsSessionStarted() do
        Wait(0)
    end

    SEED.Emit("internal:player:init")
end

RegisterNetEvent('routingBucketUpdated:sync', function(routingBucket)
    local oldRoutingBucket = Player.RoutingBucket
    Player.RoutingBucket = routingBucket
    TriggerEvent('routingBucketUpdated', routingBucket, oldRoutingBucket)
end)

setmetatable(Player, {
    __call = function(self)
        return Player
    end
})

SEED.Classes.CPlayer = Player
CPlayer = Player
