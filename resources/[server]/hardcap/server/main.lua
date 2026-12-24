local Hardcap = {}
Hardcap.maxPlayers = 0
Hardcap.enabled = false

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    local maxClients = GetConvarInt('sv_maxclients', 32)
    local hardcapVal = GetConvarInt('hardcap_max_players', 0)

    if hardcapVal > 0 and hardcapVal <= maxClients then
        Hardcap.maxPlayers = hardcapVal
        Hardcap.enabled = true
        print(('^2[hardcap]^7 Limite active: %d joueurs max'):format(Hardcap.maxPlayers))
    else
        Hardcap.enabled = false
        print(('^3[hardcap]^7 Desactive (hardcap_max_players invalide, sv_maxclients=%d)'):format(maxClients))
    end
end)

local function isOverCap()
    local count = GetNumPlayerIndices()
    return count > Hardcap.maxPlayers, count
end

local function rejectPlayer(player)
    DropPlayer(player, 'Le serveur est plein (hardcap). Reessayez plus tard.')
end

RegisterNetEvent('hardcap:playerActivated')
AddEventHandler('hardcap:playerActivated', function()
    local source = source
    if not Hardcap.enabled then
        return
    end

    local over, count = isOverCap()
    if over then
        rejectPlayer(source)
    end
end)

CreateThread(function()
    while true do
        Wait(5000)

        if Hardcap.enabled then
            local over, count = isOverCap()
            if over then
                local players = GetPlayers()
                local lastPlayer = players[#players]
                if lastPlayer then
                    local pid = tonumber(lastPlayer)
                    if pid then
                        rejectPlayer(pid)
                    end
                end
            end
        end
    end
end)

exports('IsOverCap', isOverCap)
exports('GetMaxPlayers', function() return Hardcap.maxPlayers end)
exports('GetCurrentCount', function() return #GetPlayers() end)
