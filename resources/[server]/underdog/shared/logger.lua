local IO = {}

local LogLevel = {
    FATAL = -2,
    ERROR = -1,
    WARN  = 0,
    INFO  = 1,
    DEBUG = 2,
    TRACE = 3,
}

local DEFAULT_LEVEL = LogLevel.INFO

local currentLevel = GetConvarInt("seed_logLevel", DEFAULT_LEVEL)
local levelOverride = tonumber(GetConvar("seed_overrideLogLevel", "") or "")
if levelOverride then
    currentLevel = levelOverride
end

AddConvarChangeListener("seed_logLevel", function()
    if not levelOverride then
        currentLevel = GetConvarInt("seed_logLevel", DEFAULT_LEVEL)
    end
end)

AddConvarChangeListener("seed_overrideLogLevel", function()
    levelOverride = tonumber(GetConvar("seed_overrideLogLevel", "") or "")
    currentLevel = levelOverride or GetConvarInt("seed_logLevel", DEFAULT_LEVEL)
end)

local RESET = "^7"

local function createLogger(name, level, color, output)
    local prefix = "[" .. color .. name:upper() .. "^7] "
    output = output or print

    return function(...)
        if currentLevel < level then
            return
        end

        local args = table.pack(...)
        for i = 1, args.n do
            if i == 1 then
                args[i] = prefix .. tostring(args[i]) .. RESET
            elseif args[i] ~= nil then
                args[i] = tostring(args[i]) .. RESET
            end
        end

        output(table.unpack(args, 1, args.n))
    end
end

IO.Trace = createLogger("Trace", LogLevel.TRACE, "^6")
IO.Debug = createLogger("Debug", LogLevel.DEBUG, "^6")
IO.Info  = createLogger("Info",  LogLevel.INFO,  "^5")
IO.Warn  = createLogger("Warn",  LogLevel.WARN,  "^3")
IO.Error = createLogger("Error", LogLevel.ERROR, "^1", error)
IO.Fatal = createLogger("Fatal", LogLevel.FATAL, "^1", error)

_G.IO = IO

return IO
