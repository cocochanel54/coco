Config = {}

Config.Police = { types = { 'leo' }, noms = { 'police', 'sheriff' } }

-- Un QG par gang ou organisation.
--   Groupe : nom du gang (ou du métier) dans Qbox. Les orgas se créent comme des gangs dans qbx_core.
--   Centre / Rayon : la zone du QG
--   Coffre : où se trouve le coffre partagé (place-toi et tape /qg_pos pour avoir la position)
--   Couleur : couleur du point sur la carte des membres
-- POSITIONS D'EXEMPLE, à adapter à tes gangs et orgas.
Config.QG = {
    { Groupe = 'families', Label = 'QG des Families', Centre = vector3(106.0, -1940.0, 20.8), Rayon = 45.0, Coffre = vector3(106.0, -1940.0, 20.8), Couleur = 2 },
    { Groupe = 'lostmc', Label = 'Club des Lost MC', Centre = vector3(982.4, -104.7, 74.85), Rayon = 35.0, Coffre = vector3(982.4, -104.7, 74.85), Couleur = 40 },
    -- { Groupe = 'ballas', Label = 'QG des Ballas', Centre = vector3(x, y, z), Rayon = 40.0, Coffre = vector3(x, y, z), Couleur = 27 },
    -- { Groupe = 'cartel', Label = 'Hacienda du Cartel', Centre = vector3(x, y, z), Rayon = 60.0, Coffre = vector3(x, y, z), Couleur = 5 },
}

-- Coffre partagé (ox_inventory)
Config.Coffre = { Places = 60, Poids = 300000 }

-- Minutes entre deux alertes « quelqu'un rôde » pour un même QG
Config.RechargeAlerte = 5
