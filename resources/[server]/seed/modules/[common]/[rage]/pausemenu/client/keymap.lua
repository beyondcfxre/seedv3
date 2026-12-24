--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("pausemenu")

local ui = Modules.Get("ui")

if not IS_GTA5 then
    return
end

local Frontend <const> = m.Frontend
local Input <const> = Frontend.Input
local trace <const> = Frontend.Trace
local waitFor <const> = Frontend.WaitFor
local waitFrames <const> = Frontend.WaitFrames

local REBIND_TIMEOUT <const> = 30000
local CAPTURE_START_TIMEOUT <const> = 1000
local ESCAPE_CONTROLS <const> = { 200, 322 }
local RAW_KEY_LINGER <const> = 250
local SWAP_RETRIES <const> = 5
local CLEAR_REFRESH <const> = 400
local ANSWER_TIMEOUT <const> = 500
local AUTOSAVE_FRAMES <const> = 5
local IDLE_CLOSE <const> = 60000
local ROWS_MAX <const> = 1000

local SERVER_CATEGORY_ID <const> = 1279515836
local CATEGORY_NAMES <const> = {
    [SERVER_CATEGORY_ID] = "server",
}

local HIDDEN_KEY_RESOURCES <const> = { rcore_beerpong = true, rcore_pingpong = true }
local HIDDEN_REFRESH <const> = 10000

local FIVEM_CONTROL_BIT <const> = 0x80000000
local FOCUS_OWNER <const> = "pausemenu:keymap"

