local m = iAm("afk-rewards-gta5")

local CFG = {}

CFG.npcs = {
    { model = "s_m_y_ammucity_01", coords = vec4(239.915, -820.465, 29.071, 30.472) },
    { model = "s_m_y_ammucity_01", coords = vec4(-524.146, -221.428, 35.702, 197.844) },
    { model = "s_m_y_ammucity_01", coords = vec4(-1141.062, -731.270, 19.536, 140.400) },
    { model = "s_m_y_ammucity_01", coords = vec4(-2031.486, -447.627, 10.518, 143.165) },

    { model = "s_m_y_ammucity_01", coords = vec4(1782.515, 3714.228, 33.001, 160.663) },

    { model = "s_m_y_ammucity_01", coords = vec4(133.089, 6639.091, 30.778, 225.714) },

    { model = "s_m_y_ammucity_01", coords = vec4(4507.632, -4522.752, 3.207, 260.349) },
}

CFG.tiers = {
    {
        role = 'standard',
        label = 'Récompense Standard',
        timeRequiredSecs = 60,
        amount = 110,
        color = '#10b981'
    },
    {
        role = 'vip',
        label = 'Récompense VIP',
        timeRequiredSecs = 60 * 2,
        amount = 150,
        color = '#feed69'
    },
    {
        role = 'vip+',
        label = 'Récompense VIP+',
        timeRequiredSecs = 60 * 5,
        amount = 180,
        color = '#ffa400'
    },
    {
        role = 'mvp',
        label = 'Récompense MVP',
        timeRequiredSecs = 60 * 15,
        amount = 525,
        color = '#69f6ff'
    },
    {
        role = 'elite',
        label = 'Récompense Elite',
        timeRequiredSecs = 60 * 30,
        amount = 1100,
        color = '#00ba60'
    },
    {
        role = 'prestige',
        label = 'Récompense Prestige',
        timeRequiredSecs = 60 * 60,
        amount = 2250,
        color = '#be0d12'
    },
}

m:CFG(CFG)
