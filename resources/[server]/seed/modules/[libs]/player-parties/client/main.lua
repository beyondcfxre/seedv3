--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("player-parties")
local CFG = m:CFG()

local targetSelection = Modules.Get("target-selection")

local ui = Modules.Get("ui")

local currentParty

function m.GetCurrentParty()
    return currentParty
end

function m.RemoveCurrentParty()
    currentParty = nil

    m:Emit('partyRemoved')
end

function m.SetNewOwnership(newOwnerId)
    if not currentParty then return end
    currentParty.playerHostServerId = newOwnerId
end

function m.LeaveParty()
    local p = promise.new()
    m:TriggerServerCallback("leaveParty", function(err)
        p:resolve(err)
    end)
    local err = Citizen.Await(p)
    if err then
        return GAME.Notification(CFG.Errors[err])
    end
    GAME.Notification(i18n("parties_left"))
    PlaySoundFrontend(-1, "Enter_1st", "GTAO_FM_Events_Soundset")
    m.RemoveCurrentParty()
end

function m.InvitePlayerToParty(afterSelectCb, successCb, cancelCb)
    targetSelection.StartSelection(false, true, function(selectedPlayer, selectedPlayerServerId)
        if afterSelectCb then
            afterSelectCb()
        end

        m:TriggerServerCallback("invitePlayerToParty", function(errorCode)
            if errorCode then
                return GAME.Notification(CFG.Errors[errorCode])
            end
            GAME.Notification(i18n("parties_player_invited"))

            if successCb then
                successCb()
            end
        end, selectedPlayerServerId)
    end, function()
        if cancelCb then
            cancelCb()
        end
    end)
end

function m.InviteNearbyPlayers(successCb)
    local players = GAME.GetPlayersInArea(nil, CFG.InviteAroundRadius, nil, { [PlayerId()] = true })
    if #players == 0 then
        return GAME.Notification(i18n("parties_no_player_nearby"))
    end

    local invited = 0
    for i = 1, #players do
        local p = promise.new()
        m:TriggerServerCallback("invitePlayerToParty", function(errorCode)
            p:resolve(errorCode)
        end, GetPlayerServerId(players[i]))
        if not Citizen.Await(p) then
            invited += 1
        end
    end

    GAME.Notification(invited > 1 and i18n("parties_players_invited_plural", invited) or i18n("parties_players_invited", invited))

    if invited > 0 and successCb then
        successCb()
    end
end

function m.StartParty(successCb)
    m:TriggerServerCallback("startParty", function(errorCode)
        if errorCode then
            return GAME.Notification(CFG.Errors[errorCode] or errorCode)
        end

        GAME.Notification(i18n("parties_started"))
        PlaySoundFrontend(-1, "Enter_1st", "GTAO_FM_Events_Soundset")

        if successCb then
            successCb()
        end
    end)
end

m:OnNet("setParty", function(partyData)
    IO.Debug(("Party set to: %s"):format(json.encode(partyData)))
    currentParty = partyData
    GAME.Notification(i18n("parties_joined"))
end)

m:OnNet("partyRemoved", function()
    IO.Debug("Party removed")
    GAME.Notification(i18n("parties_ended"))
    m.RemoveCurrentParty()
end)

m:OnNet("playerJoined", function(playerId, playerLeaderboard, playerPartyState)
    if not currentParty then
        return
    end
    if not currentParty.players then
        currentParty.players = {}
    end
    currentParty.players[playerId] = playerPartyState

    m:Emit('playerJoined', playerId, playerLeaderboard, playerPartyState)
end)

m:OnNet("playerLeft", function(playerId, newOwnerId)
    if not currentParty then return end

    currentParty.players[playerId] = nil

    if newOwnerId then
        currentParty.playerHostServerId = newOwnerId
    end
end)

m:OnNet("stateChanged", function(newState)
    if not currentParty then return end

    currentParty.state = newState
    local playersLen <const> = Utils.Table.Length(currentParty.players)
    if newState == m.PlayerPartyState.PLAYING then
        if currentParty.extra.noBigMessage then return end
        SetTimeout(500, function()
            ui.ShowSplash(("~y~%s"):format(currentParty.type:upper()), playersLen > 1 and i18n("parties_started_with_plural", playersLen) or i18n("parties_started_with", playersLen), 4500)
            PlaySoundFrontend(-1, "CHECKPOINT_PERFECT", "HUD_MINI_GAME_SOUNDSET")
            PlaySoundFrontend(-1, "Criminal_Damage_High_Value", "GTAO_FM_Events_Soundset")
        end)
    end
end)

m:OnNet("invited", function(hostServerId, hostDisplayName, partyType)
    if currentParty then
        return
    end

    GAME.ChoiceNotification(i18n("parties_title"), i18n("parties_invitation", partyType), i18n("parties_invitation_body", hostDisplayName), "CHAR_ACTING_UP", nil, function()
        m:EmitServer("acceptPartyInvitation", hostServerId)
    end, function()
        m:EmitServer("declinePartyInvitation", hostServerId)
    end)
end)
