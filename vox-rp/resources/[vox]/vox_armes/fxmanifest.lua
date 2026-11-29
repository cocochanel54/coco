fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'vox_armes'
author 'Vox RP'
description 'Trafic d armes : commandes au fournisseur, livraisons à intercepter, atelier d assemblage'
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
    'ox_inventory',
}