local CONTROL_NAMES <const> = {
    "NEXT_CAMERA", "LOOK_LR", "LOOK_UD", "LOOK_UP_ONLY", "LOOK_DOWN_ONLY", "LOOK_LEFT_ONLY", "LOOK_RIGHT_ONLY",
    "CINEMATIC_SLOWMO", "SCRIPTED_FLY_UD", "SCRIPTED_FLY_LR", "SCRIPTED_FLY_ZUP", "SCRIPTED_FLY_ZDOWN", "WEAPON_WHEEL_UD",
    "WEAPON_WHEEL_LR", "WEAPON_WHEEL_NEXT", "WEAPON_WHEEL_PREV", "SELECT_NEXT_WEAPON", "SELECT_PREV_WEAPON",
    "SKIP_CUTSCENE", "CHARACTER_WHEEL", "MULTIPLAYER_INFO", "SPRINT", "JUMP", "ENTER", "ATTACK", "AIM", "LOOK_BEHIND",
    "PHONE", "SPECIAL_ABILITY", "SPECIAL_ABILITY_SECONDARY", "MOVE_LR", "MOVE_UD", "MOVE_UP_ONLY", "MOVE_DOWN_ONLY",
    "MOVE_LEFT_ONLY", "MOVE_RIGHT_ONLY", "DUCK", "SELECT_WEAPON", "PICKUP", "SNIPER_ZOOM", "SNIPER_ZOOM_IN_ONLY",
    "SNIPER_ZOOM_OUT_ONLY", "SNIPER_ZOOM_IN_SECONDARY", "SNIPER_ZOOM_OUT_SECONDARY", "COVER", "RELOAD", "TALK", "DETONATE",
    "HUD_SPECIAL", "ARREST", "ACCURATE_AIM", "CONTEXT", "CONTEXT_SECONDARY", "WEAPON_SPECIAL", "WEAPON_SPECIAL_TWO",
    "DIVE", "DROP_WEAPON", "DROP_AMMO", "THROW_GRENADE", "VEH_MOVE_LR", "VEH_MOVE_UD", "VEH_MOVE_UP_ONLY",
    "VEH_MOVE_DOWN_ONLY", "VEH_MOVE_LEFT_ONLY", "VEH_MOVE_RIGHT_ONLY", "VEH_SPECIAL", "VEH_GUN_LR", "VEH_GUN_UD",
    "VEH_AIM", "VEH_ATTACK", "VEH_ATTACK2", "VEH_ACCELERATE", "VEH_BRAKE", "VEH_DUCK", "VEH_HEADLIGHT", "VEH_EXIT",
    "VEH_HANDBRAKE", "VEH_HOTWIRE_LEFT", "VEH_HOTWIRE_RIGHT", "VEH_LOOK_BEHIND", "VEH_CIN_CAM", "VEH_NEXT_RADIO",
    "VEH_PREV_RADIO", "VEH_NEXT_RADIO_TRACK", "VEH_PREV_RADIO_TRACK", "VEH_RADIO_WHEEL", "VEH_HORN", "VEH_FLY_THROTTLE_UP",
    "VEH_FLY_THROTTLE_DOWN", "VEH_FLY_YAW_LEFT", "VEH_FLY_YAW_RIGHT", "VEH_PASSENGER_AIM", "VEH_PASSENGER_ATTACK",
    "VEH_SPECIAL_ABILITY_FRANKLIN", "VEH_STUNT_UD", "VEH_CINEMATIC_UD", "VEH_CINEMATIC_UP_ONLY", "VEH_CINEMATIC_DOWN_ONLY",
    "VEH_CINEMATIC_LR", "VEH_SELECT_NEXT_WEAPON", "VEH_SELECT_PREV_WEAPON", "VEH_ROOF", "VEH_JUMP", "VEH_GRAPPLING_HOOK",
    "VEH_SHUFFLE", "VEH_DROP_PROJECTILE", "VEH_MOUSE_CONTROL_OVERRIDE", "VEH_FLY_ROLL_LR", "VEH_FLY_ROLL_LEFT_ONLY",
    "VEH_FLY_ROLL_RIGHT_ONLY", "VEH_FLY_PITCH_UD", "VEH_FLY_PITCH_UP_ONLY", "VEH_FLY_PITCH_DOWN_ONLY",
    "VEH_FLY_UNDERCARRIAGE", "VEH_FLY_ATTACK", "VEH_FLY_SELECT_NEXT_WEAPON", "VEH_FLY_SELECT_PREV_WEAPON",
    "VEH_FLY_SELECT_TARGET_LEFT", "VEH_FLY_SELECT_TARGET_RIGHT", "VEH_FLY_VERTICAL_FLIGHT_MODE", "VEH_FLY_DUCK",
    "VEH_FLY_ATTACK_CAMERA", "VEH_FLY_MOUSE_CONTROL_OVERRIDE", "VEH_SUB_TURN_LR", "VEH_SUB_TURN_LEFT_ONLY",
    "VEH_SUB_TURN_RIGHT_ONLY", "VEH_SUB_PITCH_UD", "VEH_SUB_PITCH_UP_ONLY", "VEH_SUB_PITCH_DOWN_ONLY",
    "VEH_SUB_THROTTLE_UP", "VEH_SUB_THROTTLE_DOWN", "VEH_SUB_ASCEND", "VEH_SUB_DESCEND", "VEH_SUB_TURN_HARD_LEFT",
    "VEH_SUB_TURN_HARD_RIGHT", "VEH_SUB_MOUSE_CONTROL_OVERRIDE", "VEH_PUSHBIKE_PEDAL", "VEH_PUSHBIKE_SPRINT",
    "VEH_PUSHBIKE_FRONT_BRAKE", "VEH_PUSHBIKE_REAR_BRAKE", "MELEE_ATTACK_LIGHT", "MELEE_ATTACK_HEAVY",
    "MELEE_ATTACK_ALTERNATE", "MELEE_BLOCK", "PARACHUTE_DEPLOY", "PARACHUTE_DETACH", "PARACHUTE_TURN_LR",
    "PARACHUTE_TURN_LEFT_ONLY", "PARACHUTE_TURN_RIGHT_ONLY", "PARACHUTE_PITCH_UD", "PARACHUTE_PITCH_UP_ONLY",
    "PARACHUTE_PITCH_DOWN_ONLY", "PARACHUTE_BRAKE_LEFT", "PARACHUTE_BRAKE_RIGHT", "PARACHUTE_SMOKE",
    "PARACHUTE_PRECISION_LANDING", "MAP", "SELECT_WEAPON_UNARMED", "SELECT_WEAPON_MELEE", "SELECT_WEAPON_HANDGUN",
    "SELECT_WEAPON_SHOTGUN", "SELECT_WEAPON_SMG", "SELECT_WEAPON_AUTO_RIFLE", "SELECT_WEAPON_SNIPER",
    "SELECT_WEAPON_HEAVY", "SELECT_WEAPON_SPECIAL", "SELECT_CHARACTER_MICHAEL", "SELECT_CHARACTER_FRANKLIN",
    "SELECT_CHARACTER_TREVOR", "SELECT_CHARACTER_MULTIPLAYER", "SAVE_REPLAY_CLIP", "SPECIAL_ABILITY_PC", "CELLPHONE_UP",
    "CELLPHONE_DOWN", "CELLPHONE_LEFT", "CELLPHONE_RIGHT", "CELLPHONE_SELECT", "CELLPHONE_CANCEL", "CELLPHONE_OPTION",
    "CELLPHONE_EXTRA_OPTION", "CELLPHONE_SCROLL_FORWARD", "CELLPHONE_SCROLL_BACKWARD", "CELLPHONE_CAMERA_FOCUS_LOCK",
    "CELLPHONE_CAMERA_GRID", "CELLPHONE_CAMERA_SELFIE", "CELLPHONE_CAMERA_DOF", "CELLPHONE_CAMERA_EXPRESSION",
    "FRONTEND_DOWN", "FRONTEND_UP", "FRONTEND_LEFT", "FRONTEND_RIGHT", "FRONTEND_RDOWN", "FRONTEND_RUP", "FRONTEND_RLEFT",
    "FRONTEND_RRIGHT", "FRONTEND_AXIS_X", "FRONTEND_AXIS_Y", "FRONTEND_RIGHT_AXIS_X", "FRONTEND_RIGHT_AXIS_Y",
    "FRONTEND_PAUSE", "FRONTEND_PAUSE_ALTERNATE", "FRONTEND_ACCEPT", "FRONTEND_CANCEL", "FRONTEND_X", "FRONTEND_Y",
    "FRONTEND_LB", "FRONTEND_RB", "FRONTEND_LT", "FRONTEND_RT", "FRONTEND_LS", "FRONTEND_RS", "FRONTEND_LEADERBOARD",
    "FRONTEND_SOCIAL_CLUB", "FRONTEND_SOCIAL_CLUB_SECONDARY", "FRONTEND_DELETE", "FRONTEND_ENDSCREEN_ACCEPT",
    "FRONTEND_ENDSCREEN_EXPAND", "FRONTEND_SELECT", "SCRIPT_LEFT_AXIS_X", "SCRIPT_LEFT_AXIS_Y", "SCRIPT_RIGHT_AXIS_X",
    "SCRIPT_RIGHT_AXIS_Y", "SCRIPT_RUP", "SCRIPT_RDOWN", "SCRIPT_RLEFT", "SCRIPT_RRIGHT", "SCRIPT_LB", "SCRIPT_RB",
    "SCRIPT_LT", "SCRIPT_RT", "SCRIPT_LS", "SCRIPT_RS", "SCRIPT_PAD_UP", "SCRIPT_PAD_DOWN", "SCRIPT_PAD_LEFT",
    "SCRIPT_PAD_RIGHT", "SCRIPT_SELECT", "CURSOR_ACCEPT", "CURSOR_CANCEL", "CURSOR_X", "CURSOR_Y", "CURSOR_SCROLL_UP",
    "CURSOR_SCROLL_DOWN", "ENTER_CHEAT_CODE", "INTERACTION_MENU", "MP_TEXT_CHAT_ALL", "MP_TEXT_CHAT_TEAM",
    "MP_TEXT_CHAT_FRIENDS", "MP_TEXT_CHAT_CREW", "PUSH_TO_TALK", "CREATOR_LS", "CREATOR_RS", "CREATOR_LT", "CREATOR_RT",
    "CREATOR_MENU_TOGGLE", "CREATOR_ACCEPT", "CREATOR_DELETE", "ATTACK2", "RAPPEL_JUMP", "RAPPEL_LONG_JUMP",
    "RAPPEL_SMASH_WINDOW", "PREV_WEAPON", "NEXT_WEAPON", "MELEE_ATTACK1", "MELEE_ATTACK2", "WHISTLE", "MOVE_LEFT",
    "MOVE_RIGHT", "MOVE_UP", "MOVE_DOWN", "LOOK_LEFT", "LOOK_RIGHT", "LOOK_UP", "LOOK_DOWN", "SNIPER_ZOOM_IN",
    "SNIPER_ZOOM_OUT", "SNIPER_ZOOM_IN_ALTERNATE", "SNIPER_ZOOM_OUT_ALTERNATE", "VEH_MOVE_LEFT", "VEH_MOVE_RIGHT",
    "VEH_MOVE_UP", "VEH_MOVE_DOWN", "VEH_GUN_LEFT", "VEH_GUN_RIGHT", "VEH_GUN_UP", "VEH_GUN_DOWN", "VEH_LOOK_LEFT",
    "VEH_LOOK_RIGHT", "REPLAY_START_STOP_RECORDING", "REPLAY_START_STOP_RECORDING_SECONDARY", "SCALED_LOOK_LR",
    "SCALED_LOOK_UD", "SCALED_LOOK_UP_ONLY", "SCALED_LOOK_DOWN_ONLY", "SCALED_LOOK_LEFT_ONLY", "SCALED_LOOK_RIGHT_ONLY",
    "REPLAY_MARKER_DELETE", "REPLAY_CLIP_DELETE", "REPLAY_PAUSE", "REPLAY_REWIND", "REPLAY_FFWD", "REPLAY_NEWMARKER",
    "REPLAY_RECORD", "REPLAY_SCREENSHOT", "REPLAY_HIDEHUD", "REPLAY_STARTPOINT", "REPLAY_ENDPOINT", "REPLAY_ADVANCE",
    "REPLAY_BACK", "REPLAY_TOOLS", "REPLAY_RESTART", "REPLAY_SHOWHOTKEY", "REPLAY_CYCLEMARKERLEFT",
    "REPLAY_CYCLEMARKERRIGHT", "REPLAY_FOVINCREASE", "REPLAY_FOVDECREASE", "REPLAY_CAMERAUP", "REPLAY_CAMERADOWN",
    "REPLAY_SAVE", "REPLAY_TOGGLETIME", "REPLAY_TOGGLETIPS", "REPLAY_PREVIEW", "REPLAY_TOGGLE_TIMELINE",
    "REPLAY_TIMELINE_PICKUP_CLIP", "REPLAY_TIMELINE_DUPLICATE_CLIP", "REPLAY_TIMELINE_PLACE_CLIP", "REPLAY_CTRL",
    "REPLAY_TIMELINE_SAVE", "REPLAY_PREVIEW_AUDIO", "VEH_DRIVE_LOOK", "VEH_DRIVE_LOOK2", "VEH_FLY_ATTACK2",
    "RADIO_WHEEL_UD", "RADIO_WHEEL_LR", "VEH_SLOWMO_UD", "VEH_SLOWMO_UP_ONLY", "VEH_SLOWMO_DOWN_ONLY",
    "VEH_HYDRAULICS_CONTROL_TOGGLE", "VEH_HYDRAULICS_CONTROL_LEFT", "VEH_HYDRAULICS_CONTROL_RIGHT",
    "VEH_HYDRAULICS_CONTROL_UP", "VEH_HYDRAULICS_CONTROL_DOWN", "VEH_HYDRAULICS_CONTROL_LR", "VEH_HYDRAULICS_CONTROL_UD",
    "SWITCH_VISOR", "VEH_MELEE_HOLD", "VEH_MELEE_LEFT", "VEH_MELEE_RIGHT", "MAP_POI", "REPLAY_SNAPMATIC_PHOTO",
    "VEH_CAR_JUMP", "VEH_ROCKET_BOOST", "VEH_FLY_BOOST", "VEH_PARACHUTE", "VEH_BIKE_WINGS", "VEH_FLY_BOMB_BAY",
    "VEH_FLY_COUNTER", "VEH_TRANSFORM", "QUAD_LOCO_REVERSE", "RESPAWN_FASTER", "HUDMARKER_SELECT", "EAT_SNACK",
    "USE_ARMOR",
}

