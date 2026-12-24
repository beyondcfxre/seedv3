fx_version('cerulean')
game('common')

author('Slanting Studios')
description('xdb - pilote de base de données MySQL/MariaDB pour FXServer')
version('1.0.0')

lua54('yes')

server_scripts({
    'server/wrapper.lua',
    'server/changeset.lua',
})
