Config = {}

-- Qui reçoit les appels : ambulanciers en service
Config.Ems = { types = { 'ems' }, noms = { 'ambulance' } }

Config.Appels = {
    ChanceParMinute = 15, -- % de chance chaque minute qu'un appel arrive (s'il y a des ambulanciers en service)
    MaxEnMemeTemps = 2,   -- et jamais plus d'appels que d'ambulanciers en service
    Duree = 12,           -- minutes avant qu'un autre service prenne le patient en charge (appel raté)
    Ecart = 150.0,        -- le patient est quelque part autour du lieu choisi
}

-- Quartiers d'où partent les appels (le patient est posé sur le trottoir le plus proche)
Config.Lieux = {
    { nom = 'Legion Square', coords = vector3(195.17, -933.77, 30.69) },
    { nom = 'Alta', coords = vector3(-269.40, -955.30, 31.22) },
    { nom = 'Strawberry', coords = vector3(340.97, -1396.33, 32.51) },
    { nom = 'Grove Street', coords = vector3(-47.02, -1758.23, 29.42) },
    { nom = 'Little Seoul', coords = vector3(-706.06, -913.97, 19.22) },
    { nom = 'Vespucci', coords = vector3(-1221.58, -908.15, 12.33) },
    { nom = 'Mirror Park', coords = vector3(1164.71, -322.94, 69.21) },
    { nom = 'Vinewood', coords = vector3(372.66, 326.98, 103.57) },
    { nom = 'Sandy Shores', coords = vector3(1959.82, 3740.48, 32.34) },
    { nom = 'Paleto Bay', coords = vector3(-247.76, 6331.23, 32.43) },
}

-- Types d'appels : le soin à faire, sa difficulté (mini-jeu) et sa durée (secondes)
Config.Types = {
    malaise = {
        Poids = 3, Titre = 'Malaise cardiaque', Inconscient = true,
        Texte = 'Une personne s\'est effondrée dans la rue, elle ne respire plus.',
        Soin = 'Massage cardiaque', Difficulte = { 'medium', 'medium', 'hard' }, Duree = 10,
        Anim = { dict = 'mini@cpr@char_a@cpr_str', clip = 'cpr_pumpchest' },
    },
    chute = {
        Poids = 3, Titre = 'Chute', Inconscient = false,
        Texte = 'Quelqu\'un est tombé, sa jambe a l\'air cassée.',
        Soin = 'Poser une attelle', Difficulte = { 'easy', 'medium' }, Duree = 8,
        Anim = { dict = 'amb@medic@standing@tendtodead@idle_a', clip = 'idle_a' },
    },
    overdose = {
        Poids = 2, Titre = 'Overdose', Inconscient = true,
        Texte = 'Une personne fait une overdose, elle est inconsciente.',
        Soin = 'Injecter l\'antidote', Difficulte = { 'medium', 'hard' }, Duree = 6,
        Anim = { dict = 'amb@medic@standing@tendtodead@idle_a', clip = 'idle_a' },
    },
    agression = {
        Poids = 2, Titre = 'Agression', Inconscient = false,
        Texte = 'Une personne a été poignardée, elle perd beaucoup de sang.',
        Soin = 'Compresser la plaie', Difficulte = { 'medium', 'medium' }, Duree = 8,
        Anim = { dict = 'amb@medic@standing@tendtodead@idle_a', clip = 'idle_a' },
    },
}

-- Erreurs (mini-jeu raté) avant que le patient ne meure
Config.Erreurs = 2

-- Primes (salaire en plus du métier) : réalistes, pas de fortune
Config.Primes = { Soin = 200, Transport = 150 }

Config.ModelesPatients = { 'a_m_y_business_01', 'a_f_y_tourist_01', 'a_m_m_farmer_01', 'a_f_m_bevhills_01', 'a_m_y_hipster_01' }

-- Où déposer le patient pour le bonus de transport
Config.Hopitaux = {
    { nom = 'Pillbox Hill', coords = vector3(298.62, -584.54, 43.26) },
    { nom = 'Strawberry', coords = vector3(340.97, -1396.33, 32.51) },
    { nom = 'Sandy Shores', coords = vector3(1839.44, 3672.71, 34.28) },
    { nom = 'Paleto Bay', coords = vector3(-247.76, 6331.23, 32.43) },
}