local KEY_ICON_NAMES <const> = {
    [100] = "LMB", [101] = "RMB", [102] = "MMB", [103] = "MOUSE 4", [104] = "MOUSE 5", [105] = "MOUSE 6",
    [106] = "MOUSE 7", [107] = "MOUSE 8", [108] = "MOUSE", [109] = "MOUSE", [110] = "MOUSE", [111] = "MOUSE",
    [112] = "MOUSE", [113] = "MOUSE", [114] = "MOUSE", [115] = "WHEEL ↑", [116] = "WHEEL ↓", [117] = "WHEEL",
    [130] = "NUM -", [131] = "NUM +", [132] = "NUM .", [133] = "NUM /", [134] = "NUM *", [135] = "NUM ENTER",
    [136] = "NUM 0", [137] = "NUM 1", [138] = "NUM 2", [139] = "NUM 3", [140] = "NUM 4", [141] = "NUM 5", [142] = "NUM 6",
    [143] = "NUM 7", [144] = "NUM 8", [145] = "NUM 9", [146] = "NUM =", [147] = "NUM .", [148] = "NUM /", [149] = "NUM *",
    [170] = "F1", [171] = "F2", [172] = "F3", [173] = "F4", [174] = "F5", [175] = "F6", [176] = "F7", [177] = "F8",
    [178] = "F9", [179] = "F10", [180] = "F11", [181] = "F12", [182] = "F13", [183] = "F14", [184] = "F15", [185] = "F16",
    [186] = "F17", [187] = "F18", [188] = "F19", [189] = "F20", [190] = "F21", [191] = "F22", [192] = "F23", [193] = "F24",
    [194] = "↑", [195] = "↓", [196] = "←", [197] = "→", [198] = "DEL", [199] = "ESC", [200] = "INSERT", [201] = "END",
    [202] = "DEL", [203] = "ESC", [204] = "END", [205] = "DEL", [206] = "INSERT", [207] = "END", [208] = "DEL",
    [209] = "END", [210] = "DEL", [211] = "INSERT", [212] = "END", [213] = "DEL", [214] = "INSERT", [215] = "END",
    [217] = "`", [1000] = "SHIFT", [1001] = "R SHIFT", [1002] = "TAB", [1003] = "ENTER", [1004] = "BACKSPACE",
    [1005] = "PRINT SCREEN", [1006] = "SCROLL LOCK", [1007] = "PAUSE", [1008] = "HOME", [1009] = "PAGE UP",
    [1010] = "PAGE DOWN", [1011] = "NUM LOCK", [1012] = "CAPS LOCK", [1013] = "CTRL", [1014] = "R CTRL", [1015] = "ALT",
    [1016] = "ALT GR", [1017] = "MENU", [1018] = "WIN", [1019] = "R WIN", [1020] = "PRINT SCREEN", [1021] = "SCROLL LOCK",
    [1022] = "HOME", [1023] = "PAGE UP", [1024] = "PAGE DOWN", [1025] = "NUM LOCK", [1026] = "CAPS LOCK", [1027] = "CTRL",
    [1028] = "R CTRL", [1029] = "PRINT SCREEN", [1030] = "SCROLL LOCK", [1031] = "HOME", [1032] = "PAGE UP",
    [1033] = "PAGE DOWN", [1034] = "NUM LOCK", [1035] = "CAPS LOCK", [1036] = "CTRL", [1037] = "R CTRL", [1038] = "SHIFT",
    [1039] = "R SHIFT", [1040] = "ENTER", [1041] = "PRINT SCREEN", [1042] = "SCROLL LOCK", [1043] = "PAUSE",
    [1044] = "HOME", [1045] = "PAGE UP", [1046] = "PAGE DOWN", [1047] = "NUM LOCK", [1048] = "CAPS LOCK", [1049] = "CTRL",
    [1050] = "R CTRL", [1051] = "ALT GR", [1052] = "PRINT SCREEN", [1053] = "SCROLL LOCK", [1054] = "PAUSE",
    [1055] = "HOME", [1056] = "PAGE UP", [1057] = "PAGE DOWN", [1058] = "NUM LOCK", [1059] = "CAPS LOCK", [1060] = "CTRL",
    [1061] = "R CTRL", [1062] = "MENU", [1063] = "PRINT SCREEN", [1064] = "SCROLL LOCK", [1065] = "PAUSE", [1066] = "HOME",
    [1067] = "PAGE UP", [1068] = "PAGE DOWN", [1069] = "NUM LOCK", [1070] = "CAPS LOCK", [1071] = "MENU", [1072] = "SHIFT",
    [1073] = "R SHIFT", [1074] = "ALT", [1075] = "ALT GR", [1076] = "SHIFT", [1077] = "R SHIFT", [2000] = "SPACE",
}

