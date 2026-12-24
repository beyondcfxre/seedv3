--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

if not m then
    return
end

local S = m.Server

local CUFF_DISTANCE <const> = 3.0
local ACTION_COOLDOWN <const> = 3
local ESCAPE_COOLDOWN <const> = 60
local MAX_ESCAPE_ATTEMPTS <const> = 3

local METHODS = m.CuffMethods or { BASIC = 1, POLICE = 2, ALL = 3 }

local cuffSoundCounter = 0

local function playCuffSound(player, kind)
    cuffSoundCounter = cuffSoundCounter + 1

    Player(player.source).state.cuffSound = {
        kind = kind,
        at = GetCloudTimeAsInt(),
        n = cuffSoundCounter,
    }
end

local function applyCuffState(player, state)
    if state then
        player:SetSession('cuffed', state)
        Player(player.source).state.cuffs = {
            by = state.by or 0,
            method = state.method or METHODS.BASIC,
            at = state.at or os.time(),
        }

        local character = player:GetCharacter()

        if character then
            character.extra = character.extra or {}
            character.extra.cuffs = state
        end
    else
        player:ClearSession('cuffed')
        Player(player.source).state.cuffs = nil

        local character = player:GetCharacter()

        if character and character.extra then
            character.extra.cuffs = nil
        end
    end
end

local function canCuff(player, target, method)
    if not target:GetCharacter() then
        return false, i18n('generic_error')
    end

    if player:GetSession('cuffed') then
        return false, i18n('items_cuffs_cannot_while_cuffed')
    end

    if target:GetSession('cuffed') then
        return false, i18n('items_cuffs_already_cuffed')
    end

    if #(player:GetCoords() - target:GetCoords()) > CUFF_DISTANCE then
        return false, i18n('too_far')
    end

    if method ~= METHODS.BASIC and method ~= METHODS.POLICE and method ~= METHODS.ALL then
        return false, i18n('generic_error')
    end

    if not S.HasItem(player, 'handcuffs', 1) then
        return false, i18n('generic_error')
    end

    return true
end

local function canFree(player, target)
    local state = target:GetSession('cuffed')

    if not state then
        return false, i18n('items_cuffs_not_cuffed')
    end

    if #(player:GetCoords() - target:GetCoords()) > CUFF_DISTANCE then
        return false, i18n('too_far')
    end

    if S.HasItem(player, 'cuff_keys', 1) then
        return true
    end

    if state.method == METHODS.ALL and S.HasItem(player, 'advanced_lockpick', 1) then
        return true
    end

    return false, i18n('generic_error')
end

m:OnNet('handcuffs:handcuff', function(playerId, targetId, wannaCuff, method)
    local player = SEED.GetPlayer(playerId)
    local target = SEED.GetPlayer(targetId)

    if not player or not target or player == target then
        return
    end

    local now = os.time()

    if now - (player:GetSession('cuffs:lastAction') or 0) < ACTION_COOLDOWN then
        return
    end

    player:SetSession('cuffs:lastAction', now)

    if wannaCuff == true then
        local ok, err = canCuff(player, target, method)

        if not ok then
            player:Notify(err)
            return
        end

        local state = {
            by = player.source,
            method = method,
            at = now,
            attempts = 0,
        }

        applyCuffState(target, state)

        m:EmitClient('handcuffs:thecuff', target.source, true, player.source, false)
        m:EmitClient('handcuffs:arresting', player.source)
        playCuffSound(target, 'cuff')

        S.Log(player, 'items.cuffs.cuffed', '${actor} a menotté ${target}', {
            target = target,
        })
    else
        local ok, err = canFree(player, target)

        if not ok then
            player:Notify(err)
            return
        end

        applyCuffState(target, nil)

        m:EmitClient('handcuffs:thecuff', target.source, false, player.source, false)
        m:EmitClient('handcuffs:unarresting', player.source)
        playCuffSound(target, 'uncuff')

        S.Log(player, 'items.cuffs.freed', '${actor} a libéré ${target}', {
            target = target,
        })
    end
end)

m:OnNetCb('handcuffs:escapeStart', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    local state = player and player:GetSession('cuffed')

    if not player or not state then
        return reply(false)
    end

    local lastAttempt = player:GetSession('cuffs:lastEscape') or 0

    if os.time() - lastAttempt < ESCAPE_COOLDOWN then
        return reply(false)
    end

    state.attempts = (state.attempts or 0) + 1

    if state.attempts > MAX_ESCAPE_ATTEMPTS then
        return reply(false)
    end

    player:SetSession('cuffs:lastEscape', os.time())
    reply(true)
end)

m:OnNet('handcuffs:escapeCancel', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if player and player:GetSession('cuffed') then
        player:SetSession('cuffs:escaping', false)
    end
end)

m:OnNet('handcuffs:escapeEnd', function(playerId, won)
    local player = SEED.GetPlayer(playerId)
    local state = player and player:GetSession('cuffed')

    if not player or not state then
        return
    end

    player:SetSession('cuffs:escaping', false)

    if won ~= true then
        return
    end

    applyCuffState(player, nil)

    m:EmitClient('handcuffs:thecuff', player.source, false, player.source, false)
    playCuffSound(player, 'uncuff')

    if state.by and SEED.GetPlayer(state.by) then
        m:EmitClient('handcuffs:unarresting', state.by)
    end

    player:Notify(i18n('items_cuffs_escaped'))
    S.Log(player, 'items.cuffs.escaped', '${actor} s’est évadé des menottes', {})
end)

function m.RestoreCuffs(player)
    local character = player:GetCharacter()
    local state = character and character.extra and character.extra.cuffs

    if not state then
        return false
    end

    applyCuffState(player, state)
    m:EmitClient('handcuffs:thecuff', player.source, true, state.by or player.source, true)

    return true
end

function m.ClearCuffs(player)
    applyCuffState(player, nil)
end

SEED.On('player:characterDropped', function(player)
    m.ClearCuffs(player)
end)
