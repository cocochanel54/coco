fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'vox_economie'
author 'Vox RP'
description 'Économie progressive : blanchiment tenu par un groupe, réputation criminelle par niveaux'
version '0.1.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
}

client_script 'client.lua'

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server.lua',
}

dependencies {
    'ox_lib',
    'oxmysql',
    'qbx_core',
    'ox_inventory',
}
