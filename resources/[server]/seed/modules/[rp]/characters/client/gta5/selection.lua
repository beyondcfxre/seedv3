--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if MATCH_PROJECT("rp:ninja") then
    return
end

local m = iAm("characters")

local CFG = m:CFG()

local ui = Modules.Get("ui")

local worldEditorMod = Modules.Get('world-editor')

local PLUS_TXD <const> = "seed_new_character_plus"
local PLUS_SIZE <const> = 0.28
local PLUS_DISTANCE <const> = 1.0
local PLUS_DEPTH <const> = 0.02
local PLUS_SHADOW_ALPHA <const> = 50
local PLUS_BOB <const> = 0.003
local PLUS_FACE_COLOUR <const> = { 255, 255, 255 }
local PLUS_SHADOW_COLOUR <const> = { 0, 0, 0 }

local currentPreviewSlot = nil
local pregenerating = false
local plusId = 0

local slotPositions = {}
local shownSlots = {}
local firstSlotId = nil

local function buildCharacterPayload(slotId, character)
    local totalMinutes = math.floor((character.playTime or 0) / 60000)

    return {
        id = tostring(slotId),
        name = ("%s %s"):format(character.firstname or "", character.lastname or ""),
        img = "",
        money = { cash = character.cash or 0, bank = character.bank or 0 },
        job = { label = character.job and character.job.label or "" },
        crew = { label = character.crew and character.crew.label or "" },
        playTime = { hours = math.floor(totalMinutes / 60), minutes = totalMinutes % 60 },
        surgeryAvailable = character.surgeryAvailable == true and character.skin ~= nil
    }
end

local function isPedModelAvailable(pedSlot)
    return pedSlot ~= nil and IsModelInCdimage(GetHashKey(pedSlot.model))
end

