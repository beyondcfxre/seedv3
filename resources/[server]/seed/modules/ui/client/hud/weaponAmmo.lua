--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ui")

if not IS_GTA5 then
    return
end

local weaponsMod = Modules.Get("weapons")

local CLIP_ICON_TXD <const> = "seed_weapon_ammo"
local CLIP_ICON_TXN <const> = "clip"

local DIGITS_TXN <const> = "digits"
local DIGIT_CELL_WIDTH <const> = 110 / 120
local DIGIT_CELL_HEIGHT <const> = 128 / 120
local DIGIT_ADVANCE <const> = 0.8474

local DIGIT_HEIGHT <const> = 0.6

local MUZZLE_BONE <const> = "gun_muzzle"

local WEAPON_AMMO_GAP <const> = 0.12

local CLIP_TEXT_HEIGHT <const> = 0.0516
local ROW_HEIGHT <const> = 0.0253
local ICON_SHADOW_DROP <const> = 0.0014

local GAP_Y <const> = 0.005
local GAP_X <const> = GAP_Y * 0.4

local BLOCK_TOP <const> = -(CLIP_TEXT_HEIGHT + GAP_Y + ROW_HEIGHT) * 0.5

local TEXT_CAP_CENTRE <const> = 0.58

local MAGAZINES_ALPHA <const> = 178
local ICON_ALPHA <const> = 125
local ICON_SHADOW_ALPHA <const> = 190

local MAGAZINES_REFRESH_DELAY <const> = 200

m.weaponAmmoEnabled = true

function m.SetWeaponAmmoEnabled(enabled)
    m.weaponAmmoEnabled = enabled
end

local HIDDEN_WEAPONS <const> = {
    [`weapon_laser`] = true,
    [`weapon_laser2`] = true
}

local magazinesWeapon, magazinesCount, magazinesRefreshAt = nil, 0, 0

local function usesAmmo(weaponHash)
    if HIDDEN_WEAPONS[weaponHash] then
        return false
    end

    local weapon <const> = weaponsMod.GetWeapon(weaponHash)
    local groupCfg <const> = weapon and GlobalCFG.WeaponsGroups[weapon.group]

    return groupCfg ~= nil and not groupCfg.noAmmo and weapon.defaultClipSize > 0
end

local function countMagazines(weaponHash)
    local weapon <const> = weaponsMod.GetWeapon(weaponHash)
    local clipName <const> = weapon and weapon:GetClipName()

    if not clipName then
        return 0
    end

    local clipItems <const> = CPlayer.GetCharacterInventory():GetItems(clipName)
    local count = 0

    for i = 1, #clipItems do
        count = count + clipItems[i].amount
    end

    return count
end

local function magazinesFor(weaponHash)
    local now <const> = GetGameTimer()

    if weaponHash ~= magazinesWeapon or now >= magazinesRefreshAt then
        magazinesWeapon, magazinesCount, magazinesRefreshAt =
            weaponHash, countMagazines(weaponHash), now + MAGAZINES_REFRESH_DELAY
    end

    return magazinesCount
end

