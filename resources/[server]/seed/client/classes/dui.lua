--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local DuiIID = IID.NewFactory()

local duis = {}

local POOL_TXD_NAME = "seed_dui_pool"
local poolTxd = nil

local POOL_BUDGETS <const> = {
    tv = 10,
    gas_pump = 3,
    document = 11,
    default = 2
}

local POOL_FULL_WARN_COOLDOWN_MS <const> = 60000

local pools = {}
local poolFullWarnedAt = {}

local function initPool()
    if poolTxd then
        return
    end

    poolTxd = CreateRuntimeTxd(POOL_TXD_NAME)
end

local function acquirePage(poolName, width, height)
    initPool()

    local pages = pools[poolName]
    if not pages then
        pages = {}
        pools[poolName] = pages
    end

    for i = 1, #pages do
        local page = pages[i]

        if not page.used and page.width == width and page.height == height then
            page.used = true
            return page
        end
    end

    if #pages >= POOL_BUDGETS[poolName] then
        return nil
    end

    local page = {
        used = true,
        txtName = ('dui_%s_%d'):format(poolName, #pages + 1),
        width = width,
        height = height
    }

    pages[#pages + 1] = page
    return page
end

local function warnPoolFull(poolName)
    local timeNow <const> = GetGameTimer()
    local warnedAt <const> = poolFullWarnedAt[poolName]

    if warnedAt and timeNow - warnedAt < POOL_FULL_WARN_COOLDOWN_MS then
        return
    end

    poolFullWarnedAt[poolName] = timeNow

    local urls = {}
    for _, dui in pairs(duis) do
        if dui.poolName == poolName then
            urls[#urls + 1] = dui.url
        end
    end

    IO.Debug(('Dui pool %s full (%d pages):\n%s'):format(poolName, POOL_BUDGETS[poolName], table.concat(urls, '\n')))
end

local Dui = {}

local __instance = {
    __index = Dui,
    __type = "Dui"
}

function Dui.New(duiOptions)
    local poolName <const> = POOL_BUDGETS[duiOptions.pool] and duiOptions.pool or 'default'

    local page = acquirePage(poolName, duiOptions.width, duiOptions.height)
    if not page then
        warnPoolFull(poolName)
        return nil
    end

    local self = setmetatable(EventBase(), __instance)

    local id = DuiIID:NextId()

    if page.duiObject then
        SetDuiUrl(page.duiObject, duiOptions.url)
    else
        page.duiObject = CreateDui(duiOptions.url, duiOptions.width, duiOptions.height)
        page.duiHandle = GetDuiHandle(page.duiObject)
        page.txdObject = CreateRuntimeTextureFromDuiHandle(poolTxd, page.txtName, page.duiHandle)
    end

    local txtName = page.txtName

    self.id = id
    self.page = page
    self.poolName = poolName
    self.debug = duiOptions.debug or false
    self.url = duiOptions.url
    self.duiObject = page.duiObject
    self.duiHandle = page.duiHandle
    self.txdObject = page.txdObject
    self.dictName = POOL_TXD_NAME
    self.txtName = txtName
    self.width = duiOptions.width
    self.height = duiOptions.height
    self.decalManager = SEED.Classes.DecalManager(POOL_TXD_NAME, txtName, duiOptions.width, duiOptions.height, self.debug)

    duis[id] = self

    if self.debug then
        IO.Debug(('Dui %s created (pool %s), url: %s, tex: %s'):format(id, poolName, self.url, self.txtName))
    end

    while not IsDuiAvailable(self.duiObject) do
        Wait(0)
    end

    return self
end

function Dui:Remove()
    if not self.duiObject then
        return
    end

    self.decalManager:RemoveAll()

    SetDuiUrl(self.duiObject, 'about:blank')
    self.page.used = false

    duis[self.id] = nil

    if self.debug then
        IO.Debug(('Dui %s removed'):format(self.id))
    end

    self.duiObject = nil
    self.page = nil
end

function Dui:SetUrl(url)
    self.url = url
    SetDuiUrl(self.duiObject, url)

    if self.debug then
        IO.Debug(('Dui %s url set to %s'):format(self.id, url))
    end
end

function Dui:SendMessage(message)
    SendDuiMessage(self.duiObject, json.encode(message))

    if self.debug then
        IO.Debug(('Dui %s message sent with data :'):format(self.id), json.encode(message, { indent = true }))
    end
end

function SEED.DrawTextureInWorld(dictName, txtName, width, height, pos, rot, size)
    local halfWidth = width / 2 * size
    local halfHeight = height / 2 * size

    local rx = math.rad(rot.x)
    local ry = math.rad(rot.y)
    local rz = math.rad(rot.z)

    local cx, sx = math.cos(rx), math.sin(rx)
    local cy, sy = math.cos(ry), math.sin(ry)
    local cz, sz = math.cos(rz), math.sin(rz)

    local rightX = cy * cz + sy * sx * sz
    local rightY = cx * sz
    local rightZ = -sy * cz + cy * sx * sz

    local upX = -cy * sz + sy * sx * cz
    local upY = cx * cz
    local upZ = sy * sz + cy * sx * cz

    local corner1_X = pos.x - (rightX * halfWidth) - (upX * halfHeight)
    local corner1_Y = pos.y - (rightY * halfWidth) - (upY * halfHeight)
    local corner1_Z = pos.z - (rightZ * halfWidth) - (upZ * halfHeight)

    local corner2_X = pos.x + (rightX * halfWidth) - (upX * halfHeight)
    local corner2_Y = pos.y + (rightY * halfWidth) - (upY * halfHeight)
    local corner2_Z = pos.z + (rightZ * halfWidth) - (upZ * halfHeight)

    local corner3_X = pos.x + (rightX * halfWidth) + (upX * halfHeight)
    local corner3_Y = pos.y + (rightY * halfWidth) + (upY * halfHeight)
    local corner3_Z = pos.z + (rightZ * halfWidth) + (upZ * halfHeight)

    local corner4_X = pos.x - (rightX * halfWidth) + (upX * halfHeight)
    local corner4_Y = pos.y - (rightY * halfWidth) + (upY * halfHeight)
    local corner4_Z = pos.z - (rightZ * halfWidth) + (upZ * halfHeight)

    DrawTexturedPoly(
        corner1_X, corner1_Y, corner1_Z,
        corner2_X, corner2_Y, corner2_Z,
        corner3_X, corner3_Y, corner3_Z,
        255, 255, 255, 255, dictName, txtName, 0.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0, 0.0, 0.0
    )

    DrawTexturedPoly(
        corner1_X, corner1_Y, corner1_Z,
        corner3_X, corner3_Y, corner3_Z,
        corner4_X, corner4_Y, corner4_Z,
        255, 255, 255, 255, dictName, txtName, 0.0, 1.0, 0.0, 1.0, 0.0, 1.0, 0.0, 0.0, 0.0
    )
end

function Dui:DrawInWorld(pos, rot, size)
    SEED.DrawTextureInWorld(self.dictName, self.txtName, self.width, self.height, pos, rot, size)
end

function Dui:CreateDecal(pos, surface, size)
    return self.decalManager:CreateDecal(pos, surface, size)
end

function Dui:RemoveDecal(decalId)
    self.decalManager:RemoveDecal(decalId)
end

function Dui:RemoveAllDecals()
    self.decalManager:RemoveAll()
end

AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then
        return
    end

    for _, dui in pairs(duis) do
        dui:Remove()
    end

    for _, pages in pairs(pools) do
        for i = 1, #pages do
            local page = pages[i]

            if page.duiObject then
                DestroyDui(page.duiObject)
                page.duiObject = nil
            end
        end
    end
end)

setmetatable(Dui, {
    __index = EventBase,
    __call = function(self, ...)
        return Dui.New(...)
    end
})

SEED.Classes.Dui = Dui
