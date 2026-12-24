--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('sentry')

local StackTrace = {}
local __instance = {
    __index = StackTrace,
    __type = "StackTrace"
}

local PATTERNS = {
    STACKTRACE_LINE = "^3> ",
    STACKTRACE_LINE_LEN = 4,

    SIMPLE_FRAME = "(.-)%^7 %(^5(.-)%^7:(%d+)%)",

    SOURCE_FRAME = "(.-)%^7 %(^5(.-)%^7 <- (.-):(%d+)%)"
}

function StackTrace.New(stackTrace)
    local self = setmetatable({}, __instance)

    self.frames = {}

    if type(stackTrace) == 'string' then
        self:ParseStackTraceString(stackTrace)
    elseif type(stackTrace) == 'table' then
        self.frames = stackTrace.frames
    end

    return self
end

local function createFrame(frameName, fileName, lineNo, sourceFile)
    local inApp = fileName:sub(1, 1) == "@"
    if inApp then
        fileName = fileName:sub(2)
    end

    local frame = {
        filename = fileName,
        lineno = tonumber(lineNo),
        function_name = frameName,
        in_app = inApp
    }

    if sourceFile then
        frame.abs_path = sourceFile
    end

    return frame
end

local function parseFrame(line)
    local name, file, source, lineNo = line:match(PATTERNS.SOURCE_FRAME)
    if name then
        return createFrame(name, file, lineNo, source)
    end

    name, file, lineNo = line:match(PATTERNS.SIMPLE_FRAME)
    if name then
        return createFrame(name, file, lineNo)
    end

    return nil
end

function StackTrace:ParseStackTraceString(errorString)
    for line in errorString:gmatch("[^\r\n]+") do
        if line:sub(1, PATTERNS.STACKTRACE_LINE_LEN) == PATTERNS.STACKTRACE_LINE then
            local frame = parseFrame(line:sub(PATTERNS.STACKTRACE_LINE_LEN + 1))

            if frame then
                table.insert(self.frames, 1, frame)
            end
        end
    end
end

function StackTrace:SerializeToSentry()
    if #self.frames == 0 then
        return nil
    end

    local sentryFrames = {}

    for i = 1, #self.frames do
        local frame = self.frames[i]

        sentryFrames[i] = {
            filename = frame.filename,
            ['function'] = frame.function_name,
            lineno = frame.lineno,
            abs_path = frame.abs_path,
            in_app = frame.in_app,
        }
    end

    return {
        frames = sentryFrames
    }
end

function StackTrace:Serialize()
    if #self.frames == 0 then
        return nil
    end

    return {
        frames = table.clone(self.frames)
    }
end

setmetatable(StackTrace, {
    __call = function(self, ...)
        return StackTrace.New(...)
    end
})

m.StackTrace = StackTrace