local function drawAmmo(origin, clip, magazines, sizeX, sizeY, roll)
    local cos <const>, sin <const> = math.cos(roll), math.sin(roll)
    local heading <const> = math.deg(roll)

    local function drawSprite(txn, x, y, width, height, u1, u2, alpha)
        local screenX <const> = origin.x + (x * cos - y * sin) * sizeX
        local screenY <const> = origin.y + (x * sin + y * cos) * sizeY

        DrawSpriteUv(
            CLIP_ICON_TXD, txn, screenX, screenY + ICON_SHADOW_DROP * sizeY, width * sizeX, height * sizeY,
            u1, 0.0, u2, 1.0, heading, 0, 0, 0, ICON_SHADOW_ALPHA
        )
        DrawSpriteUv(
            CLIP_ICON_TXD, txn, screenX, screenY, width * sizeX, height * sizeY,
            u1, 0.0, u2, 1.0, heading, 255, 255, 255, alpha
        )
    end

    local function drawDigits(text, x, y, textHeight, alpha)
        local height <const> = textHeight * DIGIT_HEIGHT
        local advance <const> = height * DIGIT_ADVANCE

        for i = 1, #text do
            local digit <const> = text:byte(i) - 48

            drawSprite(
                DIGITS_TXN, x + (i - (#text + 1) * 0.5) * advance, y,
                height * DIGIT_CELL_WIDTH, height * DIGIT_CELL_HEIGHT, digit / 10, (digit + 1) / 10, alpha
            )
        end
    end

    local magazinesText <const> = tostring(magazines)
    local magazinesWidth <const> = #magazinesText * ROW_HEIGHT * DIGIT_HEIGHT * DIGIT_ADVANCE

    local rowWidth <const> = ROW_HEIGHT + GAP_X + magazinesWidth
    local iconX <const> = (ROW_HEIGHT - rowWidth) * 0.5
    local magazinesX <const> = (rowWidth - magazinesWidth) * 0.5

    local rowTop <const> = BLOCK_TOP + CLIP_TEXT_HEIGHT + GAP_Y
    local iconY <const> = rowTop + ROW_HEIGHT * TEXT_CAP_CENTRE

    drawDigits(tostring(clip), 0.0, BLOCK_TOP + CLIP_TEXT_HEIGHT * TEXT_CAP_CENTRE, CLIP_TEXT_HEIGHT, 255)
    drawSprite(CLIP_ICON_TXN, iconX, iconY, ROW_HEIGHT, ROW_HEIGHT, 0.0, 1.0, ICON_ALPHA)
    drawDigits(magazinesText, magazinesX, iconY, ROW_HEIGHT, MAGAZINES_ALPHA)
end

function m.UpdateWeaponAmmo()
    local ped <const> = CPlayer().Ped
    local weapon <const> = CPlayer().Weapon

    if not m.weaponAmmoEnabled or not m.hudVisible or not usesAmmo(weapon) then
        return
    end

    local weaponEntity <const> = GetCurrentPedWeaponEntityIndex(ped)

    if
        weaponEntity == 0 or
        not GetPedConfigFlag(ped, rageE.PedConfigFlags.IsAimingGun, true) and
        (GetAmmoInPedWeapon(ped, weapon) > 0 or not GAME.IsPressingAimControl())
    then
        return
    end

    local success <const>, clip <const> = GetAmmoInClip(ped, weapon)

    if not success then
        return
    end

    local camCoords <const> = GetFinalRenderedCamCoord()
    local weaponForward <const>, _, weaponUp <const>, weaponCoords <const> = GetEntityMatrix(weaponEntity)
    local muzzleBone <const> = GetEntityBoneIndexByName(weaponEntity, MUZZLE_BONE)
    local anchor <const> = muzzleBone ~= -1 and GetWorldPositionOfEntityBone(weaponEntity, muzzleBone) or weaponCoords
    local anchorDistance <const> = #(anchor - camCoords)
    local scale <const> = math.min(anchorDistance / 0.75, 1.0)
    local viewMode <const> = GetCamViewModeForContext(GetCamActiveViewModeContext())
    local side <const> = viewMode == 4 and -1.0 or 1.0
    local coords <const> = anchor - weaponForward * (WEAPON_AMMO_GAP * scale * side)

    local camRot <const> = GetFinalRenderedCamRot(2)
    local forward <const> = Utils.Math.RotationToDirection(camRot)
    local flatRight <const> = glm.normalize(glm.cross(forward, vector3(0.0, 0.0, 1.0)))
    local flatUp <const> = glm.cross(flatRight, forward)
    local camRoll <const> = math.rad(camRot.y)
    local right <const> = flatRight * math.cos(camRoll) - flatUp * math.sin(camRoll)
    local up <const> = flatUp * math.cos(camRoll) + flatRight * math.sin(camRoll)
    local relative <const> = coords - camCoords
    local depth <const> = glm.dot(relative, forward)

    if depth <= 0.0 then
        return
    end

    local resolution <const> = GAME.GetScreenResolution()
    local aspect <const> = resolution.x / resolution.y
    local fovScale <const> = 2.0 * math.tan(math.rad(GetFinalRenderedCamFov()) * 0.5)
    local view <const> = depth * fovScale

    local origin <const> = vector2(
        0.5 + glm.dot(relative, right) / (view * aspect),
        0.5 - glm.dot(relative, up) / view
    )

    local sizeY <const> = scale / (anchorDistance * fovScale)
    local roll <const> = math.atan(glm.dot(weaponUp, right), glm.dot(weaponUp, up))

    drawAmmo(origin, clip, magazinesFor(weapon), sizeY / aspect, sizeY, roll)
end

m:On("ready", function()
    local txd <const> = CreateRuntimeTxd(CLIP_ICON_TXD)

    CreateRuntimeTextureFromImage(txd, CLIP_ICON_TXN, ("%s/assets/clip.png"):format(m:GetPath()))
    CreateRuntimeTextureFromImage(txd, DIGITS_TXN, ("%s/assets/digits.png"):format(m:GetPath()))
end)
