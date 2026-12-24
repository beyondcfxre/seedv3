local CFG = {}

CFG.enabled = false
CFG.debug = false

CFG.videos = {
    ["start"] = {
        url = "https://cdn.slanting.io/global/seed/events/orbis/start.mp4",
        volume = 1.0
    },
    ["stop"] = {
        url = "https://cdn.slanting.io/global/seed/events/orbis/stop.mp4",
        volume = 1.0
    },
    ["final"] = {
        url = "https://cdn.slanting.io/global/seed/events/orbis/final.mp4",
        volume = 1.0
    }
}

CFG.glitch = {
    minDelayMs = 60000,
    maxDelayMs = 600000,
}

CFG.vortexUi = {
    durationMs = 5000,
}

CFG.room = {
    lightModel   = `light_room_u`,
    tvModel      = `prop_tv_unity`,
    renderTarget = "unity_tv",
}

CFG.orbis = {
    { name = "orbis_genese", prop = "orbs_unit_1", label = "Orbis Genèse", description = "\"Réunion illégale du groupe du Père, annonce d'un nouveau vendeur d'armes.\"" },
    { name = "orbis_lueur",  prop = "orbs_unit_2", label = "Orbis Lueur",  description = "\"Derniers instants d'un Groupe Irlandais ayant dominé l'île pendant deux ans.\"" },
    { name = "orbis_braise", prop = "orbs_unit_3", label = "Orbis Braise", description = "\"Événement Halloween de la 3ème Purge en 2023.\"" },
    { name = "orbis_mue",    prop = "orbs_unit_4", label = "Orbis Mue",    description = "\"Rassemblement BCSO, passation du poste de Sheriff à James Creed.\"" },
    { name = "orbis_zenith", prop = "orbs_unit_5", label = "Orbis Zénith", description = "\"Famille Hiedler au LS Customs, plus grande famille de Los Santos.\"" },
    { name = "orbis_augure", prop = "orbs_unit_6", label = "Orbis Augure", description = "<glitch>" },
}

Modules.Get("orbis-event-gta5"):CFG(CFG)
