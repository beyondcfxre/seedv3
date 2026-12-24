local m = Modules.Get('jobsbuilder')

if not m then
    return
end

local CFG <const> = m:CFG()

function m.PaySalary(player, amount, reason)
    local banking = Modules.Get('banking-gta5')

    if banking and banking.DepositToCharacter and banking.DepositToCharacter(player, amount, reason) then
        return true
    end

    return player:AddCurrency('cash', amount, reason) ~= false
end

local function payPlayer(player)
    local character = player:GetCharacter()
    local societies = Modules.Get('society')

    if not character or not societies then
        return
    end

    local report = {}
    local inJob, paid = false, false

    for _, entry in ipairs(character.societies or {}) do
        if entry.type == 'job' then
            inJob = true

            if entry.inService then
                local grade = m.GetMemberGrade(player, entry.id)
                local salary = math.floor(grade and tonumber(grade.salary) or 0)

                if salary > 0 then
                    if societies.RemoveTreasury(entry.id, salary, ('paycheck:%s'):format(character.id)) then
                        m.PaySalary(player, salary, 'paycheck')
                        report[#report + 1] = { entry.id, salary }
                        paid = true
                    else
                        report[#report + 1] = { entry.id, salary, 'not_enough_money' }
                    end
                end
            end
        end
    end

    if #report > 0 then
        m:EmitClient('paychecksReport', player.source, report)
    end

    if not paid and (not inJob or #report == 0) then
        local salary = CFG.UnemployedSalary or 0

        if salary > 0 then
            m.PaySalary(player, salary, 'paycheck:state')
            m:EmitClient('paycheckGeneralizedReport', player.source, 1)
        end
    end
end

CreateThread(function()
    while true do
        Wait(CFG.PaycheckInterval or (30 * 60 * 1000))

        for _, player in pairs(SEED.GetPlayers()) do
            local ok, err = pcall(payPlayer, player)

            if not ok then
                IO.Warn(('jobsbuilder: paycheck failed: %s'):format(tostring(err)))
            end
        end
    end
end)
