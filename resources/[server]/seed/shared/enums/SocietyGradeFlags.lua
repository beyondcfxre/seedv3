--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

E.SocietyGradeFlags = {
    DELETABLE = 1 << 0,
    MOVABLE = 1 << 1
}
E.SGFlags = E.SocietyGradeFlags
E.SGFlags.ALL = ~0
E.SGFlags.NONE = 0
E.SGFlags.DEFAULT = E.SGFlags.DELETABLE | E.SGFlags.MOVABLE