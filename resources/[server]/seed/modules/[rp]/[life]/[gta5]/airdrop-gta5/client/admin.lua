--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("airdrop-gta5")

local craftingMod = Modules.Get("crafting-gta5")

local menu <const> = SEED.Classes.xMenu("airdrop_launch", i18n("airdrop_menu_title"), i18n("airdrop_menu_subtitle"))
local organizationsMenu <const> = SEED.Classes.xMenu("airdrop_launch_organizations", i18n("airdrop_menu_organizations"), i18n("airdrop_menu_organizations_subtitle")):SetSearchable(true, i18n("airdrop_menu_search_organizations"))

local DEFAULTS <const> = { radius = 250.0, dropDelay = 2.0, descent = 1.0, altitude = 400.0 }

local eventActive = false
local settings = nil
local entries = {}
local dropCenter = nil

local organizations = {}
local invited = {}

local function notifyError(key, ...)
    GAME.Notification(("~r~%s"):format(i18n(key, ...)))
end

local function formatNumber(value)
    return ("%g"):format(value)
end

local function getPlayerGroundCoords()
    local coords <const> = CPlayer().Coords
    local found <const>, groundZ <const> = GetGroundZFor_3dCoord(coords.x, coords.y, coords.z, false)
    return vec3(coords.x, coords.y, found and groundZ or coords.z - 1.0)
end

local function resetState()
    settings = Utils.Table.Clone(DEFAULTS)
    entries = {}
    dropCenter = nil
    invited = {}
end

