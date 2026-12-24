--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}
SetSchemaCFG('laboratory', CFG)

CFG.SynthesisTime = DEV and 10 or 5 * 60

CFG.SeedsPerSynthesis = 1

CFG.SequencerReserveTime = 60

CFG.SequencerReserveRefresh = 20

CFG.SequencerMatchRadius = 1.0

CFG.SequencerInteractDistance = 3.0

CFG.SequencerMaxDistanceFromZone = 10.0

CFG.AbandonedSessionTime = 7 * 24 * 60 * 60

CFG.SessionsPersistInterval = 30

CFG.DnaSequencerModels = { 666561306, `v_med_trolley2` }
