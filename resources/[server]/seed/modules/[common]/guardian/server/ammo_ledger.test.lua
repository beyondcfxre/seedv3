--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not DEV then
    return
end

local m = Modules.Get('guardian')

if not m or not m.AmmoLedger then
    return
end

SEED.ThreadNow(function()
    local passed, failed = 0, 0

    local function check(name, ok)
        if ok then
            passed = passed + 1
        else
            failed = failed + 1
            IO.Error(('guardian ammo ledger test failed: %s'):format(name))
        end
    end

    local now = 0
    local ledger = m.AmmoLedger.New(function() return now end)
    local weapon = GetHashKey('WEAPON_PISTOL')

    check('first report is not a gain', ledger:Track(weapon, 12) == 0)
    check('same total', ledger:Track(weapon, 12) == 0)
    check('shot lowers', ledger:Track(weapon, 8) == 0)
    check('reload is a gain', ledger:Track(weapon, 20) == 12)
    check('window total', ledger:TotalGain(weapon, 60000) == 12)

    now = 61000
    check('old gains leave the window', ledger:TotalGain(weapon, 60000) == 0)

    ledger:Track(weapon, 40)
    check('new gain counted', ledger:TotalGain(weapon, 60000) == 20)
    check('current total', ledger:Get(weapon) == 40)

    ledger:Reset(weapon)
    check('reset clears', ledger:Get(weapon) == 0)

    IO.Info(('guardian ammo ledger tests: %d passed, %d failed'):format(passed, failed))
end)
