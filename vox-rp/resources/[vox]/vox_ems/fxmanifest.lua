fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'vox_ems'
author 'Vox RP'
description 'Appels automatiques pour les ambulanciers : malaises, chutes, overdoses, agressions'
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
}
