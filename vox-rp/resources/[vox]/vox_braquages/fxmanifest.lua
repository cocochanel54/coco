fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'vox_braquages'
author 'Vox RP'
description 'Braquages de commerces PNJ avec limites, alarme et caméras'
version '0.1.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
}

client_script 'client.lua'
server_script 'server.lua'

dependencies {
    'ox_lib',
    'qbx_core',
    'vox_temoins',
}
