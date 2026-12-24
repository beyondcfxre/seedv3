local m = iAm("aircraft-radar-gta5")

local CFG = {}

CFG.DetectionRange = 2000

CFG.UpdateInterval = 1000

CFG.SweepTotalTime = 15000

CFG.MuteDurationSeconds = 60

CFG.AuthorizedModels = {
    'polmav',
    'polmav_killer',
    'mavericksasp',
}

m:CFG(CFG)
