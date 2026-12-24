--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("paintball-gta5")

local worldEditorMod = Modules.Get("world-editor")

local parties = Modules.Get("player-parties")

local weaponsMod = Modules.Get("weapons")

local ui = Modules.Get("ui")

local inventory = Modules.Get("inventory")

local audio = Modules.Get("audio")

if not HAS_ASSET("dl_paintball_field") then
    IO.Warn("paintball: asset dl_paintball_field is not loaded, activity disabled")
    return
end

local match = nil
local splats = {}
local weaponDisabled = nil

local function isMarker(weaponHash)
    local manager = worldEditorMod.GetNodeManager("paintball-arenas")

    for _, arena in pairs(manager and manager:GetAllNodes() or {}) do
        if arena:HasWeapon(weaponHash) then
            return true
        end
    end

    return false
end

local function getWeaponInfoPanel(weaponHash, label)
    local fireRate = 1 / math.max(GetWeaponTimeBetweenShots(weaponHash), 0.01)
    local spread = GetWeaponAccuracySpread(weaponHash)
    local recoil = GetWeaponRecoilShakeAmplitude(weaponHash)

    return {
        title = label,
        stats = {
            { label = i18nU("fire_rate"), value = math.min(fireRate * 10, 100), text = i18n("shots_per_second", Utils.Math.Round(fireRate, 1)) },
            { label = i18nU("accuracy"), value = Utils.Math.Round(math.max(100 - spread * 20, 0)) },
            { label = i18nU("stability"), value = Utils.Math.Round(math.max(100 - recoil * 100, 0)) }
        }
    }
end

local function setBlankshot(weaponHash)
    if weaponDisabled then
        SetWeaponDamageModifier(weaponDisabled.weaponHash, weaponDisabled.damageModifier)
        weaponDisabled = nil
    end

    if weaponHash then
        weaponDisabled = { weaponHash = weaponHash, damageModifier = GetWeaponDamageModifier(weaponHash) }
        SetWeaponDamageModifier(weaponHash, 0.01)
    end
end

local function sendMatch(visible)
    local teamLabels = {}
    if match and not match.ffa then
        for i = 1, #match.arena.teams do
            teamLabels[i] = match.arena.teams[i].label
        end
    end

    ui.SendHud({
        action = "paintball_setMatch",
        visible = visible,
        duration = match and match.duration or 0,
        round = 1,
        rounds = match and match.rounds or 0,
        ownServerId = CPlayer().ServerID,
        teams = teamLabels
    })
end

local function playSplash(coords, color)
    UseParticleFxAsset(m.SplatFx.asset)
    SetParticleFxNonLoopedColour(color[1] / 255.0, color[2] / 255.0, color[3] / 255.0)
    StartParticleFxNonLoopedAtCoord(m.SplatFx.name, coords.x, coords.y, coords.z, 0.0, 0.0, 0.0, m.SplatFx.scale, false, false, false)
end

local function cleanField()
    RemoveDecalsInRange(m.FieldCenter.x, m.FieldCenter.y, m.FieldCenter.z, m.FieldRadius)
    splats = {}
end

local function announceRound(round, rounds)
    ui.ShowSplash(("~y~%s"):format(i18n("paintball_round_started", round, rounds)), "", 3000)
    PlaySoundFrontend(-1, "CHECKPOINT_PERFECT", "HUD_MINI_GAME_SOUNDSET", false)
    PlaySoundFrontend(-1, "Criminal_Damage_High_Value", "GTAO_FM_Events_Soundset", false)
end

