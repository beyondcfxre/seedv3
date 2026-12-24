--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

CrashReporter = {}

CrashReporter.Patterns = {
    { pattern = 'gta5%.exe', kind = 'crash', label = 'GTA5.exe crash' },
    { pattern = 'fivem', kind = 'crash', label = 'FiveM crash' },
    { pattern = 'exception', kind = 'crash', label = 'Exception reported by the client' },
    { pattern = 'crash', kind = 'crash', label = 'Client crash' },
    { pattern = 'err_gen', kind = 'crash', label = 'GTA5 generic error' },
    { pattern = 'error', kind = 'crash', label = 'Client error' },
    { pattern = 'watchdog', kind = 'crash', label = 'Client watchdog' },

    { pattern = 'timed?%s*out', kind = 'timeout', label = 'Timed out' },
    { pattern = 'timeout', kind = 'timeout', label = 'Timed out' },
    { pattern = 'connection%s*reset', kind = 'timeout', label = 'Connection reset' },
    { pattern = 'connection%s*closed', kind = 'timeout', label = 'Connection closed' },
    { pattern = 'failed%s*to%s*connect', kind = 'timeout', label = 'Failed to connect' },
    { pattern = 'server%s*closed', kind = 'timeout', label = 'Server closed the connection' },
    { pattern = 'network', kind = 'timeout', label = 'Network error' },

    { pattern = 'kicked', kind = 'kick', label = 'Kicked' },
    { pattern = 'ban', kind = 'kick', label = 'Banned' },
    { pattern = 'exiting', kind = 'quit', label = 'Exited normally' },
    { pattern = 'quit', kind = 'quit', label = 'Exited normally' },
    { pattern = 'disconnect', kind = 'quit', label = 'Disconnected' },
}

function CrashReporter.Classify(reason)
    local text = tostring(reason or ''):lower()

    if text == '' then
        return { kind = 'quit', label = 'No reason given', suspicious = false }
    end

    for i = 1, #CrashReporter.Patterns do
        local pattern = CrashReporter.Patterns[i]

        if text:find(pattern.pattern) then
            return {
                kind = pattern.kind,
                label = pattern.label,
                suspicious = pattern.kind == 'crash',
            }
        end
    end

    return { kind = 'unknown', label = 'Unclassified', suspicious = false }
end

function CrashReporter.Kinds()
    return { 'crash', 'timeout', 'kick', 'quit', 'unknown' }
end
