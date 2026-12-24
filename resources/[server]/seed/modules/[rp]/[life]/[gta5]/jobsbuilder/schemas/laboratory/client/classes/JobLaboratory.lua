--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('laboratory')

local JobLaboratory = m.JobLaboratory

function JobLaboratory.New(jobNode, dnaSequencer)
    local self = JobLaboratory:Adopt(jobNode)
    self.dnaSequencer = dnaSequencer

    self:Spawn()

    return self
end

function JobLaboratory.FromClientData(clData)
    local jobNode = m.WorldJob.FromClientData(clData)
    local memberData = m.WorldJob.MemberDataOf(clData)
    return JobLaboratory.New(jobNode, memberData.dnaSequencer)
end

function JobLaboratory:Spawn()
    if not self.dnaSequencer then
        return
    end

    self.dnaSequencerZone = m.CreateBuilderZone(self.dnaSequencer, {
        markerType = -1,
        zoneScale = 5.0,
    })

    self.dnaSequencerZone:on('entered', function()
        s.EnterDnaSequencerZone(self.societyId)
    end)

    self.dnaSequencerZone:on('exited', function()
        s.ExitDnaSequencerZone(self.societyId)
    end)
end

function JobLaboratory:Destroy()
    JobLaboratory.Super.Destroy(self)

    if self.dnaSequencerZone then
        if self.dnaSequencerZone:IsIn() then
            s.ExitDnaSequencerZone(self.societyId)
        end

        self.dnaSequencerZone:Destroy()
        self.dnaSequencerZone = nil
    end
end

m.JobLaboratory = JobLaboratory