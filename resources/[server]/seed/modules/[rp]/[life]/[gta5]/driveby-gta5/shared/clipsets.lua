--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("driveby-gta5")

m.CLIPSET_PREFIX = "delta@enda@p2x@"
m.DISABLED_CLIPSET = "none"

function m.HasAsset()
    return GetResourceState("ENDA_01") == "started"
end

m:OnStart(function()
    if not m.HasAsset() then
        IO.Warn("driveby-gta5: asset 'ENDA_01' is not started, module disabled")
    end
end)

m.DefaultClipsets = {
    [0] = "v8k@tsd",
    [1] = "m2q@tsd",
    [2] = "p7l@tsd"
}

m.SeatFamilies = {
    [0] = { "v8k", "k4h", "c9z" },
    [1] = { "m2q", "c9z" },
    [2] = { "p7l", "c9z" }
}
m.AllFamilies = { "v8k", "k4h", "m2q", "p7l", "c9z" }

m.ClipsetFamilies = {
    v8k = {
        "crd", "cxv", "gbd", "gbp", "gid", "giv", "gnp", "grp", "gsd", "gxv", "jiv", "jjd",
        "jjp", "jjv", "jrd", "jrv", "jxd", "jxv", "kbp", "khd", "kid", "kit", "krt", "ksd",
        "ksp", "kud", "kup", "kut", "mjd", "mrv", "qup", "rid", "rjd", "rrd", "rrv", "rsv",
        "rud", "rxd", "tid", "tig", "tiv", "tjd", "tjv", "trd", "trv", "tsd", "tuv", "txd",
        "txv", "vic", "vid", "vip", "viv", "vjd", "vjp", "vjv", "vrd", "vrv", "vsd", "vsp",
        "vud", "vup", "vuv", "vxd", "vxv", "xbd", "xsd", "xud", "xxd", "yid", "yiv", "yjd",
        "yjv", "yrd", "yrp", "yrv", "yxd", "yxp", "yxv", "zbp", "zfd", "zst"
    },
    k4h = {
        "gbd", "gbp", "ghd", "gsp", "gsv", "guv", "jid", "khd", "kiv", "ksv", "kud", "kup",
        "rid", "riv", "rrd", "rrv", "rsb", "rsd", "rsv", "rud", "tbp", "thd", "tid", "tig",
        "tip", "tiv", "trd", "trv", "tsd", "tsv", "tud", "tup", "tuv", "txd", "txv", "vbd",
        "vid", "vip", "viv", "vjp", "vrd", "vrv", "vsd", "vsp", "vud", "vup", "vuv", "xid",
        "xsd", "xud", "yid", "yiv", "yrd", "ysd", "yxd"
    },
    m2q = {
        "cbd", "chd", "chp", "cip", "civ", "cjp", "cmp", "cmt", "crd", "crv", "csd", "csp",
        "csv", "cud", "cxd", "cxp", "dsd", "dsp", "dub", "jhv", "jid", "jmd", "jmp", "jrd",
        "jsd", "jsp", "jst", "jsv", "jud", "jxd", "jxp", "lbp", "lid", "lrv", "lsp", "lxd",
        "lxp", "puv", "tbp", "tid", "tit", "tiv", "tjd", "trd", "trv", "tsd", "txd", "txp",
        "txv", "vrd", "vxd"
    },
    p7l = {
        "gbd", "ghp", "giv", "grd", "grp", "gsd", "gsv", "gxd", "gxp", "gxt", "gxv", "jjv",
        "jsd", "jxd", "krd", "krp", "ksd", "kup", "rrd", "rxd", "tid", "tiv", "trd", "trv",
        "tsd", "tst", "tsv", "txd", "txv", "vbp", "vfd", "vip", "vrd", "vrp", "vsd", "vst",
        "vud", "vup", "vut", "vuv", "vxd", "vxp", "vxv", "xid", "xud", "yid", "yrd", "yrp",
        "yrv", "ysp", "yxp", "zbb", "zbd", "zrp"
    },
    c9z = {
        "cbd", "cbp", "cfp", "crd", "crv", "csd", "csp", "csv", "cud", "dbt", "dhd", "dhp",
        "jbd", "jbv", "jid", "jip", "jiv", "jrd", "jrv", "jsb", "jsc", "jsd", "jsp", "jsv",
        "jub", "jud", "jup", "juv", "jxd", "jxp", "jxv", "lhd", "lip", "lsd", "lsp", "lsv",
        "lud", "lup", "mbd", "mrd", "mud", "pfd", "php", "rrd", "rrv", "rsd", "rsv", "tbd",
        "tid", "tiv", "trd", "trp", "trv", "tsd", "tsv", "tud", "tup", "tuv", "txd", "txv",
        "vid", "viv", "vrv", "vxd", "vxp", "vxv", "xjd", "ybp", "yiv", "yrd", "ysd", "ysv",
        "yxd"
    },
}

m.KnownClipsets = {}

for family, codes in pairs(m.ClipsetFamilies) do
    for i = 1, #codes do
        m.KnownClipsets[("%s@%s"):format(family, codes[i])] = true
    end
end
