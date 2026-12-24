--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('weapons')

local STYLES_KVP_KEY <const> = 'weapon_styles'
local DEFAULT_CLIP_FLAGS <const> = rageE.AF.UPPERBODY | rageE.AF.SECONDARY | rageE.AF.HOLD_LAST_FRAME
local DEFAULT_AIM_OVERRIDE <const> = `Default`
local AIM_OVERRIDE_STATE <const> = 'weaponAimOverride'
local CLIPSET_LOAD_TIMEOUT <const> = 10000
local CLIP_START_TIMEOUT <const> = 500
local PREVIEW_POLL_INTERVAL <const> = 25
local PREVIEW_CARRY_DURATION <const> = 7000
local PREVIEW_AIM_DURATION <const> = 3500

local cachedKvpKey = nil
local cachedChoices = {}

local availableDicts = {}

local clipHolds = {}
local clipHoldIds = IID.NewFactory()

local playerPreview = nil

local hashByAimOverride = {}

local aimPublication = { wanted = nil, sent = nil, ids = IID.NewFactory() }

local remoteAims = { byServerId = {}, isScanning = false }

for _, style in pairs(m.WeaponStyles) do
    if style.slot == 'aim' and style.override then
        hashByAimOverride[style.override] = GetHashKey(style.override)
    end
end

local function readChoices()
    local kvpKey = CPlayer.GetCharacterExclusiveKvpKey(STYLES_KVP_KEY)
    if not kvpKey then
        return {}
    end

    if kvpKey ~= cachedKvpKey then
        local stored = GetResourceKvpString(kvpKey)
        local decoded = stored and json.decode(stored)

        cachedChoices = type(decoded) == 'table' and decoded or {}
        cachedKvpKey = kvpKey
    end

    return cachedChoices
end

local function getUnlockedStyles()
    local extra <const> = CPlayer.Get('GM')?.account?.extra
    return extra and extra[m.UNLOCKED_STYLES_EXTRA] or {}
end

local function resolveChoice(kind, slot, key)
    local style = key and m.GetWeaponStyleOfKind(key, kind)
    return style and style.slot == slot and m.IsWeaponStyleUnlocked(style, kind) and style or nil
end

function m.GetWeaponStyleChoices()
    local choices = {}

    for kind, slots in pairs(readChoices()) do
        for slot, key in pairs(slots) do
            if resolveChoice(kind, slot, key) then
                choices[kind] = choices[kind] or {}
                choices[kind][slot] = key
            end
        end
    end

    return choices
end

function m.IsWeaponStyleUnlocked(style, kind)
    return not m.GetWeaponStylePrice(style, kind) or getUnlockedStyles()[style.key] == true
end