local RAW_KEY_NAMES <const> = {
    [0x08] = "BACKSPACE", [0x09] = "TAB", [0x0D] = "ENTER", [0x10] = "SHIFT", [0x11] = "CTRL", [0x12] = "ALT",
    [0x13] = "PAUSE", [0x14] = "CAPS LOCK", [0x20] = "SPACE", [0x21] = "PAGE UP", [0x22] = "PAGE DOWN", [0x23] = "END",
    [0x24] = "HOME", [0x25] = "←", [0x26] = "↑", [0x27] = "→", [0x28] = "↓", [0x2C] = "PRINT SCREEN", [0x2D] = "INSERT",
    [0x2E] = "DEL", [0x5B] = "WIN", [0x5C] = "R WIN", [0x5D] = "MENU", [0x6A] = "NUM *", [0x6B] = "NUM +",
    [0x6D] = "NUM -", [0x6E] = "NUM .", [0x6F] = "NUM /", [0x90] = "NUM LOCK", [0x91] = "SCROLL LOCK", [0x92] = "NUM =",
    [0xA0] = "SHIFT", [0xA1] = "R SHIFT", [0xA2] = "CTRL", [0xA3] = "R CTRL", [0xA4] = "ALT", [0xA5] = "ALT GR",
    [0xFD] = "NUM ENTER",
}

for code = 0x30, 0x39 do
    RAW_KEY_NAMES[code] = string.char(code)
end

for code = 0x41, 0x5A do
    RAW_KEY_NAMES[code] = string.char(code)
end

for n = 0, 9 do
    RAW_KEY_NAMES[0x60 + n] = ("NUM %d"):format(n)
end

for n = 1, 24 do
    RAW_KEY_NAMES[0x6F + n] = ("F%d"):format(n)
end

local MODIFIER_RANKS <const> = {
    [0xA0] = 1, [0xA1] = 1, [0xA2] = 1, [0xA3] = 1, [0xA4] = 1, [0xA5] = 1, [0x10] = 2, [0x11] = 2, [0x12] = 2,
}

local RAW_KEY_CODES <const> = {}