local function wearOutfit(current)
    local outfit = nil
    for _, arenaOutfit in ipairs(current.arena.outfits) do
        if GetHashKey(arenaOutfit.model) == CPlayer.GetModel() then
            outfit = { mask = arenaOutfit.mask, maskTexture = arenaOutfit.maskTexture, kevlar = arenaOutfit.kevlar, kevlarTexture = arenaOutfit.kevlarTexture }
        end
    end

    if not outfit then
        return
    end

    local ids = {}
    for key in pairs(outfit) do
        ids[#ids + 1] = key
    end

    current.oldSkin = CPlayer.GetPartialSkin(ids)
    CPlayer.ApplyPartialSkin(outfit)
    CPlayer.SetFlag(E.PlayerFlags.DisableClothesChanges, true)
end

local function sendScores(scores)
    ui.SendHud({ action = "paintball_setScores", scores = scores })
end

local function stopMatch(keepHud)
    if not match then
        return
    end

    local playerPed = CPlayer().Ped

    RemoveWeaponFromPed(playerPed, match.weapon)
    SetCurrentPedWeapon(playerPed, `weapon_unarmed`, true)
    setBlankshot(nil)
    CPlayer.SetFlag(E.PlayerFlags.AllowViolentActions, nil)

    inventory.SetInventoryOpenable(true)

    if match.oldSkin then
        CPlayer.ApplyPartialSkin(match.oldSkin)
        CPlayer.SetFlag(E.PlayerFlags.DisableClothesChanges, nil)
    end

    TriggerMusicEvent(m.MusicStopEvent)
    cleanField()

    match = nil

    if not keepHud then
        sendMatch(false)
    end
end

local function startHitThread()
    m:Thread(function()
        local hitMessage <const> = { action = "paintball_hit" }

        while match do
            if CPlayer().Shooting then
                SetPedAmmo(CPlayer().Ped, match.weapon, 200)

                local foundEntity, entity = GetEntityPlayerIsFreeAimingAt(CPlayer().ID)

                if foundEntity and IsEntityAPed(entity) and IsPedAPlayer(entity) and not IsEntityDead(entity) then
                    local victimServerId = GetPlayerServerId(NetworkGetPlayerIndexFromPed(entity))

                    if match.ffa or match.teams[victimServerId] ~= match.teams[CPlayer().ServerID] then
                        ui.SendHud(hitMessage)
                        audio.PlaySound("paintball_hit", ("%s/sounds/hitmarker.ogg"):format(m:GetCfxNuiPath()), E.SoundTypes.EFFECT, nil, { volume = 0.8 })
                    end
                end
            end

            Wait(0)
        end
    end)
end

local function addDecal(hitCoords, normal, color)
    local size = m.SplatDecal.size
    local side = vec3(normal.y, -normal.x, 0.0)
    side = #side > 0.01 and side / #side or vec3(1.0, 0.0, 0.0)

    local pos = hitCoords + normal * 0.05
    local decal = AddDecal(m.SplatDecal.type, pos.x, pos.y, pos.z, -normal.x, -normal.y, -normal.z, side.x, side.y, side.z, size, size, color[1] / 255.0, color[2] / 255.0, color[3] / 255.0, 1.0, -1.0, false, false, true)

    splats[#splats + 1] = decal

    if #splats > m.MaxSplats then
        RemoveDecal(table.remove(splats, 1))
    end
end

local function addSplat(arena, coords, direction, teamIndex, isMine)
    local color = arena:GetTeamColor(teamIndex)

    local from = coords - direction
    local to = coords + direction
    local probe = StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, 1 | 8 | 16, 0, 7)
    local _, hit, hitCoords, normal, hitEntity = GetShapeTestResult(probe)

    if not hit or hit == 0 then
        return
    end

    if isMine then
        RemoveParticleFxInRange(hitCoords.x, hitCoords.y, hitCoords.z, 1.0)
    end

    playSplash(hitCoords, color)

    if hitEntity ~= 0 and IsEntityAPed(hitEntity) then
        return
    end

    if not isMine then
        addDecal(hitCoords, normal, color)
        return
    end

    m:Thread(function()
        Wait(0)

        if not match then
            return
        end

        RemoveDecalsInRange(hitCoords.x, hitCoords.y, hitCoords.z, 0.3)
        addDecal(hitCoords, normal, color)
    end)
end

local function startSplatThread()
    m:Thread(function()
        local balls = {}

        while match do
            for serverId, teamIndex in pairs(match.teams) do
                local player = GetPlayerFromServerId(serverId)

                if player ~= -1 then
                    local found, _, ball = GetProjectileNearPed(GetPlayerPed(player), match.weapon, m.FieldRadius * 2, false)

                    if found and ball ~= 0 and not balls[ball] then
                        balls[ball] = { teamIndex = teamIndex, isMine = serverId == CPlayer().ServerID }
                    end
                end
            end

            for ball, data in pairs(balls) do
                if DoesEntityExist(ball) then
                    local velocity = GetEntityVelocity(ball)

                    data.coords = GetEntityCoords(ball)

                    if #velocity > 0.1 then
                        data.velocity = velocity
                    end
                else
                    if data.velocity and #(data.coords - m.FieldCenter) <= m.FieldRadius then
                        local reach = math.max(#data.velocity * GetFrameTime() * 2.0, 1.0)

                        addSplat(match.arena, data.coords, norm(data.velocity) * reach, data.teamIndex, data.isMine)
                    end

                    balls[ball] = nil
                end
            end

            Wait(0)
        end
    end)
end

m:OnNet("matchStarted", function(duration, rounds, weapon, ffa, teams)
    local arena = m.GetArena()
    if not arena then
        return
    end

    match = { arena = arena, duration = duration, rounds = rounds, weapon = weapon, ffa = ffa, teams = teams }

    GAME.RequestNamedPtfxAsset(m.SplatFx.asset)

    inventory.SetInventoryOpenable(false)

    sendMatch(true)

    local activeWeapon = weaponsMod.activeWeapon
    if activeWeapon then
        weaponsMod.UnequipWeapon(activeWeapon.name, activeWeapon.uid)
        weaponsMod:EmitServer("unequipped", activeWeapon.name, activeWeapon.uid, `REASON_UNKNOWN`)
    end

    if not match then
        return
    end

    GiveWeaponToPed(CPlayer().Ped, weapon, 200, false, true)
    setBlankshot(weapon)
    CPlayer.SetFlag(E.PlayerFlags.AllowViolentActions, true)
    startHitThread()
    startSplatThread()

    wearOutfit(match)
    cleanField()

    PrepareMusicEvent(m.MusicStartEvent)
    TriggerMusicEvent(m.MusicStartEvent)
end)

m:OnNet("roundStarted", function(round)
    if not match then
        return
    end

    ui.SendHud({ action = "paintball_setRound", round = round })

    cleanField()
    announceRound(round, match.rounds)
end)

SEED.On("playerTookDamage", function(data)
    local playerPed = CPlayer().Ped

    if data.isWithMeleeWeapon or not data.weaponUsed then return end
    if not isMarker(data.weaponUsed) then return end
    if IsEntityDead(playerPed) then return end
    if data.damagerId == -1 then return end
    if not IsEntityAPed(data.damagerId) and not IsPedAPlayer(data.damagerId) then return end

    audio.PlaySound("paintball_impact", ("%s/sounds/impact.ogg"):format(m:GetCfxNuiPath()), E.SoundTypes.EFFECT, nil, { volume = 0.8 })

    local newHealth = Utils.Math.Round(GetEntityHealth(playerPed) + data.damage)
    local maxHealth = GetEntityMaxHealth(playerPed)

    if newHealth < maxHealth then
        SetEntityHealth(playerPed, newHealth)
    end
end)

m:OnNet("scores", function(scores)
    if not match then
        return
    end

    sendScores(scores)
end)

m:OnNet("matchEnded", function(scores)
    stopMatch(true)
    sendScores(scores)
    ui.SendHud({ action = "paintball_setOver" })
    ui.vueUi:Focus(true, false, "paintball")
end)

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        if data.action ~= "paintball_close" then
            return
        end

        ui.vueUi:Unfocus("paintball")

        if not match then
            sendMatch(false)
        end

        cb({})
    end)
end)