function m.GetUnlockedWeaponStyleKeys()
    local keys = {}

    for key in pairs(getUnlockedStyles()) do
        keys[#keys + 1] = key
    end

    return keys
end

function m.BuyWeaponStyle(key, cb)
    m:EmitServerCb('buyWeaponStyle', cb, key)
end

function m.SetWeaponStyleChoice(kind, slot, key)
    local kvpKey = CPlayer.GetCharacterExclusiveKvpKey(STYLES_KVP_KEY)
    if not kvpKey then
        return false
    end

    if key then
        local style = m.GetWeaponStyleOfKind(key, kind)
        if not style or style.slot ~= slot or not m.IsWeaponStyleUnlocked(style, kind) then
            return false
        end

        if m.IsDefaultWeaponStyle(style) then
            key = nil
        end
    end

    local choices = readChoices()
    local ofKind = choices[kind] or {}

    ofKind[slot] = key
    choices[kind] = next(ofKind) and ofKind or nil

    if next(choices) then
        SetResourceKvp(kvpKey, json.encode(choices))
    else
        DeleteResourceKvp(kvpKey)
    end

    m:Thread(function()
        m.RefreshWeaponHandStyles()
    end)

    return true
end

function m.IsWeaponStyleAvailable(style)
    local dict = style.dict
    if not dict then
        return true
    end

    local available = availableDicts[dict]

    if available == nil then
        available = DoesAnimDictExist(dict) and true or false
        availableDicts[dict] = available
    end

    return available
end

local function findChosenStyle(kind, slot)
    local ofKind = readChoices()[kind]

    return resolveChoice(kind, slot, ofKind and ofKind[slot])
end

function m.GetWeaponStyle(weaponHash, slot)
    local weapon = weaponHash and m.GetWeapon(weaponHash)
    local kind = weapon and m.GetWeaponStyleKind(weapon)
    local style = kind and findChosenStyle(kind, slot)
    if style and m.IsWeaponStyleAvailable(style) then
        return style
    end

    return m.GetDefaultWeaponStyle(slot)
end

local function waitClipStarted(ped, style)
    local timeout = GetGameTimer() + CLIP_START_TIMEOUT
    while not IsEntityPlayingAnim(ped, style.dict, style.clip, 3) and GetGameTimer() < timeout do
        Wait(0)
    end
end

local function holdClipPose(ped, style, speed)
    local holdId = clipHoldIds:NextId()
    clipHolds[ped] = holdId

    m:Thread(function()
        Wait(math.floor(style.length / speed))

        if clipHolds[ped] == holdId and IsEntityPlayingAnim(ped, style.dict, style.clip, 3) then
            SetEntityAnimSpeed(ped, style.dict, style.clip, 0.0)
        end
    end)
end

function m.PlayWeaponStyleClip(ped, style)
    local speed, at = m.GetWeaponStyleTiming(style)
    local freeDict = GAME.RequestAnimDict(style.dict)
    local coords = GetEntityCoords(ped)
    local startTime = style.reverse and 1.0 or style.from or 0.0

    TaskPlayAnimAdvanced(ped, style.dict, style.clip, coords.x, coords.y, coords.z, 0.0, 0.0, GetEntityHeading(ped), 8.0, 3.0, -1, DEFAULT_CLIP_FLAGS, startTime, 0, 0)
    waitClipStarted(ped, style)

    if style.reverse then
        SetEntityAnimSpeed(ped, style.dict, style.clip, -speed)
    elseif speed ~= 1.0 then
        SetEntityAnimSpeed(ped, style.dict, style.clip, speed)
    end

    freeDict()

    if style.length then
        holdClipPose(ped, style, speed)
    end

    return at or 0
end

function m.StopWeaponStyleClip(ped, style)
    clipHolds[ped] = nil
    StopAnimTask(ped, style.dict, style.clip, -4.0)
end

local applied = { ped = nil, carry = nil, aim = nil }

local heldAimClipsets = {}

local function loadClipset(clipset)
    if HasAnimSetLoaded(clipset) then
        return true
    end

    RequestAnimSet(clipset)

    local timeout = GetGameTimer() + CLIPSET_LOAD_TIMEOUT
    while not HasAnimSetLoaded(clipset) and GetGameTimer() < timeout do
        Wait(0)
    end

    return HasAnimSetLoaded(clipset)
end

local function waitClipsetsLoaded(clipsets, isAborted)
    if not clipsets then
        return
    end

    local timeout = GetGameTimer() + CLIPSET_LOAD_TIMEOUT

    for i = 1, #clipsets do
        while not HasClipSetLoaded(clipsets[i]) and GetGameTimer() < timeout and not (isAborted and isAborted()) do
            Wait(0)
        end
    end
end

local function setAimOverride(ped, override)
    SetWeaponAnimationOverride(ped, override and GetHashKey(override) or DEFAULT_AIM_OVERRIDE)
end

local function getHeldWeaponKind()
    local activeWeapon = m.activeWeapon
    if not activeWeapon or activeWeapon.lock then
        return nil
    end

    local weapon = m.GetWeapon(activeWeapon.name)
    return weapon and m.GetWeaponStyleKind(weapon) or nil
end

local function getWantedHandStyles()
    local kind = getHeldWeaponKind()
    if not kind then
        return nil, nil, nil
    end

    local carry = findChosenStyle(kind, 'carry')
    local aim = findChosenStyle(kind, 'aim')
    return carry and m.IsWeaponStyleAvailable(carry) and carry.clipset or nil, aim and aim.override or nil, aim and aim.clipsets or nil
end

local function applyCarryClipset(ped, clipset)
    if not clipset then
        ResetPedWeaponMovementClipset(ped)
        return
    end

    if loadClipset(clipset) and applied.carry == clipset and applied.ped == ped then
        SetPedWeaponMovementClipset(ped, clipset)
    end
end

local function wantAimClipsets(wanted, style)
    local clipsets = style and style.clipsets
    if not clipsets then
        return
    end

    for i = 1, #clipsets do
        wanted[clipsets[i]] = true
    end
end

function m.SyncWeaponAimClipsets(previewed)
    local wanted = {}

    wantAimClipsets(wanted, previewed)

    for _, kind in ipairs(m.WEAPON_STYLE_KINDS) do
        wantAimClipsets(wanted, findChosenStyle(kind, 'aim'))
    end

    for clipset in pairs(wanted) do
        if not heldAimClipsets[clipset] then
            heldAimClipsets[clipset] = true
            RequestClipSet(clipset)
        end
    end
end

SEED.On('playerSpawned', function()
    m.SyncWeaponAimClipsets()
end)

local function publishAimOverride(override)
    if override == aimPublication.wanted then
        return
    end

    aimPublication.wanted = override

    local publicationId = aimPublication.ids:NextId()

    m:Thread(function()
        Wait(400)

        if aimPublication.ids.idTracker ~= publicationId or aimPublication.wanted == aimPublication.sent then
            return
        end

        aimPublication.sent = aimPublication.wanted
        LocalPlayer.state:set(AIM_OVERRIDE_STATE, aimPublication.sent, true)
    end)
end

local function applyRemoteAim(serverId, remoteAim)
    local player = GetPlayerFromServerId(serverId)
    if player == -1 then
        remoteAim.ped = nil
        return
    end

    local ped = GetPlayerPed(player)
    if ped ~= 0 and ped ~= remoteAim.ped then
        remoteAim.ped = ped
        SetWeaponAnimationOverride(ped, remoteAim.hash)
    end
end

local function startRemoteAimScan()
    if remoteAims.isScanning then
        return
    end

    remoteAims.isScanning = true

    m:Thread(function()
        while next(remoteAims.byServerId) do
            Wait(1000)

            for serverId, remoteAim in pairs(remoteAims.byServerId) do
                applyRemoteAim(serverId, remoteAim)
            end
        end

        remoteAims.isScanning = false
    end)
end

local function setRemoteAim(serverId, override)
    local hash = hashByAimOverride[override]
    local remoteAim = remoteAims.byServerId[serverId]

    if not hash then
        if remoteAim then
            remoteAims.byServerId[serverId] = nil

            if remoteAim.ped and DoesEntityExist(remoteAim.ped) then
                SetWeaponAnimationOverride(remoteAim.ped, DEFAULT_AIM_OVERRIDE)
            end
        end

        return
    end

    if remoteAim and remoteAim.hash == hash then
        return
    end

    remoteAim = { hash = hash }
    remoteAims.byServerId[serverId] = remoteAim

    applyRemoteAim(serverId, remoteAim)
    startRemoteAimScan()
end

AddStateBagChangeHandler(AIM_OVERRIDE_STATE, nil, function(bagName, _, value)
    local serverId = GAME.GetPlayerServerIdFromStateBagName(bagName)
    if not serverId or serverId == 0 or serverId == CPlayer().ServerID then
        return
    end

    setRemoteAim(serverId, value)
end)

AddEventHandler('onPlayerDropped', function(serverId)
    remoteAims.byServerId[serverId] = nil
end)

m:OnStart(function()
    local localServerId = CPlayer().ServerID

    setAimOverride(CPlayer().Ped, nil)

    for _, player in ipairs(GetActivePlayers()) do
        local serverId = GetPlayerServerId(player)

        if serverId ~= localServerId then
            setRemoteAim(serverId, Player(serverId).state[AIM_OVERRIDE_STATE])
        end
    end

    if LocalPlayer.state[AIM_OVERRIDE_STATE] ~= nil then
        LocalPlayer.state:set(AIM_OVERRIDE_STATE, nil, true)
    end
end)

local function restoreHandStyles(ped)
    local carry, aim, aimClipsets = getWantedHandStyles()

    applied.ped = ped
    applied.carry = carry
    applied.aim = aim

    m.SyncWeaponAimClipsets()
    waitClipsetsLoaded(aimClipsets)
    setAimOverride(ped, aim)
    publishAimOverride(aim)
    applyCarryClipset(ped, carry)
end

function m.RefreshWeaponHandStyles()
    if m.IsWeaponStylePreviewing() then
        return
    end

    local ped = CPlayer().Ped
    local carry, aim, aimClipsets = getWantedHandStyles()

    if applied.ped ~= ped then
        applied.ped = ped
        applied.carry = nil
        applied.aim = nil
    end

    m.SyncWeaponAimClipsets()

    if aim ~= applied.aim then
        applied.aim = aim
        waitClipsetsLoaded(aimClipsets)
        setAimOverride(ped, aim)
    end

    publishAimOverride(aim)

    if carry ~= applied.carry then
        applied.carry = carry
        applyCarryClipset(ped, carry)
    end
end

function m.GetWeaponStyleCatalog()
    local entries = {}

    for _, kind in ipairs(m.WEAPON_STYLE_KINDS) do
        for _, slot in ipairs(m.WEAPON_STYLE_SLOTS) do
            local styles = m.GetWeaponStylesFor(kind, slot)

            for i = 1, #styles do
                local style = styles[i]

                if m.IsWeaponStyleAvailable(style) then
                    entries[#entries + 1] = {
                        id = ('%s:%s'):format(kind, style.key),
                        key = style.key,
                        kind = kind,
                        slot = slot,
                        title = i18n(style.label),
                        isDefault = m.IsDefaultWeaponStyle(style) or nil,
                        price = m.GetWeaponStylePrice(style, kind)
                    }
                end
            end
        end
    end

    return entries
end

function m.IsWeaponStylePreviewing()
    return playerPreview ~= nil
end

local function cleanupPreview(current)
    if not current or playerPreview ~= current then
        return
    end

    playerPreview = nil

    local ped = current.ped
    local style = current.style

    if style.clip then
        m.StopWeaponStyleClip(ped, style)
    end

    if current.hasAim then
        ClearPedTasks(ped)
        setAimOverride(ped, nil)
    end

    if current.hasCarry then
        ResetPedWeaponMovementClipset(ped)
    end

    if current.onHeldWeapon then
        restoreHandStyles(ped)
    end

    if current.onEnded then
        current.onEnded()
    end
end

function m.StopWeaponStylePreview()
    cleanupPreview(playerPreview)
end

local function isPreviewRunning(current)
    if playerPreview ~= current or CPlayer().Dead then
        return false
    end

    if current.onHeldWeapon then
        return getHeldWeaponKind() == current.kind
    end

    return not m.IsWeaponAnimPlaying()
end

local function waitPreview(current, duration)
    local untilTime = GetGameTimer() + duration
    while GetGameTimer() < untilTime do
        if not isPreviewRunning(current) then
            return false
        end

        Wait(PREVIEW_POLL_INTERVAL)
    end

    return isPreviewRunning(current)
end

local function previewDraw(current)
    m.PlayWeaponStyleClip(current.ped, current.style)
    waitPreview(current, m.WEAPON_STYLE_WINDOWS.draw)
end

local function previewHolster(current)
    m.PlayWeaponStyleClip(current.ped, current.style)
    waitPreview(current, m.WEAPON_STYLE_WINDOWS.holster)
end

local function previewCarry(current)
    local clipset = current.style.clipset
    if clipset then
        if not loadClipset(clipset) or not isPreviewRunning(current) then
            return
        end

        current.hasCarry = true
        SetPedWeaponMovementClipset(current.ped, clipset)
    else
        ResetPedWeaponMovementClipset(current.ped)
    end

    waitPreview(current, PREVIEW_CARRY_DURATION)
end

local function previewAim(current)
    local ped = current.ped

    current.hasAim = true
    m.SyncWeaponAimClipsets(current.style)
    waitClipsetsLoaded(current.style.clipsets, function()
        return not isPreviewRunning(current)
    end)

    if not isPreviewRunning(current) then
        return
    end

    setAimOverride(ped, current.style.override)

    local target = GetOffsetFromEntityInWorldCoords(ped, 0.0, 12.0, 0.8)
    TaskAimGunAtCoord(ped, target.x, target.y, target.z, PREVIEW_AIM_DURATION, false, false)
    waitPreview(current, PREVIEW_AIM_DURATION)
end

local PREVIEWS <const> = {
    draw = previewDraw,
    holster = previewHolster,
    carry = previewCarry,
    aim = previewAim
}

local function canPreview()
    local player = CPlayer()

    if not player.Exist or player.Dead or not player.OnFoot then
        return false
    end

    if m.IsWeaponAnimPlaying() then
        return false
    end

    return not CPlayer.GetResetFlag(E.PlayerResetFlags.BlockWeaponEquipment)
end

function m.PreviewWeaponStyle(kind, key, onEnded)
    local style = m.GetWeaponStyleOfKind(key, kind)
    if not style or not m.IsWeaponStyleAvailable(style) then
        return false
    end

    local onHeldWeapon = style.slot == 'carry' or style.slot == 'aim'
    if onHeldWeapon and getHeldWeaponKind() ~= kind then
        m.StopWeaponStylePreview()

        return false
    end

    cleanupPreview(playerPreview)

    if not canPreview() then
        GAME.Notification(i18n('weapons_style_preview_blocked'))

        return false
    end

    local current = {
        ped = CPlayer().Ped,
        kind = kind,
        style = style,
        hasCarry = false,
        hasAim = false,
        onHeldWeapon = onHeldWeapon,
        onEnded = onEnded
    }

    playerPreview = current

    m:Thread(function()
        PREVIEWS[style.slot](current)

        cleanupPreview(current)
    end)

    return true
end