fx_version("cerulean")
game("common")

author("Slanting Studios")
description("SEED Project - Underdog (reseau, routage d'evenements, ordre de demarrage)")
version("2.0.0")

lua54("yes")

shared_script "shared/main.lua"
shared_script "shared/logger.lua"
shared_script "shared/eventbase.lua"

client_script "client/router.lua"
server_script "server/main.lua"

dependency "/assetpacks"
