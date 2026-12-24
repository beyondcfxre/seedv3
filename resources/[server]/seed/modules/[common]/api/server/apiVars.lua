--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

API = API or {}

API.Version = '1.0.0'
API.ResourceName = GetCurrentResourceName()

API.Routes = API.Routes or {}

API.PublicRoutes = API.PublicRoutes or {
    ['GET /api/health'] = true,
}

API.RateLimit = API.RateLimit or {
    limit = 120,
    windowMs = 60 * 1000,
}

API.RateBuckets = API.RateBuckets or {}

function API.GetKey()
    return API.__key or GetConvar('seed_apiKey', '')
end

function API.LoadConfig()
    API.__key = GetConvar('seed_apiKey', '')
    API.__bind = GetConvar('seed_apiBind', '0.0.0.0')
    API.__port = GetConvarInt('seed_apiPort', 0)

    if API.__key == '' then
        IO.Warn('api: no seed_apiKey convar set — protected routes answer 503 until a key is configured')
    end
end
