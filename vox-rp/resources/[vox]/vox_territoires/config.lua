Config = {}

-- Quartiers qu'on peut contrôler (code de zone du jeu = nom affiché)
Config.Zones = {
    DAVIS = 'Davis',
    STRAW = 'Strawberry',
    CHAMH = 'Chamberlain Hills',
    RANCHO = 'Rancho',
    BANNING = 'Banning',
    CYPRE = 'Cypress Flats',
    ELYSIAN = 'Elysian Island',
    MURRI = 'Murrieta Heights',
    LMESA = 'La Mesa',
    EBURO = 'El Burro Heights',
    SKID = 'Mission Row',
    TEXTI = 'Textile City',
    KOREAT = 'Little Seoul',
    VESP = 'Vespucci',
    DELPE = 'Del Perro',
    MIRR = 'Mirror Park',
    EAST_V = 'East Vinewood',
    SANDY = 'Sandy Shores',
    GRAPES = 'Grapeseed',
    PALETO = 'Paleto Bay',
}

-- Unités de drogue vendues par le gang dans le quartier pour pouvoir le revendiquer
Config.InfluenceMin = 20

-- Chaque jour, l'influence de tous les gangs est multipliée par ce chiffre (il faut entretenir son territoire)
Config.Declin = 0.85

-- Vendre sur son propre territoire rapporte plus
Config.BonusPrix = 1.2

-- Alerte quand quelqu'un d'autre vend beaucoup sur un territoire
Config.Alerte = {
    Quantite = 10,  -- unités vendues…
    Fenetre = 30,   -- …en moins de 30 minutes
    Recharge = 15,  -- minutes avant une nouvelle alerte pour le même quartier
}

-- true = seul le chef du gang peut revendiquer un quartier
Config.ChefSeulement = true

-- Noms de gang Qbox qui ne comptent pas (« none » = pas de gang)
Config.GangsIgnores = { none = true }