for code in pairs(RAW_KEY_NAMES) do
    RAW_KEY_CODES[#RAW_KEY_CODES + 1] = code
end

table.sort(RAW_KEY_CODES, function(a, b)
    local rankA <const>, rankB <const> = MODIFIER_RANKS[a] or 0, MODIFIER_RANKS[b] or 0

    if rankA ~= rankB then
        return rankA < rankB
    end

    return a < b
end)

local CONTROL_INDEXES <const> = {}

for i, name in ipairs(CONTROL_NAMES) do
    CONTROL_INDEXES[name] = i - 1
end

local HTML_ENTITIES <const> = { amp = "&", lt = "<", gt = ">", quot = "\"", apos = "'", nbsp = " " }

local CHOICE_INPUTS <const> = { yes = Input.ACCEPT, no = Input.CANCEL, alt = Input.X }

local lastUseAt = 0

local isCapturing = false
local isBlockingMappings = false
local isCancelRequested = false

local serverCategoryIndex = nil
local lastCategories = nil
local hasUnsavedGtaChanges = false
local lastPages = {}

local function isServerCategory(category)
    return category ~= nil and serverCategoryIndex ~= nil and category == serverCategoryIndex
end

local hiddenTokens = {}
local hiddenReadAt = nil

local function decodeEntities(text)
    return (text:gsub("&(#?[%w]+);", function(entity)
        if entity:sub(1, 1) == "#" then
            local isHex <const> = entity:sub(2, 2):lower() == "x"
            local code <const> = isHex and tonumber(entity:sub(3), 16) or tonumber(entity:sub(2))

            return code and utf8.char(code) or nil
        end

        return HTML_ENTITIES[entity:lower()]
    end))
end

local function stripMarkup(text)
    local plain <const> = text:gsub("<[^>]*>", ""):gsub("~[%w_]+~", ""):gsub("\u{B5}", "\u{A0}")

    return (decodeEntities(plain):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function split(raw)
    local parts = {}

    for part in (raw .. "|"):gmatch("(.-)|") do
        parts[#parts + 1] = part
    end

    return parts
end

local function buttonLabel(button)
    local kind <const> = button:sub(1, 2)
    local value <const> = button:sub(3):match("^%s*(.-)%s*$")

    if value == "" then
        return nil
    end

    if kind == "t_" or kind == "T_" then
        return decodeEntities(value):upper()
    end

    if kind == "b_" and value:match("^%d+$") then
        return KEY_ICON_NAMES[tonumber(value)]
    end

    return nil
end

local function controlOfToken(token)
    local name <const> = token:match("^~INPUT_([%w_]+)~$")

    if name == nil then
        return nil
    end

    local index <const> = CONTROL_INDEXES[name]

    if index ~= nil then
        return index
    end

    if name:match("^%x%x%x%x%x%x%x%x$") then
        local control = tonumber(name, 16) | FIVEM_CONTROL_BIT

        if control >= 0x80000000 then
            control = control - 0x100000000
        end

        return control
    end

    return nil
end

local function isHiddenToken(token)
    if hiddenReadAt == nil or GetGameTimer() - hiddenReadAt > HIDDEN_REFRESH then
        hiddenTokens = {}
        hiddenReadAt = GetGameTimer()

        for _, command in ipairs(GetRegisteredCommands()) do
            if HIDDEN_KEY_RESOURCES[command.resource] then
                hiddenTokens[("~INPUT_%08X~"):format(GetHashKey(command.name) & 0xFFFFFFFF)] = true
            end
        end
    end

    return hiddenTokens[token:upper()] == true
end

local GTA_DEFAULT_SECONDARY_ICONS <const> = {
    VEH_ATTACK2 = "RMB",
    VEH_NEXT_RADIO = "WHEEL ↓",
    VEH_CINEMATIC_UP_ONLY = "NUM +",
    VEH_CINEMATIC_DOWN_ONLY = "NUM -",
    VEH_SLOWMO_UP_ONLY = "PAGE UP",
    VEH_SLOWMO_DOWN_ONLY = "PAGE DOWN",
    VEH_FLY_ATTACK = "RMB",
    VEH_FLY_ATTACK2 = "RMB",
    PHONE = "MMB",
    CELLPHONE_SELECT = "LMB",
    CELLPHONE_CANCEL = "RMB",
    CELLPHONE_EXTRA_OPTION = "MMB",
}

local SECONDARY_ICONS_KVP <const> = "pausemenu:secondary_icons"
local secondaryIconCache = nil

local function loadSecondaryIcons()
    if secondaryIconCache ~= nil then
        return secondaryIconCache
    end

    local raw <const> = GetResourceKvpString(SECONDARY_ICONS_KVP)
    local decoded <const> = raw and raw ~= "" and json.decode(raw) or nil

    secondaryIconCache = type(decoded) == "table" and decoded or {}

    return secondaryIconCache
end

local function getSecondaryIcon(token)
    if token == nil or token == "" then
        return nil
    end

    return loadSecondaryIcons()[token:upper()]
end

local function setSecondaryIcon(token, label)
    if token == nil or token == "" then
        return
    end

    local cache <const> = loadSecondaryIcons()
    local key <const> = token:upper()

    if cache[key] == label then
        return
    end

    cache[key] = label
    SetResourceKvp(SECONDARY_ICONS_KVP, json.encode(cache))
end

local function clearGtaSecondaryIcons()
    local cache <const> = loadSecondaryIcons()
    local changed = false

    for token in pairs(cache) do
        local name <const> = token:match("^~INPUT_([%w_]+)~$")
        if name and CONTROL_INDEXES[name] ~= nil then
            cache[token] = nil
            changed = true
        end
    end

    if changed then
        SetResourceKvp(SECONDARY_ICONS_KVP, json.encode(cache))
    end
end

local function resolveSlot(raw, token, slot)
    if raw == nil or raw == "|" or raw == "" or (slot == 0 and (token == nil or token == "")) then
        return { bound = false }
    end

    if raw:sub(1, 2) == "t|" then
        return { bound = true, text = decodeEntities(raw:sub(3)) }
    end

    local control <const> = token ~= nil and token ~= "" and controlOfToken(token) or nil

    if raw == "p|" then
        local addonSec <const> = control ~= nil and GTA5.GetAddonControlSecondary and GTA5.GetAddonControlSecondary(control) or nil
        local padButton <const> = (addonSec and addonSec.padButton)
            or (control ~= nil and SEED.GetControlPadButton and SEED.GetControlPadButton(control, 2))
            or nil

        return { bound = true, pad = true, padButton = padButton }
    end

    if slot == 0 and control ~= nil then
        local label <const> = buttonLabel(GetControlInstructionalButton(0, control, true) or "")

        if label then
            return { bound = true, text = label }
        end
    end

    if raw:sub(1, 2) == "n|" then
        local text <const> = decodeEntities(raw:sub(3)):upper()

        if text:match("^[0-9%+%-%*/%.=]$") then
            return { bound = true, text = "NUM " .. text }
        end

        return { bound = true, text = text }
    end

    if slot == 1 and raw:sub(1, 2) == "i|" then
        local cached <const> = getSecondaryIcon(token)

        if cached ~= nil then
            return cached ~= "" and { bound = true, text = cached } or { bound = true }
        end

        local addonSec <const> = control ~= nil and GTA5.GetAddonControlSecondary and GTA5.GetAddonControlSecondary(control) or nil

        if addonSec and addonSec.text then
            return { bound = true, text = addonSec.text }
        end

        local controlName <const> = token ~= nil and token:match("^~INPUT_([%w_]+)~$") or nil
        local defaultIcon <const> = controlName and GTA_DEFAULT_SECONDARY_ICONS[controlName] or nil

        if defaultIcon then
            return { bound = true, text = defaultIcon }
        end
    end

    return { bound = true }
end

m.ResolveKeySlot = resolveSlot
m.SetSecondaryIcon = setSecondaryIcon
m.ClearGtaSecondaryIcons = clearGtaSecondaryIcons

local function readCategories()
    local count <const> = Frontend.CallInt("GET_KEYMAP_CATEGORY_COUNT") or 0

    local calls, argLists = {}, {}

    for i = 1, count do
        calls[i] = { "GET_KEYMAP_CATEGORY", { i - 1 } }
        argLists[i] = { i - 1 }
    end

    local raws <const> = Frontend.Batch(calls)
    local labels <const> = Frontend.ReadTexts("GET_KEYMAP_CATEGORY_TEXT", argLists)
    local categories = {}

    serverCategoryIndex = nil

    for i = 1, count do
        local parts <const> = split(raws[i] or "")
        local id <const> = math.tointeger(tonumber(parts[1]))

        if id == SERVER_CATEGORY_ID then
            serverCategoryIndex = i - 1
        end

        categories[i] = {
            index = i - 1,
            label = stripMarkup(labels[i]),
            alert = parts[2] == "1",
            restore = parts[4] == "restore",
            name = CATEGORY_NAMES[id],
        }
    end

    lastCategories = categories

    return categories
end

local function readRows()
    local flags, nextRow = {}, 0

    while nextRow < ROWS_MAX do
        Frontend.StopIfAsked()

        local raw <const> = Frontend.Call("GET_KEYMAP_ROWS", { nextRow })

        if Frontend.IsError(raw) or raw == "" then
            break
        end

        local parts <const> = split(raw )
        local got <const> = math.tointeger(tonumber(parts[2])) or 0

        if got <= 0 or parts[3] == nil then
            break
        end

        for flag in (parts[3] .. ";"):gmatch("(.-);") do
            flags[#flags + 1] = flag
        end

        nextRow = nextRow + got
    end

    local tokenArgs = {}

    for i = 1, #flags do
        tokenArgs[i] = { i - 1, 0 }
    end

    local tokens <const> = Frontend.ReadTexts("GET_KEYMAP_TEXT", tokenArgs)
    local shown = {}

    for i = 1, #flags do
        local token <const> = tostring(tokens[i] or "")

        if not isHiddenToken(token) then
            shown[#shown + 1] = i
        end
    end

    local labelArgs, keyCalls = {}, {}

    for k, i in ipairs(shown) do
        labelArgs[k] = { i - 1, -1 }
        keyCalls[#keyCalls + 1] = { "GET_KEYMAP_KEY", { i - 1, 0 } }
        keyCalls[#keyCalls + 1] = { "GET_KEYMAP_KEY", { i - 1, 1 } }
    end

    local rowLabels <const> = Frontend.ReadTexts("GET_KEYMAP_TEXT", labelArgs)
    local keys <const> = Frontend.Batch(keyCalls)

    local secTokenArgs, secTokenRows = {}, {}

    for k, i in ipairs(shown) do
        local key1 <const> = keys[k * 2]
        if (tokens[i] == nil or tokens[i] == "") and key1 ~= nil and (key1 == "p|" or key1:sub(1, 2) == "i|") then
            secTokenArgs[#secTokenArgs + 1] = { i - 1, 1 }
            secTokenRows[#secTokenRows + 1] = k
        end
    end

    local secTokens = {}

    if #secTokenArgs > 0 then
        local fetched <const> = Frontend.ReadTexts("GET_KEYMAP_TEXT", secTokenArgs)
        for idx, k in ipairs(secTokenRows) do
            secTokens[k] = fetched[idx]
        end
    end

    local rows = {}

    for k, i in ipairs(shown) do
        local values <const> = split((flags[i]:gsub(",", "|")))
        local tok <const> = (tokens[i] ~= nil and tokens[i] ~= "") and tokens[i] or secTokens[k]

        rows[k] = {
            row = i - 1,
            label = stripMarkup(rowLabels[k]),
            alert = values[2] == "1",
            mappable = values[3] == "1",
            slots = {
                resolveSlot(keys[k * 2 - 1] , tokens[i], 0),
                resolveSlot(keys[k * 2] , tok, 1),
            },
        }
    end

    return rows
end

local function readRow(line)
    local raw <const> = Frontend.Call("GET_KEYMAP_ROWS", { line })

    if Frontend.IsError(raw) or raw == "" then
        return nil
    end

    local parts <const> = split(raw )
    local flag <const> = (parts[3] or ""):match("^([^;]*)")

    if (math.tointeger(tonumber(parts[2])) or 0) <= 0 or flag == nil or flag == "" then
        return nil
    end

    local texts <const> = Frontend.ReadTexts("GET_KEYMAP_TEXT", { { line, -1 }, { line, 0 } })
    local keys <const> = Frontend.Batch({ { "GET_KEYMAP_KEY", { line, 0 } }, { "GET_KEYMAP_KEY", { line, 1 } } })
    local values <const> = split((flag:gsub(",", "|")))
    local tok <const> = texts[2] ~= "" and texts[2]
        or ((keys[2] == "p|" or (type(keys[2]) == "string" and keys[2]:sub(1, 2) == "i|"))
            and Frontend.ReadTexts("GET_KEYMAP_TEXT", { { line, 1 } })[1] or "")

    return {
        row = line,
        label = stripMarkup(texts[1]),
        alert = values[2] == "1",
        mappable = values[3] == "1",
        slots = {
            resolveSlot(keys[1] , texts[2], 0),
            resolveSlot(keys[2] , tok, 1),
        },
    }
end

local function readKeymap()
    local state <const> = Frontend.KeymapState()
    local isIn <const> = state.level == 2

    return { categories = readCategories(), category = isIn and state.categoryRow or nil, rows = isIn and readRows() or {} }
end

local function enterCategory(category)
    local wasIn <const> = Frontend.IsInKeymap()

    if not Frontend.EnterKeymap() then
        error("the key bindings page did not load")
    end

    if not wasIn then
        waitFrames(AUTOSAVE_FRAMES)

        if Frontend.Warning() == "keymapAutosave" then
            trace("keymap: unsaved changes of before dropped")
            Frontend.Press(Input.X)
            waitFor(ANSWER_TIMEOUT, function() return not IsWarningMessageActive() end)
        end
    end

    if category == nil then
        return
    end

    local state <const> = Frontend.KeymapState()

    if state.level == 2 and state.categoryRow == category then
        return
    end

    if not Frontend.NavigateUntil("ENTER_KEYMAP_CATEGORY", { category }, { ENTERED = true, ALREADY = true }) then
        error(("category %d not entered"):format(category))
    end
end

local function reloadCategory()
    local state <const> = Frontend.KeymapState()
    local count <const> = Frontend.CallInt("GET_KEYMAP_CATEGORY_COUNT") or 0

    if state.level ~= 2 or count < 3 then
        return
    end

    local revision <const> = Frontend.CallInt("GET_SETTINGS_REVISION")

    Frontend.NavigateUntil("SELECT_KEYMAP_CATEGORY", { state.categoryRow == 0 and 1 or 0 }, { OK = true })
    waitFor(1000, function() return Frontend.CallInt("GET_SETTINGS_REVISION") ~= revision end)
    Frontend.NavigateUntil("ENTER_KEYMAP_CATEGORY", { state.categoryRow }, { ENTERED = true, ALREADY = true })
end

local function readPage(category)
    if category == nil then
        enterCategory(nil)
        readCategories()
        category = serverCategoryIndex or 0
    end

    enterCategory(category)

    local page <const> = readKeymap()

    if page.category ~= nil then
        lastPages[page.category] = page
    end

    return page
end

local function refreshPage(category, rows)
    local page <const> = category ~= nil and lastPages[category] or nil

    if page == nil then
        local full <const> = readPage(category)
        local firstRow = nil
        if rows[1] ~= nil then
            for _, entry in ipairs(full.rows) do
                if entry.row == rows[1] then
                    firstRow = entry
                    break
                end
            end
        end

        return full, firstRow
    end

    enterCategory(category)

    local alertChanged = false
    local firstFresh = nil

    for i, row in ipairs(rows) do
        local index = nil

        for j, entry in ipairs(page.rows) do
            if entry.row == row then
                index = j
                break
            end
        end

        local fresh <const> = readRow(row)

        if index == nil or fresh == nil or fresh.label ~= page.rows[index].label then
            local full <const> = readPage(category)
            return full, fresh
        end

        if fresh.alert ~= page.rows[index].alert then
            alertChanged = true
        end

        page.rows[index] = fresh

        if i == 1 then
            firstFresh = fresh
        end
    end

    page.categories = (alertChanged or lastCategories == nil) and readCategories() or lastCategories

    return page, firstFresh
end

local function commit()
    local result <const> = Frontend.LeaveKeymap()

    hasUnsavedGtaChanges = false

    if result == "left" then
        return true
    end

    trace("keymap: not saved", result)

    Frontend.Close()

    return false
end

local function flushUnsavedGtaChanges()
    if not hasUnsavedGtaChanges or not Frontend.IsInKeymap() or IsWarningMessageActive() then
        return
    end

    trace("keymap: flushing pending GTA keybind changes")
    commit()
end

Frontend.OnBeforeCloseKeymap = flushUnsavedGtaChanges

local isYieldAsked = false

local function isYielding()
    return isYieldAsked
end

local function runJob(fn, cb, mayYield)
    if not Frontend.Acquire() then
        cb({ status = "busy" })
        return
    end

    if not mayYield then
        isYieldAsked = false
    end

    lastUseAt = GetGameTimer()

    m:Thread(function()
        Frontend.ShouldStop = mayYield and isYielding or nil

        local ok <const>, result, status, key = pcall(fn)

        Frontend.ShouldStop = nil
        Frontend.Release()
        lastUseAt = GetGameTimer()

        if not ok and result == Frontend.STOPPED then
            isYieldAsked = false
            trace("keymap: read stopped, an action waits")
            cb({ status = "yielded" })
            return
        end

        if not ok then
            IO.Warn("pausemenu: key bindings", result)
            cb({ status = "failed" })
            return
        end

        cb({ status = status or "ok", page = result, key = key })
    end)
end

local function save(category, rows)
    if IsWarningMessageActive() then
        return readKeymap()
    end

    local isSaved <const> = commit()
    local page <const> = rows and refreshPage(category, rows) or readPage(category)

    return page, not isSaved and "required" or nil
end

local function isCancelPressed()
    for _, control in ipairs(ESCAPE_CONTROLS) do
        if IsDisabledControlJustPressed(0, control) or IsControlJustPressed(0, control) then
            isCancelRequested = true
        end
    end

    return isCancelRequested
end

local function readSlotKey(line, slot)
    local raw <const> = Frontend.Call("GET_KEYMAP_KEY", { line, slot })
    local control <const> = controlOfToken(Frontend.ReadTexts("GET_KEYMAP_TEXT", { { line, slot } })[1] or "")

    return ("%s/%s"):format(tostring(raw), control ~= nil and GetControlInstructionalButton(0, control, true) or "")
end

local function clearSlot(line, slot)
    local result <const> = Frontend.Navigate("SELECT_KEYMAP_SLOT", { line, slot })

    if result ~= "OK" then
        error(("SELECT_KEYMAP_SLOT: %s"):format(result))
    end

    waitFrames(1)
    Frontend.Press(Input.DELETE)

    local isCleared <const> = waitFor(CLEAR_REFRESH, function()
        local key <const> = Frontend.Call("GET_KEYMAP_KEY", { line, slot })
        return key == "|" or key == ""
    end)

    if not isCleared then
        reloadCategory()
    end

    waitFrames(1)
end

local function isMouseControlActive(control, isAround)
    if IsDisabledControlJustPressed(2, control) or IsDisabledControlJustPressed(0, control)
            or IsControlJustPressed(2, control) or IsControlJustPressed(0, control) then
        return true
    end

    if isAround then
        return IsDisabledControlPressed(2, control) or IsDisabledControlPressed(0, control)
            or IsDisabledControlJustReleased(2, control) or IsDisabledControlJustReleased(0, control)
    end

    return false
end

local function rawKey(isAround)
    ---@diagnostic disable: undefined-global
    for _, code in ipairs(RAW_KEY_CODES) do
        if IsRawKeyPressed(code) or IsDisabledRawKeyPressed(code) then
            return RAW_KEY_NAMES[code]
        end

        if isAround and (IsRawKeyDown(code) or IsDisabledRawKeyDown(code) or IsRawKeyReleased(code)
                or IsDisabledRawKeyReleased(code)) then
            return RAW_KEY_NAMES[code]
        end
    end

    local tabActive <const> = IsDisabledRawKeyDown(0x09) or IsDisabledRawKeyPressed(0x09) or IsDisabledRawKeyReleased(0x09)
    ---@diagnostic enable: undefined-global

    if isMouseControlActive(241, false) or isMouseControlActive(15, false) then
        return "WHEEL ↑"
    end

    if isMouseControlActive(242, false) or isMouseControlActive(14, false) then
        return "WHEEL ↓"
    end

    if isMouseControlActive(237, isAround) then
        return "LMB"
    end

    if isMouseControlActive(238, isAround) then
        return "RMB"
    end

    if IsUsingKeyboard(2) and not tabActive and isMouseControlActive(348, isAround) then
        return "MMB"
    end

    return nil
end

m.ReadRawKey = rawKey

local function syncSecondaryIconCache(line, slot, capturedKey, isClear)
    if slot ~= 1 then
        return
    end

    local texts <const> = Frontend.ReadTexts("GET_KEYMAP_TEXT", { { line, 0 }, { line, 1 } })
    local token <const> = (texts[1] ~= nil and texts[1] ~= "") and texts[1] or texts[2]
    local raw <const> = Frontend.Call("GET_KEYMAP_KEY", { line, 1 })

    if not isClear and raw ~= nil and raw:sub(1, 2) == "i|" then
        setSecondaryIcon(token, capturedKey or "")
    else
        setSecondaryIcon(token, nil)
    end
end

local function setCapturing(step)
    isCapturing = step ~= nil

    if isCapturing then
        ui.vueUi:Focus(false, true, FOCUS_OWNER)
    else
        ui.vueUi:Unfocus(FOCUS_OWNER)
    end

    if isCapturing and not isBlockingMappings then
        isBlockingMappings = true

        m:Thread(function()
            while isCapturing do
                GAME.DisableAllAddonControlActions()
                Wait(0)
            end

            isBlockingMappings = false
        end)
    end

    ui.vueUi:SendMessage({ action = "keyBindings_capturing", capturing = isCapturing, step = step })
end

local function captureKey(line, slot, step)
    local result <const> = Frontend.Navigate("BEGIN_REBIND", { line, slot })

    if result ~= "OK" then
        error(("BEGIN_REBIND: %s"):format(result))
    end

    isCancelRequested = false
    setCapturing(step)

    local key, isDone, isWatching = nil, false, true

    m:Thread(function()
        while isWatching do
            key = key or rawKey()
            Wait(0)
        end
    end)

    local ok <const>, failure = pcall(function()
        waitFor(CAPTURE_START_TIMEOUT, function() return isCancelPressed() or Frontend.KeymapState().capturing end)

        isDone = waitFor(REBIND_TIMEOUT, function()
            return isCancelPressed() or IsWarningMessageActive() or not Frontend.KeymapState().capturing
        end)

        if not isDone then
            trace("keymap: no key pressed in time, capture cancelled")
        end

        if isDone and not isCancelRequested and key == nil then
            key = rawKey(true)
        end

        if isDone and not isCancelRequested and key == nil and Frontend.Warning() == "keymapConflict" then
            waitFor(RAW_KEY_LINGER, function()
                key = key or rawKey(true)

                return key ~= nil
            end)
        end

        if (not isDone or isCancelRequested) and Frontend.KeymapState().capturing then
            Frontend.Tap(Input.CANCEL, true)
        end
    end)

    isWatching = false
    setCapturing(nil)

    if not ok then
        error(failure)
    end

    if Frontend.Warning() == "keymapConflict" then
        trace("keymap: key already used, cancelled", key)
        Frontend.Tap(Input.CANCEL, true)
        waitFor(ANSWER_TIMEOUT, function() return not IsWarningMessageActive() end)
        waitFrames(1)

        return "taken", key
    end

    waitFrames(1)

    if isCancelRequested then
        return "cancelled", key
    end

    if not isDone then
        return "timeout", key
    end

    return "bound", key
end

local UiReceivers = m.UiReceivers

UiReceivers["keyBindings_get"] = function(data, cb)
    local category <const> = math.tointeger(data.category)

    runJob(function()
        return readPage(category)
    end, cb, true)
end

UiReceivers["keyBindings_rebind"] = function(data, cb)
    local category <const>, row <const>, slot <const> = math.tointeger(data.category), math.tointeger(data.row), math.tointeger(data.slot)

    if row == nil or (slot ~= 0 and slot ~= 1) then
        cb({ status = "failed" })
        return
    end

    runJob(function()
        enterCategory(category)

        if lastCategories == nil then
            readCategories()
        end

        local step <const> = { category = category, row = row , slot = slot  }
        local before <const> = readSlotKey(row , step.slot)
        local outcome <const>, key <const> = captureKey(row , step.slot, step)

        if outcome == "taken" then
            local page <const> = refreshPage(category, { row  })

            return page, "taken", key
        end

        if outcome == "cancelled" or outcome == "timeout" then
            if isServerCategory(category) then
                reloadCategory()
            end

            if readSlotKey(row , slot ) ~= before then
                trace("keymap: capture cancelled after its key was caught, the key removed")
                clearSlot(row , slot )

                if isServerCategory(category) then
                    local page <const> = refreshPage(category, { row  })
                    return page, "escape"
                end

                local page <const>, status = save(category, { row  })
                return page, status or "escape"
            end

            trace("keymap: capture cancelled")

            return (refreshPage(category, { row  })), outcome == "timeout" and "noKey" or nil
        end

        if IsWarningMessageActive() then
            return readKeymap(), nil, key
        end

        syncSecondaryIconCache(row , step.slot, key)

        if not isServerCategory(category) then
            hasUnsavedGtaChanges = true
        end

        local page <const> = refreshPage(category, { row  })

        return page, nil, key
    end, cb)
end

UiReceivers["keyBindings_swap"] = function(data, cb)
    local category <const>, row <const>, slot <const> = math.tointeger(data.category), math.tointeger(data.row), math.tointeger(data.slot)
    local otherCategory <const> = math.tointeger(data.otherCategory)
    local otherRow <const>, otherSlot <const> = math.tointeger(data.otherRow), math.tointeger(data.otherSlot)
    local key <const> = type(data.key) == "string" and data.key or nil
    local freed <const> = type(data.freed) == "string" and data.freed or nil

    if row == nil or otherRow == nil or (slot ~= 0 and slot ~= 1) or (otherSlot ~= 0 and otherSlot ~= 1) then
        cb({ status = "failed" })
        return
    end

    local steps <const> = {
        { category = category, row = row, slot = slot , key = key },
        { category = otherCategory, row = otherRow, slot = otherSlot , freed = freed },
    }

    local changed <const> = otherCategory == category and { row, otherRow } or { row }

    runJob(function()
        if hasUnsavedGtaChanges then
            commit()
        end

        if otherCategory ~= nil and otherCategory ~= category then
            lastPages[otherCategory] = nil
        end

        enterCategory(otherCategory)

        if lastCategories == nil then
            readCategories()
        end

        clearSlot(otherRow , steps[2].slot)

        local capturedKeys <const> = {}

        for index, step in ipairs(steps) do
            enterCategory(step.category)

            local outcome, pressed = captureKey(step.row, step.slot, step)

            for _ = 1, SWAP_RETRIES do
                if outcome ~= "taken" or index ~= #steps then
                    break
                end

                step.retry = true
                step.refused = pressed
                outcome, pressed = captureKey(step.row, step.slot, step)
            end

            if outcome ~= "bound" then
                trace("keymap: swap stopped, nothing saved", outcome)
                if isServerCategory(otherCategory) and steps[2].slot == 1 then
                    enterCategory(otherCategory)
                    syncSecondaryIconCache(steps[2].row, steps[2].slot, nil, true)
                end
                Frontend.Close()

                return (refreshPage(category, changed)), outcome == "taken" and "taken" or "swapCancelled", pressed
            end

            capturedKeys[index] = pressed
        end

        if IsWarningMessageActive() then
            return readKeymap()
        end

        for index, step in ipairs(steps) do
            if step.slot == 1 then
                enterCategory(step.category)
                syncSecondaryIconCache(step.row, step.slot, capturedKeys[index])
            end
        end

        if not isServerCategory(category) or not isServerCategory(otherCategory) then
            hasUnsavedGtaChanges = true
        end

        return (refreshPage(category, changed))
    end, cb)
end

UiReceivers["keyBindings_yield"] = function(_, cb)
    isYieldAsked = true
    cb({})
end

UiReceivers["keyBindings_cancel"] = function(_, cb)
    if isCapturing then
        isCancelRequested = true
    end

    cb({})
end

UiReceivers["keyBindings_clear"] = function(data, cb)
    local category <const>, row <const>, slot <const> = math.tointeger(data.category), math.tointeger(data.row), math.tointeger(data.slot)

    if row == nil or (slot ~= 0 and slot ~= 1) then
        cb({ status = "failed" })
        return
    end

    runJob(function()
        enterCategory(category)

        if lastCategories == nil then
            readCategories()
        end

        local isGta <const> = not isServerCategory(category)

        if isGta and hasUnsavedGtaChanges then
            local otherSlot <const> = slot == 0 and 1 or 0
            local otherKey <const> = Frontend.Call("GET_KEYMAP_KEY", { row, otherSlot })
            if otherKey == nil or otherKey == "|" or otherKey == "" then
                commit()
                enterCategory(category)
            end
        end

        clearSlot(row , slot )
        syncSecondaryIconCache(row , slot , nil, true)

        local page <const>, fresh <const> = refreshPage(category, { row  })

        if fresh and fresh.slots[slot + 1] and fresh.slots[slot + 1].bound then
            return page, "required"
        end

        if isGta then
            local noKeysLeft <const> = fresh ~= nil and not fresh.slots[1].bound and not fresh.slots[2].bound

            if noKeysLeft or (fresh ~= nil and fresh.alert) then
                return save(category, { row  })
            end

            hasUnsavedGtaChanges = true
        end

        return page, nil
    end, cb)
end

UiReceivers["keyBindings_restore"] = function(data, cb)
    local category <const> = math.tointeger(data.category)

    runJob(function()
        lastPages = {}
        hasUnsavedGtaChanges = false
        enterCategory(nil)

        if not Frontend.NavigateUntil("RESTORE_KEYMAP_DEFAULTS", {}, { TRIGGERED = true }) then
            error("RESTORE_KEYMAP_DEFAULTS not triggered")
        end

        waitFrames(2)

        return save(category)
    end, cb)
end

UiReceivers["keyBindings_answer"] = function(data, cb)
    local category <const> = math.tointeger(data.category)

    runJob(function()
        local input <const> = Frontend.Warning() == "keymapConflict" and Input.CANCEL
            or CHOICE_INPUTS[data.choice]
            or Input.CANCEL

        lastPages = {}

        if IsWarningMessageActive() then
            local wasRestore <const> = Frontend.Warning() == "keymapRestore"
            Frontend.Tap(input, true)
            waitFor(ANSWER_TIMEOUT, function() return not IsWarningMessageActive() end)
            waitFrames(2)

            if wasRestore and data.choice == "yes" then
                clearGtaSecondaryIcons()
            end
        end

        return save(category)
    end, cb)
end

UiReceivers["keyBindings_close"] = function(_, cb)
    cb({})

    if not Frontend.IsInKeymap() then
        return
    end

    isYieldAsked = true

    m:Thread(function()
        if not waitFor(3000, function() return Frontend.Acquire() end) then
            return
        end

        if Frontend.IsInKeymap() then
            pcall(flushUnsavedGtaChanges)
            pcall(Frontend.Close)
        end

        Frontend.Release()
    end)
end

local HANDLED_WARNINGS <const> = {
    keymapConflict = true,
    keymapAutosave = true,
    keymapLeaveUnmapped = true,
    keymapLeaveConflict = true,
    keymapCantLeave = true,
}

Frontend.OnWarning = function(active, kind)
    if active and HANDLED_WARNINGS[kind] then
        return
    end

    if Frontend.IsInKeymap() then
        ui.vueUi:SendMessage({ action = "keyBindings_warning", kind = active and kind or nil })
    end
end

m:OnStart(function()
    m:Thread(function()
        while true do
            Wait(1000)

            local isIdle <const> = not m.IsMenuOpen() or GetGameTimer() - lastUseAt > IDLE_CLOSE

            if Frontend.IsInKeymap() and isIdle and not IsWarningMessageActive() and Frontend.Acquire() then
                trace("keymap: closed, idle")
                pcall(flushUnsavedGtaChanges)
                pcall(Frontend.Close)
                Frontend.Release()
            end
        end
    end)
end)