parties:On("partyRemoved", function()
    stopMatch()
end)

function m.OpenPaintballMenu(arena)
    if SEED.Classes.xMenu.IsAnyMenuOpened() then
        return
    end

    m:EmitServerCb("canJoinLobby", function(canJoin)
        if SEED.Classes.xMenu.IsAnyMenuOpened() then
            return
        end

        m.ShowPaintballMenu(arena, canJoin)
    end)
end

function m.ShowPaintballMenu(arena, canJoin)
    local npc = arena.npc

    npc:SetFocused(true)

    local joinButton = canJoin and {
        {
            button = "AddButton",
            cbName = "buttonPress",
            label = i18nU("join_waiting_game"),
            icon = "log-in",
            cb = function(menu)
                m:EmitServerCb("joinLobby", function(errorCode)
                    if errorCode then
                        SEED.Notification(m.Errors[errorCode])
                        return
                    end

                    menu:Show(false)
                end)
            end
        }
    }

    local menu = parties.CreatePartyMenu("paintball", npc, joinButton, function(refreshMenu, partyMenu)
        local rounds = arena.maxRounds
        local weapon = GetHashKey(arena.weapons[1])
        local ffa = false
        local setupMenu = SEED.Classes.xMenu("party_paintball_setup", "PAINTBALL", i18nU("new_game"), true, false)

        setupMenu:AddNumeralList(i18nU("rounds"), 1, arena.maxRounds, nil, arena.maxRounds):SetIcon("repeat"):on("listChange", function(listIndex)
            rounds = listIndex
        end)

        local markerLabels = {}
        for i = 1, #arena.weapons do
            local marker = weaponsMod.GetWeapon(GetHashKey(arena.weapons[i]))
            local name = (marker and marker.name or ""):gsub("^[Pp]aintball%s*", ""):gsub("(%a)2$", "%1 Mk II")
            markerLabels[i] = name ~= "" and name or i18nU("standard")
        end

        local weaponItem = setupMenu:AddList(i18nU("weapon"), markerLabels, nil, 1):SetIcon("crosshair"):SetInfoPanel(getWeaponInfoPanel(weapon, markerLabels[1]))
        weaponItem:on("listChange", function(listIndex)
            weapon = GetHashKey(arena.weapons[listIndex])
            weaponItem:SetInfoPanel(getWeaponInfoPanel(weapon, markerLabels[listIndex]))
        end)

        setupMenu:AddList(i18nU("game_mode"), { i18nU("teams_mode"), i18nU("free_for_all") }, nil, 1):SetIcon("users"):on("listChange", function(listIndex)
            ffa = listIndex == 2
        end)

        setupMenu:AddButton(i18nU("create_game")):SetIcon("check"):on("buttonPress", function()
            m:EmitServerCb("createLobby", function(errorCode)
                setupMenu:Show(false)

                if errorCode then
                    SEED.Notification(m.Errors[errorCode])
                    refreshMenu()
                    return
                end

                SEED.Notification(i18n("paintball_game_created"))
                PlaySoundFrontend(-1, "Enter_1st", "GTAO_FM_Events_Soundset", false)
                refreshMenu()
            end, rounds, weapon, ffa)
        end)

        partyMenu:SwitchTo(setupMenu)
    end, function(_, goingToMenu)
        if goingToMenu then
            return
        end

        npc:SetFocused(false)
    end)

    menu:Show(true)
end
