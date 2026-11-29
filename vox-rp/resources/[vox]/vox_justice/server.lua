-- Justice (côté serveur) : garde à vue, prison, évasions, casier judiciaire.
-- Les peines sont enregistrées en base : une déconnexion ne fait pas sortir de prison.

local peines = {}    -- [citizenid] = { genre, reste (secondes), motif, evade, src, cellule }
local parJoueur = {} -- [joueur] = citizenid
local recharges = {} -- [joueur] = heure avant la prochaine corvée possible

---------------------------------------------------------------------------
-- Outils
---------------------------------------------------------------------------

local function joueurQbox(src)
    return exports.qbx_core:GetPlayer(src)
end

local function citizenid(src)
    local joueur = joueurQbox(src)
    return joueur and joueur.PlayerData and joueur.PlayerData.citizenid
end

local function nomPerso(src)
    local joueur = joueurQbox(src)
    local infos = joueur and joueur.PlayerData and joueur.PlayerData.charinfo
    if infos and infos.firstname then
        return ('%s %s'):format(infos.firstname, infos.lastname or '')
    end
    return GetPlayerName(src) or ('Joueur ' .. src)
end

local function aLeRole(src, regle, enService)
    local joueur = joueurQbox(src)
    local job = joueur and joueur.PlayerData and joueur.PlayerData.job
    if not job or (enService and not job.onduty) then
        return false
    end
    for _, t in ipairs(regle.types) do
        if job.type == t then
            return true
        end
    end
    for _, n in ipairs(regle.noms) do
        if job.name == n then
            return true
        end
    end
    return false
end

local function estPolice(src)
    return aLeRole(src, Config.Police, true)
end

local function estJuge(src)
    return estPolice(src) or aLeRole(src, Config.Juges, false)
end

