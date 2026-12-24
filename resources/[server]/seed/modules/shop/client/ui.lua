--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('shop')

if IS_PROJECT_ATTRIBUTE('no_shop') then
    return
end

local CFG = m:CFG()

local mysteryCase = iAm('mystery-case')

local pauseMenu = Modules.Get('pausemenu')

local shopUiMessages = {
    ['open_external'] = function(data, cb)
        if data?.snLink then
            SEED.OpenUrl(data.snLink)
            return
        end

        local shopUrl = m.GetShopAuthenticatedUrl(data.path)
        if not shopUrl then
            return
        end

        SEED.OpenUrl(shopUrl)
        cb('ok')
    end,
    ['refreshShop'] = function(data, cb)
        cb(m.GetShopUrl())
    end,
    ['caseClicked'] = function(data, cb)
        local caseType = data.type
        if not caseType then
            cb({ error = 'Une erreur est survenue' })
            return
        end

        mysteryCase.PreviewCasePrizes(caseType)
        cb('ok')
    end,
    ['exitPreview'] = function(data, cb)
        mysteryCase.ExitPreview()
        cb('ok')
    end,
    ['buyCase'] = function(data, cb)
        local caseType = data.type
        local caseAmount = data.amount
        if not caseType or not data.amount or type(caseAmount) ~= "number" then
            IO.Debug("Missing data for buyCase", caseType, caseAmount, type(caseAmount))
            cb({ error = 'Une erreur est survenue' })
            return
        end

        mysteryCase.BuyMysteryCase(caseType, caseAmount)
        cb('ok')
    end,
    ['hideFrame'] = function(data, cb)
        m.ToggleGameUI(nil)
        mysteryCase.ExitPreview()

        pauseMenu.SwallowEscape()
        cb('ok')
    end,
    ['getShopAuthToken'] = function(data, cb)
        m:EmitServerCb('getTempAuthToken', function(loginToken, serverSlug)
            if loginToken then
                cb({ token = loginToken, serverId = serverSlug, characterId = CPlayer.GetCharacterIdentifier() })
            else
                cb({ error = 'Failed to get auth token' })
            end
        end)
    end,
    ['apiCall'] = function(data, cb)
        local payload = {
            route = data.route,
            method = data.method or 'GET',
            queryParams = data.queryParams or {},
            headers = data.headers or {},
            body = data.body or '',
        }

        SEED.EmitServerCb('shop:apiProxy', function(response)
            cb(response)
        end, payload)
    end,
}

SEED.On('nui:ready', function()
    local frame = SEED.AddFrame('shop', ("%s/ui/dist/index.html"):format(m:GetCfxNuiPath()), true)

    frame:on('message', function(data, cb)
        local action = data?.action
        if not action or not shopUiMessages[action] then
            IO.Debug("No linked action in shop for : ", action)
            cb('ok')
            return
        end

        shopUiMessages[action](data, cb)
    end)

    m.frame = frame
end)
