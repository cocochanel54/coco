-- Appels ambulanciers (côté serveur) : création, soins, transport, primes

local appels = {} -- [id] = appel
local compteur = 0

local function joueurQbox(src)
    return exports.qbx_core:GetPlayer(src)
end

local function estEms(src)
    local joueur = joueurQbox(src)
    local job = joueur and joueur.PlayerData and joueur.PlayerData.job
    if not job or not job.onduty then
        return false
    end
    for _, t in ipairs(Config.Ems.types) do
        if job.type == t then
            return true
        end
    end
    for _, n in ipairs(Config.Ems.noms) do
        if job.name == n then
            return true
        end
    end
    return false
end

local function ambulanciers()
    local liste = {}
    for _, idTexte in ipairs(GetPlayers()) do
        local id = tonumber(idTexte)
        if estEms(id) then
            liste[#liste + 1] = id
        end
    end
    return liste
end

local function positionJoueur(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then
        return nil
    end
    return GetEntityCoords(ped)
end

local function distance2D(a, b)
    local dx, dy = a.x - b.x, a.y - b.y
    return math.sqrt(dx * dx + dy * dy)
end

local function vecteur(v)
    if type(v) ~= 'vector3' and type(v) ~= 'table' then
        return nil
    end
    local x, y, z = v.x, v.y, v.z
    if type(x) ~= 'number' or type(y) ~= 'number' or type(z) ~= 'number' or x ~= x or y ~= y or z ~= z then
        return nil
    end
    return vector3(x, y, z)
end

local function notifier(src, texte, genre)
    TriggerClientEvent('ox_lib:notify', src, {
        title = 'Ambulance',
        description = texte,
        type = genre or 'inform',
        icon = 'truck-medical',
        position = 'top',
    })
end

local function nombreAppels()
    local n = 0
    for _ in pairs(appels) do
        n = n + 1
    end
    return n
end

local function tirage(liste)
    local total = 0
    for _, element in pairs(liste) do
        total = total + (element.Poids or 1)
    end
    local valeur = math.random() * total
    local cles = {}
    for cle in pairs(liste) do
        cles[#cles + 1] = cle
    end
    table.sort(cles)
    for _, cle in ipairs(cles) do
        valeur = valeur - (liste[cle].Poids or 1)
        if valeur <= 0 then
            return cle
        end
    end
    return cles[#cles]
end

-- Envoie l'état d'un appel à tous les ambulanciers en service
local function diffuser(appel)
    for _, id in ipairs(ambulanciers()) do
        TriggerClientEvent('vox_ems:etat', id, appel.id, appel.etat, appel.position, appel.transporteur)
    end
end

local function terminer(appel, message, genre)
    if not appels[appel.id] then
        return
    end
    appels[appel.id] = nil
    for _, id in ipairs(ambulanciers()) do
        TriggerClientEvent('vox_ems:fin', id, appel.id)
        if message then
            notifier(id, message, genre)
        end
    end
end

local function creerAppel()
    local nomType = tirage(Config.Types)
    local genre = Config.Types[nomType]
    local lieu = Config.Lieux[math.random(#Config.Lieux)]
    local angle = math.random() * 2 * math.pi
    local ecart = math.random() * Config.Appels.Ecart
    compteur = compteur + 1
    local appel = {
        id = compteur,
        type = nomType,
        lieu = lieu.nom,
        approx = vector3(lieu.coords.x + math.cos(angle) * ecart, lieu.coords.y + math.sin(angle) * ecart, lieu.coords.z),
        etat = 'attente',
        erreurs = 0,
        modele = Config.ModelesPatients[math.random(#Config.ModelesPatients)],
    }
    appels[appel.id] = appel
    for _, id in ipairs(ambulanciers()) do
        TriggerClientEvent('vox_ems:appel', id, {
            id = appel.id,
            type = nomType,
            lieu = lieu.nom,
            approx = appel.approx,
            modele = appel.modele,
        })
        notifier(id, ('%s près de %s : %s'):format(genre.Titre, lieu.nom, genre.Texte), 'warning')
    end
    SetTimeout(Config.Appels.Duree * 60000, function()
        if appels[appel.id] == appel and appel.etat ~= 'transport' then
            terminer(appel, ('%s près de %s : un autre service a pris le patient en charge.'):format(genre.Titre, lieu.nom), 'inform')
        end
    end)
end

-- Chaque minute, un appel peut tomber s'il y a des ambulanciers en service
CreateThread(function()
    while true do
        Wait(60000)
        local nombre = #ambulanciers()
        if nombre > 0 and nombreAppels() < math.min(Config.Appels.MaxEnMemeTemps, nombre) and math.random(100) <= Config.Appels.ChanceParMinute then
            creerAppel()
        end
    end
end)

-- Pour tester ou pour le staff : /appel_ems
RegisterCommand('appel_ems', function(src)
    creerAppel()
end, true)

-- Un ambulancier qui prend son service reçoit les appels en cours
RegisterNetEvent('vox_ems:demanderAppels', function()
    local src = source
    if not estEms(src) then
        return
    end
    for _, appel in pairs(appels) do
        TriggerClientEvent('vox_ems:appel', src, { id = appel.id, type = appel.type, lieu = appel.lieu, approx = appel.approx, modele = appel.modele })
        TriggerClientEvent('vox_ems:etat', src, appel.id, appel.etat, appel.position, appel.transporteur)
    end
end)

---------------------------------------------------------------------------
-- Sur place
---------------------------------------------------------------------------

RegisterNetEvent('vox_ems:placer', function(id, position)
    local src = source
    local appel = appels[id]
    position = vecteur(position)
    if not appel or appel.position or not position or not estEms(src) then
        return
    end
    local joueur = positionJoueur(src)
    if distance2D(position, appel.approx) > 80.0 or not joueur or distance2D(joueur, position) > 300.0 then
        return
    end
    appel.position = position
    diffuser(appel)
end)

local function appelProche(src, id, etat, distanceMax)
    local appel = appels[id]
    local joueur = positionJoueur(src)
    if not appel or appel.etat ~= etat or not appel.position or not joueur or not estEms(src) then
        return nil
    end
    if distance2D(joueur, appel.position) > (distanceMax or 3.5) then
        return nil
    end
    return appel
end

lib.callback.register('vox_ems:debutSoin', function(src, id)
    local appel = appelProche(src, id, 'attente')
    if not appel then
        return false, 'Il faut être ambulancier en service, à côté du patient.'
    end
    if appel.soin and appel.soin.fin > os.time() and appel.soin.src ~= src then
        return false, 'Un collègue s\'en occupe déjà.'
    end
    local genre = Config.Types[appel.type]
    appel.soin = { src = src, debut = os.time(), fin = os.time() + genre.Duree + 30 }
    return true, { soin = genre.Soin, duree = genre.Duree, difficulte = genre.Difficulte, anim = genre.Anim }
end)

RegisterNetEvent('vox_ems:finSoin', function(id, reussi)
    local src = source
    local appel = appelProche(src, id, 'attente')
    if not appel or not appel.soin or appel.soin.src ~= src then
        return
    end
    local genre = Config.Types[appel.type]
    local soin = appel.soin
    appel.soin = nil
    if os.time() - soin.debut < genre.Duree - 1 then
        return
    end
    if reussi ~= true then
        appel.erreurs = appel.erreurs + 1
        if appel.erreurs >= Config.Erreurs then
            return terminer(appel, ('Malgré vos efforts, le patient près de %s est décédé.'):format(appel.lieu), 'error')
        end
        return notifier(src, 'Le patient réagit mal… recommence, vite !', 'error')
    end
    appel.etat = 'stabilise'
    joueurQbox(src).Functions.AddMoney('bank', Config.Primes.Soin, 'vox_ems:soin')
    notifier(src, ('Patient stabilisé ! Prime : %d $. Installe-le dans l\'ambulance pour l\'emmener à l\'hôpital (bonus).'):format(Config.Primes.Soin), 'success')
    diffuser(appel)
end)

RegisterNetEvent('vox_ems:charger', function(id)
    local src = source
    local appel = appelProche(src, id, 'stabilise', 4.0)
    if not appel then
        return
    end
    appel.etat = 'transport'
    appel.transporteur = src
    diffuser(appel)
    notifier(src, 'Patient installé. Dépose-le à l\'hôpital le plus proche (itinéraire sur la carte).', 'success')
end)

RegisterNetEvent('vox_ems:deposer', function(id)
    local src = source
    local appel = appels[id]
    local joueur = positionJoueur(src)
    if not appel or appel.etat ~= 'transport' or appel.transporteur ~= src or not joueur then
        return
    end
    local aLHopital = false
    for _, hopital in ipairs(Config.Hopitaux) do
        if distance2D(joueur, hopital.coords) < 30.0 then
            aLHopital = true
        end
    end
    if not aLHopital then
        return
    end
    joueurQbox(src).Functions.AddMoney('bank', Config.Primes.Transport, 'vox_ems:transport')
    notifier(src, ('Patient confié à l\'hôpital. Prime : %d $. Beau travail !'):format(Config.Primes.Transport), 'success')
    terminer(appel)
end)

AddEventHandler('playerDropped', function()
    local src = source
    for _, appel in pairs(appels) do
        if appel.transporteur == src then
            terminer(appel, ('Le patient de %s a été pris en charge par un autre service.'):format(appel.lieu))
        end
    end
end)
