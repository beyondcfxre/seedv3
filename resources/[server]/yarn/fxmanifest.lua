fx_version('cerulean')
game('common')

author('Cfx.re')
description('Builds resources with yarn. To learn more: https://classic.yarnpkg.com')
version('1.0.0')
repository('https://github.com/citizenfx/cfx-server-data')

lua54('yes')

server_script('yarn_builder.js')