local function getPedCategorySlotIds(categoryInfo)
    local slotIds = {}

    for slotId in pairs(m.PedSlots) do
        slotIds[#slotIds + 1] = slotId
    end

    for slotId in pairs(m.Characters) do
        if not m.PedSlots[slotId] and slotId >= categoryInfo.start and slotId <= categoryInfo.limit and m.GetPlayableCharacter(slotId) then
            slotIds[#slotIds + 1] = slotId
        end
    end

    table.sort(slotIds)

    return slotIds
end

local function buildSlots()
    local slots = {}

    slotPositions = {}
    shownSlots = {}
    firstSlotId = nil

    local positionCount = #CFG.SelectionScene.positions

    local function addSlot(slotId, character, locked, slotRank, pedSlot)
        slots[#slots + 1] = { slotId = slotId, character = character, locked = locked, slotRank = slotRank, ped = pedSlot and { label = pedSlot.label } or nil }

        local posIndex = (#slots - 1) % positionCount + 1

        slotPositions[slotId] = posIndex
        shownSlots[posIndex] = shownSlots[posIndex] or slotId

        if not firstSlotId and not locked then
            firstSlotId = slotId
        end
    end

    for i = 1, #CFG.MaxSlotsByCategories do
        local categoryInfo = CFG.MaxSlotsByCategories[i]
        if m.ShouldHideCategory(categoryInfo) then
            goto continue
        end

        if categoryInfo.isPedCharacters then
            for _, slotId in ipairs(getPedCategorySlotIds(categoryInfo)) do
                local character = m.GetPlayableCharacter(slotId)
                local pedSlot = m.PedSlots[slotId]

                addSlot(slotId, character and buildCharacterPayload(slotId, character), not character and not isPedModelAvailable(pedSlot), nil, pedSlot)
            end

            goto continue
        end

        local isExtra = categoryInfo.isExtraCharacters
        local reservedRank = categoryInfo.reservedRank
        local locked = (reservedRank and not CPlayer.IsRank(reservedRank)) or false
        local foundEmptySlot = false
        local extraSlotsRemaining = isExtra and (m.extraCharacterSlots or 0) or 0

        for slotId = categoryInfo.start, categoryInfo.limit do
            local character = m.GetPlayableCharacter(slotId)
            local canShowEmpty = (not isExtra and not foundEmptySlot) or (isExtra and extraSlotsRemaining > 0)

            if character or canShowEmpty then
                addSlot(slotId, character and buildCharacterPayload(slotId, character), locked, reservedRank)

                if isExtra then
                    extraSlotsRemaining = extraSlotsRemaining - 1
                elseif not character then
                    foundEmptySlot = true
                end
            end
        end

        ::continue::
    end

    return slots
end

function m.OpenSelection()
    currentPreviewSlot = nil

    while not ui.vueUi do
        Wait(0)
    end

    ui.vueUi:Focus(true, false)

    m.SetInterfaceVisible("characterSelection", false)
    ui.vueUi:SendMessage({ action = "charSelection:setSlots", slots = buildSlots() })
end

function m.RevealSelection()
    m.SetInterfaceVisible("characterSelection", true)
end

local function pushSlotImage(slotId, img)
    ui.vueUi:SendMessage({ action = "charSelection:setSlotImage", slotId = slotId, img = img })
end

local function drawPlusTriangle(a, b, c, uvA, uvB, uvC, texture, colour, alpha)
    DrawSpritePoly(a.x, a.y, a.z, b.x, b.y, b.z, c.x, c.y, c.z, colour[1], colour[2], colour[3], alpha, PLUS_TXD, texture,
        uvA.x, uvA.y, 1.0, uvB.x, uvB.y, 1.0, uvC.x, uvC.y, 1.0)
end

local function drawPlusQuad(origin, side, top, texture, colour, alpha)
    local a, b, c, d = origin - side + top, origin + side + top, origin + side - top, origin - side - top
    local uvA, uvB, uvC, uvD = vec2(0.0, 0.0), vec2(1.0, 0.0), vec2(1.0, 1.0), vec2(0.0, 1.0)

    drawPlusTriangle(a, b, c, uvA, uvB, uvC, texture, colour, alpha)
    drawPlusTriangle(c, b, a, uvC, uvB, uvA, texture, colour, alpha)
    drawPlusTriangle(a, c, d, uvA, uvC, uvD, texture, colour, alpha)
    drawPlusTriangle(d, c, a, uvD, uvC, uvA, texture, colour, alpha)
end

local function drawEmptySlotPlus(posIndex, id)
    local pos = CFG.SelectionScene.positions[posIndex]
    local yaw, pitch = math.rad(pos.camRot.z), math.rad(pos.camRot.x)
    local view = vec3(-math.sin(yaw) * math.cos(pitch), math.cos(yaw) * math.cos(pitch), math.sin(pitch))
    local right = vec3(math.cos(yaw), math.sin(yaw), 0.0)
    local up = vec3(math.sin(yaw) * math.sin(pitch), -math.cos(yaw) * math.sin(pitch), math.cos(pitch))
    local distance = pos.plusDistance or PLUS_DISTANCE
    local size = PLUS_SIZE * math.tan(math.rad(pos.fov * 0.5)) * math.sqrt(distance)
    local anchor = pos.cam + view * distance

    while m.characterSelectorActive and plusId == id do
        if m.IsSelectionPositionVisible(posIndex) and not m.GetPlayableCharacter(shownSlots[posIndex]) then
            local time = GetGameTimer() / 1000.0
            local origin = anchor + up * (math.sin(time * 1.1) * PLUS_BOB)
            local pulse = 0.85 + math.sin(time * 1.6) * 0.15

            drawPlusQuad(origin + view * PLUS_DEPTH, right * size, up * size, "glow", PLUS_SHADOW_COLOUR, math.floor(PLUS_SHADOW_ALPHA * pulse))
            drawPlusQuad(origin, right * size, up * size, "core", PLUS_FACE_COLOUR, 255)
        end

        Wait(0)
    end
end

function m.SpawnSelectionPeds()
    local taken = {}

    for slotId, posIndex in pairs(slotPositions) do
        local character = m.GetPlayableCharacter(slotId)
        local pedSlot <const> = m.PedSlots[slotId]

        if character then
            taken[posIndex] = true
            m.SpawnSelectionPed(slotId, posIndex, character)
        elseif pedSlot then
            taken[posIndex] = true

            if isPedModelAvailable(pedSlot) then
                m.SpawnSelectionPed(slotId, posIndex, nil, GetHashKey(pedSlot.model))
            end
        end
    end

    plusId = plusId + 1

    local id <const> = plusId

    for _, posIndex in pairs(slotPositions) do
        if not taken[posIndex] then
            taken[posIndex] = true

            m:ThreadNow(function()
                drawEmptySlotPlus(posIndex, id)
            end)
        end
    end
end

local function captureHeadshot(slotId)
    local p = promise.new()

    GTA5.GetPedHeadshotBase64(m.GetSelectionPed(slotId), true, function(err, base64)
        if err then
            IO.Warn(("charSelection: headshot failed for slot %s (%s)"):format(slotId, err))
        end

        p:resolve(base64)
    end)

    local base64 = Citizen.Await(p)
    if base64 then
        pushSlotImage(slotId, base64)
    end
end

local function showSlot(slotId)
    local posIndex = slotPositions[slotId]

    shownSlots[posIndex] = slotId

    for otherId, otherPosIndex in pairs(slotPositions) do
        if otherPosIndex == posIndex then
            m.SetSelectionPedVisible(otherId, otherId == slotId)
        end
    end
end

local function previewSlot(slotId, animate)
    local character = m.GetPlayableCharacter(slotId)
    if character and not character.skin then
        return
    end

    currentPreviewSlot = slotId

    if slotPositions[slotId] then
        showSlot(slotId)
    end

    m.MoveSelectionTo(slotPositions[slotId] or 1, animate ~= false)
end

function m.PregenerateHeadshots()
    pregenerating = true

    for slotId in pairs(slotPositions) do
        local character = m.GetPlayableCharacter(slotId)
        if character and character.skin then
            captureHeadshot(slotId)
        end
    end

    pregenerating = false
end

function m.PreviewInitial()
    for _, slotId in pairs(shownSlots) do
        showSlot(slotId)
    end

    if firstSlotId then
        previewSlot(firstSlotId, false)
    else
        m.MoveSelectionTo(1, false)
    end
end

function m.ReturnToSelection()
    m.SetupSelectionScene()
    m.HideSelectionPlayer()

    if currentPreviewSlot and slotPositions[currentPreviewSlot] then
        previewSlot(currentPreviewSlot, false)
    else
        m.PreviewInitial()
    end

    m.RevealSelection()
end

function m.StartCreation(slotId, surgeryCharacter, pedSlot)
    SEED.DoScreenFadeOut(300)
    Wait(300)

    NewLoadSceneStop()
    m.ShowSelectionPlayer()

    m.PlacePlayerAtEditor()

    m.StartEditorIdle()
    m.OpenCreation(slotId, surgeryCharacter, pedSlot)

    SEED.DoScreenFadeIn(300)
end

local function startSurgery(slotId)
    m.SetInterfaceVisible("characterSelection", false)
    m.StartCreation(slotId, m.GetPlayableCharacter(slotId))
end

local function playCharacter(slotId, declinedSurgery)
    local character = m.GetPlayableCharacter(slotId)

    m.SetInterfaceVisible("characterSelection", false)

    if not character then
        m.StartCreation(slotId, nil, m.PedSlots[slotId])
        return
    end

    ui.vueUi:Unfocus()

    ui.HoldUntilSpawned()

    SEED.DoScreenFadeOut(2500)
    Wait(2500)

    m.ClearSelectionScene()

    GAME.LoadingPrompt(i18n("validation_pending"), rageE.LoadingIconSymbols.LOADING_ICON_SPINNER)
    if worldEditorMod then
        worldEditorMod.DropPendingEvents()
    end

    local pendingAt = GetGameTimer()
    m.selectionPendingAt = pendingAt

    m:EmitServer("selectCharacter", slotId, declinedSurgery)

    m:ThreadNow(function()
        Wait(30000)

        if m.selectionPendingAt ~= pendingAt then
            return
        end

        m.selectionPendingAt = nil
        IO.Warn('characters: no answer to selectCharacter, returning to the selection')
        GAME.LoadingPromptHide()
        m.ReturnToSelection()
        ui.vueUi:Focus(true, false)
        SEED.DoScreenFadeIn(300)
    end)
end

m:OnNet("selectCharacter:error", function()
    m.selectionPendingAt = nil
    GAME.LoadingPromptHide()
    m.ReturnToSelection()
    ui.vueUi:Focus(true, false)
    SEED.DoScreenFadeIn(300)
end)

m.RegisterUiReceivers({
    ["charSelection:selectSlot"] = function(data, cb)
        if not pregenerating then
            previewSlot(data.slotId)
        end

        cb({})
    end,

    ["charSelection:playCharacter"] = function(data, cb)
        cb({})

        if not pregenerating then
            playCharacter(data.slotId, data.declinedSurgery)
        end
    end,

    ["charSelection:startSurgery"] = function(data, cb)
        cb({})

        if not pregenerating then
            startSurgery(data.slotId)
        end
    end
})

ui:On("ready", function()
    local txd <const> = CreateRuntimeTxd(PLUS_TXD)

    CreateRuntimeTextureFromImage(txd, "core", ("%s/assets/new_character_plus.png"):format(ui:GetPath()))
    CreateRuntimeTextureFromImage(txd, "glow", ("%s/assets/new_character_plus_glow.png"):format(ui:GetPath()))
end)
