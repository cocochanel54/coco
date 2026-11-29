fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'vox_braquages'
author 'Vox RP'
description 'Braquages : supérettes, bijouterie et banques (avec préparation), indic, alarme et caméras'
version '0.2.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
}

client_scripts {
    'client/outils.lua',
    'client/superettes.lua',
    'client/gros.lua',
    'client/indic.lua',
}

server_scripts {
    'server/outils.lua',
    'server/superettes.lua',
    'server/gros.lua',
    'server/indic.lua',
}

dependencies {
    'ox_lib',
    'qbx_core',
    'ox_inventory',
    'vox_temoins',
}