local function getInvitedIds()
    local ids <const> = {}

    for i = 1, #organizations do
        if invited[organizations[i].id] then
            ids[#ids + 1] = organizations[i].id
        end
    end

    return ids
end

local function addEntry(item, amount)
    for _, entry in ipairs(entries) do
        if entry.name == item.name then
            entry.amount = entry.amount + amount
            return
        end
    end

    if #entries >= m.Limits.entries then
        notifyError("airdrop_menu_max_entries", m.Limits.entries)
        return
    end

    entries[#entries + 1] = { name = item.name, label = item.label, amount = amount }
end

local function pickItem(item, amount)
    if item.preventStaffGive then
        GAME.Notification(i18n("admin_cant_give_item"))
        return false
    end

    if not CPlayer.HasPermission(item.staffGiveRequiredPerm or "give_items") then
        GAME.Notification(i18nU("no_access_functionality"))
        return false
    end

    addEntry(item, item.isUnique and 1 or amount)
    GAME.Notification(i18n("airdrop_menu_item_added", item.label))

    return true
end

local function launch()
    if #entries == 0 then
        notifyError("airdrop_menu_no_items")
        return
    end

    if not dropCenter then
        notifyError("airdrop_menu_no_position")
        return
    end

    local invitedIds <const> = getInvitedIds()
    if #invitedIds == 0 then
        notifyError("airdrop_menu_no_organizations")
        return
    end

    local items <const> = {}
    for i = 1, #entries do
        items[i] = { name = entries[i].name, amount = entries[i].amount }
    end

    m:EmitServerCb("launch", function(errorCode)
        if errorCode then
            notifyError(m.ErrorsMessage[errorCode] or "generic_error")
            return
        end

        GAME.Notification(("~g~%s"):format(i18n("airdrop_menu_launched")))

        menu:Show(false)
    end, {
        center = { x = Utils.Math.Round(dropCenter.x), y = Utils.Math.Round(dropCenter.y), z = Utils.Math.Round(dropCenter.z) },
        radius = Utils.Math.Round(settings.radius),
        dropDelay = Utils.Math.Round(settings.dropDelay * 60),
        descent = Utils.Math.Round(settings.descent * 60),
        altitude = Utils.Math.Round(settings.altitude),
        items = items,
        organizations = invitedIds,
    })
end

local function fillOrganizationsMenu(onChange)
    organizationsMenu:Reset(true)

    if #organizations == 0 then
        organizationsMenu:AddSeparator(i18n("airdrop_menu_no_organizations_available"))
        return
    end

    local allInvited <const> = #getInvitedIds() == #organizations
    organizationsMenu:AddButton(i18n(allInvited and "airdrop_menu_unselect_all" or "airdrop_menu_select_all")):SetIcon(allInvited and "square" or "list-checks"):on("buttonPress", function()
        for i = 1, #organizations do
            invited[organizations[i].id] = (not allInvited) or nil
        end

        onChange()
    end)

    organizationsMenu:AddSeparator()
    for i = 1, #organizations do
        local organization <const> = organizations[i]

        organizationsMenu:AddCheckbox(organization.label, invited[organization.id] == true):on("checkboxChange", function(checked)
            invited[organization.id] = checked or nil

            onChange()
        end)
    end
end

local function fillMenu()
    menu:Reset(true)

    if eventActive then
        menu:AddSeparator(i18n("airdrop_already_active"))
    end

    menu:AddSeparator(i18n("airdrop_menu_section_zone"))

    menu:AddInput(i18n("airdrop_menu_radius"), formatNumber(settings.radius), "50 - 1500"):SetIcon("radius"):on("inputChange", function(value)
        local radius <const> = tonumber(value)

        if radius and radius >= m.Limits.radius.min and radius <= m.Limits.radius.max then
            settings.radius = radius + 0.0
        end

        fillMenu()
    end)

    local positionButton <const> = menu:AddButton(i18n("airdrop_menu_set_position"), i18n("airdrop_menu_set_position_desc")):SetIcon("map-pin")

    if dropCenter then
        positionButton:SetRightText(i18n("airdrop_menu_position_defined"))
    end

    positionButton:on("buttonPress", function()
        dropCenter = getPlayerGroundCoords()

        GAME.Notification(("~g~%s"):format(i18n("airdrop_menu_position_set")))

        fillMenu()
    end)

    menu:AddSeparator(i18n("airdrop_menu_section_plane"))

    local function addMinutesInput(labelKey, icon, field, limits)
        local minMinutes <const> = limits.min / 60.0
        local maxMinutes <const> = limits.max / 60.0

        menu:AddInput(i18n(labelKey), formatNumber(settings[field]), ("%s - %s"):format(formatNumber(minMinutes), formatNumber(maxMinutes))):SetIcon(icon):on("inputChange", function(value)
            local minutes <const> = tonumber((tostring(value):gsub(",", ".")))

            if minutes and minutes >= minMinutes and minutes <= maxMinutes then
                settings[field] = minutes
            end

            fillMenu()
        end)
    end

    addMinutesInput("airdrop_menu_drop_delay", "timer", "dropDelay", m.Limits.dropDelay)
    addMinutesInput("airdrop_menu_descent", "hourglass", "descent", m.Limits.descent)

    menu:AddInput(i18n("airdrop_menu_altitude"), formatNumber(settings.altitude), "150 - 1000"):SetIcon("plane"):on("inputChange", function(value)
        local altitude <const> = tonumber(value)

        if altitude and altitude >= m.Limits.altitude.min and altitude <= m.Limits.altitude.max then
            settings.altitude = altitude + 0.0
        end

        fillMenu()
    end)

    local invitedCount <const> = #getInvitedIds()
    menu:AddSeparator(i18n("airdrop_menu_section_organizations", invitedCount))
    fillOrganizationsMenu(fillMenu)

    menu:AddSubmenu(organizationsMenu)
        :SetIcon("users")
        :SetDescription(i18n("airdrop_menu_organizations_desc"))
        :SetRightText(("%d / %d ➤"):format(invitedCount, #organizations))

    menu:AddSeparator(i18n("airdrop_menu_section_content", #entries))
    menu:AddButton(i18n("airdrop_menu_add_item")):SetIcon("plus"):SetRightText("➤"):SetLocked(not CPlayer.HasPermission("give_items")):on("buttonPress", function()
        craftingMod.PickItems(menu, function(item, amount)
            if pickItem(item, amount) then
                fillMenu()
            end
        end, { amountSelection = true })
    end)

    for i, entry in ipairs(entries) do
        menu:AddButton(("%s x%d"):format(entry.label, entry.amount), i18n("airdrop_menu_remove_item_desc")):SetIcon("package"):on("buttonPress", function()
            table.remove(entries, i)

            fillMenu()
        end)
    end

    menu:AddButton(i18n("airdrop_menu_reset"), i18n("airdrop_menu_reset_desc")):SetIcon("rotate-ccw"):on("buttonPress", function()
        resetState()

        fillMenu()
    end)
end

m:OnNet("openLaunchMenu", function(active, organizationsList)
    eventActive = active
    organizations = organizationsList or {}

    if not settings then
        resetState()
    end

    local known <const> = {}
    for i = 1, #organizations do
        known[organizations[i].id] = true
    end

    for id in pairs(invited) do
        if not known[id] then
            invited[id] = nil
        end
    end

    if eventActive then
        menu:SetActionButton(nil)
    else
        menu:SetActionButton({ label = i18n("airdrop_menu_launch"), icon = "plane", holdMs = 1200 }):on("buttonPress", launch)
    end

    fillMenu()

    menu:Show(true)
end)
