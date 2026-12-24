fx_version('cerulean')
game('gta5')

author('Slanting Studios')
description('SessionManager - gestion des sessions et verrouillage hôte')
version('1.0.0')

lua54('yes')

server_script('server/host_lock.lua')
client_script('client/empty.lua')