local function positionJoueur(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then
        return nil
    end
    return GetEntityCoords(ped)
end

local function notifier(src, texte, genre)
    if src == 0 then
        print('[vox_justice] ' .. texte)
        return
    end
    TriggerClientEvent('ox_lib:notify', src, {
        title = 'Justice',
        description = texte,
        type = genre or 'inform',
        icon = 'scale-balanced',
        position = 'top',
    })
end

local function joueurConnecte(id)
    for _, idTexte in ipairs(GetPlayers()) do
        if tonumber(idTexte) == id then
            return true
        end
    end
    return false
end

local function formaterDuree(secondes)
    local minutes = math.ceil(secondes / 60)
    return minutes <= 1 and '1 minute' or ('%d minutes'):format(minutes)
end

---------------------------------------------------------------------------
-- Base de données
---------------------------------------------------------------------------

local function sauvegarder(c)
    local p = peines[c]
    if not p then
        return
    end
    MySQL.query.await(
        'REPLACE INTO vox_peines (citizenid, genre, reste, motif, evade) VALUES (?, ?, ?, ?, ?)',
        { c, p.genre, math.floor(p.reste), p.motif, p.evade and 1 or 0 }
    )
end

local function inscrireAuCasier(c, genre, motif, duree, agent)
    MySQL.insert.await(
        'INSERT INTO vox_casier (citizenid, genre, motif, duree, agent, date) VALUES (?, ?, ?, ?, ?, ?)',
        { c, genre, motif, duree, agent, os.time() }
    )
end

---------------------------------------------------------------------------
-- Incarcération et libération
---------------------------------------------------------------------------

local function envoyer(src, c)
    local p = peines[c]
    local position
    if p.genre == 'gav' then
        p.cellule = p.cellule or math.random(#Config.GardeAVue.Cellules)
        position = Config.GardeAVue.Cellules[p.cellule]
    else
        position = Config.Prison.Arrivee[math.random(#Config.Prison.Arrivee)]
    end
    TriggerClientEvent('vox_justice:incarcerer', src, {
        genre = p.genre,
        reste = p.reste,
        motif = p.motif,
        evade = p.evade,
        position = position,
    })
end

local function liberer(c, raison, surPlace)
    local p = peines[c]
    if not p then
        return
    end
    peines[c] = nil
    MySQL.query.await('DELETE FROM vox_peines WHERE citizenid = ?', { c })
    if p.src and joueurConnecte(p.src) then
        TriggerClientEvent('vox_justice:liberer', p.src, p.genre, surPlace)
        notifier(p.src, raison or 'Tu as purgé ta peine. Tu es libre.', 'success')
        parJoueur[p.src] = nil
    end
end

-- Le temps passe (sauf pour les évadés, qui devront purger leur peine)
CreateThread(function()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS vox_peines (
            citizenid VARCHAR(64) PRIMARY KEY,
            genre VARCHAR(16) NOT NULL,
            reste INT NOT NULL,
            motif VARCHAR(255) NOT NULL DEFAULT '',
            evade TINYINT(1) NOT NULL DEFAULT 0
        )
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS vox_casier (
            id INT AUTO_INCREMENT PRIMARY KEY,
            citizenid VARCHAR(64) NOT NULL,
            genre VARCHAR(16) NOT NULL,
            motif VARCHAR(255) NOT NULL,
            duree INT NOT NULL,
            agent VARCHAR(100) NOT NULL,
            date INT NOT NULL,
            INDEX idx_citizenid (citizenid)
        )
    ]])
    for _, ligne in ipairs(MySQL.query.await('SELECT * FROM vox_peines') or {}) do
        peines[ligne.citizenid] = {
            genre = ligne.genre,
            reste = ligne.reste,
            motif = ligne.motif,
            evade = ligne.evade == 1 or ligne.evade == true,
        }
    end

    local tours = 0
    while true do
        Wait(10000)
        tours = tours + 1
        for c, p in pairs(peines) do
            if p.src and not p.evade then
                p.reste = p.reste - 10
                if p.reste <= 0 then
                    liberer(c)
                elseif tours % 6 == 0 then
                    sauvegarder(c)
                    TriggerClientEvent('vox_justice:maj', p.src, p.reste, p.evade)
                end
            end
        end
    end
end)

---------------------------------------------------------------------------
-- Connexion / déconnexion
---------------------------------------------------------------------------

-- Le joueur demande s'il a une peine en cours (après le chargement de son personnage)
RegisterNetEvent('vox_justice:verifier', function()
    local src = source
    local c = citizenid(src)
    if not c then
        return -- personnage pas encore chargé, le joueur redemandera
    end
    TriggerClientEvent('vox_justice:verifie', src)
    parJoueur[src] = c
    local p = peines[c]
    if p then
        p.src = src
        envoyer(src, c)
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    local c = parJoueur[src]
    if c and peines[c] then
        peines[c].src = nil
        sauvegarder(c)
    end
    parJoueur[src] = nil
    recharges[src] = nil
end)

---------------------------------------------------------------------------
-- Commandes des forces de l'ordre
---------------------------------------------------------------------------

-- Vérifications communes : qui sanctionne, qui est sanctionné, distance
local function cible(src, valeur, verifierRole)
    if src ~= 0 and not verifierRole(src) then
        notifier(src, 'Tu n\'as pas le droit de faire ça.', 'error')
        return nil
    end
    local id = tonumber(valeur)
    if not id or not joueurConnecte(id) then
        notifier(src, 'Personne avec cet ID. Tape /joueurs pour voir les ID.', 'error')
        return nil
    end
    local c = citizenid(id)
    if not c then
        notifier(src, 'Ce joueur n\'a pas encore choisi son personnage.', 'error')
        return nil
    end
    if src ~= 0 then
        local a, b = positionJoueur(src), positionJoueur(id)
        if not a or not b or #(a - b) > Config.DistanceSanction then
            notifier(src, 'La personne doit être à côté de toi.', 'error')
            return nil
        end
    end
    return id, c
end

local function motifDe(args, depuis)
    local motif = table.concat(args, ' ', depuis):gsub('[~<>]', '')
    return motif ~= '' and motif:sub(1, 200) or 'Non précisé'
end

RegisterCommand('gav', function(src, args)
    local id, c = cible(src, args[1], estPolice)
    if not id then
        return
    end
    local minutes = math.floor(tonumber(args[2]) or 0)
    if minutes < 1 or minutes > Config.GardeAVue.MaxMinutes then
        return notifier(src, ('Utilise /gav [id] [minutes 1 à %d] [motif]'):format(Config.GardeAVue.MaxMinutes), 'error')
    end
    if peines[c] then
        return notifier(src, 'Cette personne purge déjà une peine.', 'error')
    end
    local motif = motifDe(args, 3)
    peines[c] = { genre = 'gav', reste = minutes * 60, motif = motif, evade = false, src = id }
    parJoueur[id] = c
    sauvegarder(c)
    inscrireAuCasier(c, 'gav', motif, minutes, src == 0 and 'Console' or nomPerso(src))
    envoyer(id, c)
    notifier(id, ('Garde à vue : %d minute(s). Motif : %s'):format(minutes, motif), 'warning')
    notifier(src, ('%s est en garde à vue pour %d minute(s).'):format(nomPerso(id), minutes), 'success')
end, false)

RegisterCommand('prison', function(src, args)
    local id, c = cible(src, args[1], estJuge)
    if not id then
        return
    end
    local mois = math.floor(tonumber(args[2]) or 0)
    if mois < 1 or mois > Config.Prison.MaxMois then
        return notifier(src, ('Utilise /prison [id] [mois 1 à %d] [motif]'):format(Config.Prison.MaxMois), 'error')
    end
    local motif = motifDe(args, 3)
    local secondes = mois * Config.Prison.MinutesParMois * 60
    local p = peines[c]
    if p and p.genre == 'prison' then
        -- Récidive ou évadé rattrapé : la peine s'ajoute
        p.reste = p.reste + secondes
        p.evade = false
        p.motif = motif
    else
        peines[c] = { genre = 'prison', reste = secondes, motif = motif, evade = false }
        p = peines[c]
    end
    p.src = id
    parJoueur[id] = c
    sauvegarder(c)
    inscrireAuCasier(c, 'prison', motif, mois, src == 0 and 'Console' or nomPerso(src))
    envoyer(id, c)
    notifier(id, ('Condamné(e) à %d mois de prison (%s à purger). Motif : %s'):format(mois, formaterDuree(p.reste), motif), 'error')
    notifier(src, ('%s part à Bolingbroke pour %d mois.'):format(nomPerso(id), mois), 'success')
end, false)

RegisterCommand('liberer', function(src, args)
    local id, c = cible(src, args[1], estPolice)
    if not id then
        return
    end
    if not peines[c] then
        return notifier(src, 'Cette personne n\'a pas de peine en cours.', 'error')
    end
    liberer(c, 'Tu as été libéré(e) par les forces de l\'ordre.')
    notifier(src, ('%s est libre.'):format(nomPerso(id)), 'success')
end, false)

RegisterCommand('casier', function(src, args)
    if src ~= 0 and not estPolice(src) then
        return notifier(src, 'Réservé à la police en service.', 'error')
    end
    local id = tonumber(args[1])
    local c = id and joueurConnecte(id) and citizenid(id)
    if not c then
        return notifier(src, 'Utilise /casier [id] (la personne doit être connectée).', 'error')
    end
    local lignes = MySQL.query.await('SELECT * FROM vox_casier WHERE citizenid = ? ORDER BY date DESC LIMIT 10', { c }) or {}
    local texte = { ('Casier de %s : %d affaire(s) récente(s)'):format(nomPerso(id), #lignes) }
    for _, l in ipairs(lignes) do
        local duree = l.genre == 'gav' and ('GAV %d min'):format(l.duree) or ('prison %d mois'):format(l.duree)
        texte[#texte + 1] = ('%s : %s, %s (%s)'):format(os.date('%d/%m/%Y', l.date), duree, l.motif, l.agent)
    end
    if src == 0 then
        print(table.concat(texte, '\n'))
    else
        TriggerClientEvent('chat:addMessage', src, { color = { 120, 180, 255 }, multiline = true, args = { 'Casier', table.concat(texte, '\n') } })
    end
end, false)

RegisterCommand('peine', function(src)
    local c = parJoueur[src]
    local p = c and peines[c]
    if not p then
        return notifier(src, 'Tu n\'as aucune peine en cours.')
    end
    if p.evade then
        return notifier(src, 'Tu es en cavale : ta peine reprendra quand tu seras rattrapé(e).', 'warning')
    end
    notifier(src, ('Il te reste %s. Motif : %s'):format(formaterDuree(p.reste), p.motif))
end, false)

-- Outil pour corriger les positions des cellules (admins)
RegisterCommand('justice_pos', function(src)
    if src == 0 then
        return
    end
    local ped = GetPlayerPed(src)
    local p = GetEntityCoords(ped)
    local texte = ('vector4(%.2f, %.2f, %.2f, %.2f)'):format(p.x, p.y, p.z, GetEntityHeading(ped))
    print('[vox_justice] ' .. texte)
    TriggerClientEvent('chat:addMessage', src, { args = { 'Position', texte } })
end, true)

---------------------------------------------------------------------------
-- En prison : corvées et évasions
---------------------------------------------------------------------------

RegisterNetEvent('vox_justice:travail', function(index)
    local src = source
    local c = parJoueur[src]
    local p = c and peines[c]
    local lieu = type(index) == 'number' and Config.Prison.Travaux[index]
    if not p or p.genre ~= 'prison' or p.evade or not lieu then
        return
    end
    local position = positionJoueur(src)
    if not position or #(position - lieu) > 3.0 then
        return
    end
    local maintenant = os.time()
    if (recharges[src] or 0) > maintenant then
        return notifier(src, 'Souffle un peu avant la prochaine corvée.', 'error')
    end
    recharges[src] = maintenant + Config.Prison.RechargeTravail
    p.reste = math.max(10, p.reste - Config.Prison.ReductionTravail * 60)
    TriggerClientEvent('vox_justice:maj', src, p.reste, p.evade)
    notifier(src, ('Corvée faite : %d minute(s) de moins. Il te reste %s.'):format(Config.Prison.ReductionTravail, formaterDuree(p.reste)), 'success')
end)

RegisterNetEvent('vox_justice:evasion', function()
    local src = source
    local c = parJoueur[src]
    local p = c and peines[c]
    if not p or p.genre ~= 'prison' or p.evade or not Config.Prison.Evasion then
        return
    end
    local position = positionJoueur(src)
    if not position or #(position - Config.Prison.Centre) < Config.Prison.Rayon - 10.0 then
        return
    end
    p.evade = true
    sauvegarder(c)
    TriggerClientEvent('vox_justice:maj', src, p.reste, true)
    notifier(src, 'Tu t\'es évadé(e) ! La police est prévenue, ta peine reprendra si tu es rattrapé(e).', 'warning')
    local ok = GetResourceState('vox_temoins') == 'started' and pcall(function()
        exports.vox_temoins:Alerter('evasion', {
            position = position,
            zone = 'la prison de Bolingbroke',
            description = ('%s s\'est évadé(e).'):format(nomPerso(src)),
            exact = true,
            titre = 'Évasion !',
        })
    end)
    if not ok then
        for _, idTexte in ipairs(GetPlayers()) do
            local id = tonumber(idTexte)
            if estPolice(id) then
                notifier(id, ('Évasion à Bolingbroke : %s est en cavale !'):format(nomPerso(src)), 'error')
            end
        end
    end
end)

-- Descente au commissariat (vox_braquages) : les cellules sont forcées, tous les gardés à vue sortent
exports('LibererGardesAVue', function()
    local liberes = 0
    for c, p in pairs(peines) do
        if p.genre == 'gav' and p.src then
            liberer(c, 'Les portes des cellules ont été forcées : tu es libre… mais la police va te rechercher.', true)
            liberes = liberes + 1
        end
    end
    return liberes
end)

-- Pour les autres scripts : exports.vox_justice:EnPrison(source)
exports('EnPrison', function(src)
    local c = parJoueur[src]
    return c ~= nil and peines[c] ~= nil and not peines[c].evade
end)
