Config = {}

Config.Police = { types = { 'leo' }, noms = { 'police', 'sheriff' } }

-- true = il faut faire partie d'un gang ou d'une orga (gangs Qbox) pour commander et assembler
Config.GangObligatoire = true
Config.GangsIgnores = { none = true }

---------------------------------------------------------------------------
-- Le fournisseur (contacté avec le téléphone jetable de l'indic)
---------------------------------------------------------------------------
Config.Paiement = 'black_money'
Config.Commandes = {
    { Objet = 'pieces_legeres', Label = 'Caisse de pièces légères', Quantite = 10, Prix = 6000, Icone = 'box' },
    { Objet = 'pieces_lourdes', Label = 'Caisse de pièces lourdes', Quantite = 6, Prix = 12000, Icone = 'boxes-stacked' },
}
Config.DelaiLivraison = { 3, 6 }  -- minutes avant que la caisse soit déposée
Config.DureeLivraison = 15        -- minutes pour aller la chercher
Config.RechargeCommande = 30      -- minutes entre deux commandes d'un même joueur
Config.ChanceTuyauPolice = 25     -- % de chance qu'un indic prévienne la police (zone approximative)
Config.PrimeSaisie = 750          -- prime du policier qui saisit une livraison
Config.DureeRecuperation = 8      -- secondes pour récupérer la caisse

-- Points de dépôt (la caisse est posée au sol automatiquement près de ces endroits)
Config.PointsLivraison = {
    { nom = 'les docks', coords = vector3(1000.0, -3100.0, 5.9) },
    { nom = 'la Route 68', coords = vector3(1165.17, 2710.88, 38.16) },
    { nom = 'l\'aérodrome de Sandy Shores', coords = vector3(1730.0, 3300.0, 41.2) },
    { nom = 'Paleto Bay', coords = vector3(-247.76, 6331.23, 32.43) },
}

---------------------------------------------------------------------------
-- L'atelier : on y assemble les armes (dans l'intérieur caché de vox_labos)
--   Groupes = nil : tout membre d'un gang peut l'utiliser ; sinon liste des gangs autorisés
---------------------------------------------------------------------------
Config.Ateliers = {
    { Nom = 'l\'atelier caché', Position = vector3(1162.0, -3196.6, -39.01), Rayon = 4.0, Groupes = nil },
}

Config.Difficulte = { 'easy', 'medium', 'medium' } -- mini-jeu d'assemblage
Config.NumeroLime = true -- les armes assemblées ont un numéro de série limé (introuvables)

Config.Recettes = {
    { Objet = 'WEAPON_PISTOL', Label = 'Pistolet', Pieces = { pieces_legeres = 3 }, Duree = 20 },
    { Objet = 'WEAPON_MICROSMG', Label = 'Micro-SMG', Pieces = { pieces_legeres = 4, pieces_lourdes = 1 }, Duree = 30 },
    { Objet = 'WEAPON_PUMPSHOTGUN', Label = 'Fusil à pompe', Pieces = { pieces_legeres = 2, pieces_lourdes = 2 }, Duree = 30 },
    { Objet = 'WEAPON_ASSAULTRIFLE', Label = 'Fusil d\'assaut', Pieces = { pieces_legeres = 3, pieces_lourdes = 4 }, Duree = 45 },
    { Objet = 'ammo-9', Label = 'Munitions 9 mm (x30)', Quantite = 30, Pieces = { pieces_legeres = 1 }, Duree = 10 },
}

Config.NomsPieces = { pieces_legeres = 'pièces légères', pieces_lourdes = 'pièces lourdes' }
