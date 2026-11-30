-- Gros braquages (bijouterie, banques) : repérage, équipe, piratage, thermite, pillage.
-- L'alarme prévient la police dès le lancement.

local actifs = {} -- ['type:lieu'] = braquage en cours

local function cle(nomType, lieu)
    return nomType .. ':' .. lieu
end

local function diffuser(nomType, lieu, braquage)
    local donnees = nil
    if braquage then
        donnees = { etat = braquage.etat, butins = braquage.butins, cellules = braquage.cellulesForcees }
        if braquage.etat == 'thermite' then
            donnees.resteThermite = math.max(0, braquage.finThermite - os.time())
        end
    end
    TriggerClientEvent('vox_braquages:gros', -1, nomType, lieu, donnees)
end

local function prevenirEquipe(place, texte, genre)
    for _, id in ipairs(Outils.joueursAutour(place.Centre, place.Rayon + 15.0)) do
        Outils.notifier(id, texte, genre)
    end
end

local function terminer(nomType, lieu, raison)
    local k = cle(nomType, lieu)
    if not actifs[k] then
        return
    end
    actifs[k] = nil
    local place = Config.GrosBraquages[nomType].Lieux[lieu]
    if raison == 'temps' then
        prevenirEquipe(place, 'Trop tard : les renforts bouclent le quartier, le braquage est fini.', 'error')
    elseif raison == 'fini' then
        -- Chaque braqueur présent gagne en réputation
        for _, id in ipairs(Outils.joueursAutour(place.Centre, place.Rayon + 15.0)) do
            Outils.reputation(id, nomType)
        end
    end
    diffuser(nomType, lieu, nil)
    print(('[vox_braquages] Fin du braquage de %s (%s)'):format(place.Nom, raison))
end

-- Vérifie qu'un joueur peut agir sur ce braquage (bon état, assez près)
local function braquageValide(src, nomType, lieu, etat, distanceMax)
    local regle = Config.GrosBraquages[nomType]
    local place = regle and type(lieu) == 'number' and regle.Lieux[lieu]
    if not place then
        return nil
    end
    local braquage = actifs[cle(nomType, lieu)]
    if not braquage or braquage.etat ~= etat then
        return nil
    end
    local position = Outils.positionJoueur(src)
    if not position or #(position - place.Centre) > (distanceMax or place.Rayon) then
        return nil
    end
    return braquage, regle, place
end

RegisterNetEvent('vox_braquages:gros:lancer', function(nomType, lieu, description)
    local src = source
    local regle = Config.GrosBraquages[nomType]
    local place = regle and type(lieu) == 'number' and regle.Lieux[lieu]
    if not place or Outils.tropRapide(src, 'lancer', 3) then
        return
    end
    local position = Outils.positionJoueur(src)
    if not position or #(position - place.Centre) > place.Rayon then
        return
    end
    for k in pairs(actifs) do
        if k:sub(1, #nomType + 1) == nomType .. ':' then
            return Outils.notifier(src, 'Un braquage de ce genre est déjà en cours en ville.', 'error')
        end
    end
    local niveauSuffisant, niveauRequis = Outils.niveauOk(src, nomType)
    if not niveauSuffisant then
        return Outils.notifier(src, ('Tu n\'as pas encore la réputation pour ça (niveau %d requis, /reputation).'):format(niveauRequis or 0), 'error')
    end
    if Outils.nombrePoliciers() < regle.MinPolice then
        return Outils.notifier(src, ('Il faut au moins %d policiers en service pour braquer %s.'):format(regle.MinPolice, regle.Label), 'error')
    end
    if #Outils.braquagesRecents(nomType, regle.Periode) >= regle.Limite then
        return Outils.notifier(src, ('%s a déjà été braquée récemment : la sécurité est renforcée, revenez plus tard.'):format(regle.Label:gsub('^%l', string.upper)), 'error')
    end
    local equipe = #Outils.joueursAutour(place.Centre, place.Rayon + 15.0)
    if equipe < regle.Equipe then
        return Outils.notifier(src, ('Il vous faut une équipe d\'au moins %d braqueurs sur place (vous êtes %d).'):format(regle.Equipe, equipe), 'error')
    end
    if not Outils.retirer(src, regle.Reperage, 1) then
        return Outils.notifier(src, 'Sans repérage, vous foncez droit dans le mur. Il te faut les infos de l\'indic.', 'error')
    end

    Outils.enregistrer(nomType, regle.Periode)
    local braquage = { etat = 'piratage', butins = regle.Butins, recharges = {} }
    local k = cle(nomType, lieu)
    actifs[k] = braquage
    diffuser(nomType, lieu, braquage)
    prevenirEquipe(place, 'C\'est parti ! Coupez la sécurité avec la carte d\'accès. L\'alarme a sonné, les flics arrivent.', 'warning')
    Outils.alarme(place.Centre, place.Nom, ('Alarme : braquage de %s'):format(regle.Label), description)
    if regle.PrevenirStaff then
        for _, idTexte in ipairs(GetPlayers()) do
            local id = tonumber(idTexte)
            if IsPlayerAceAllowed(id, 'command') then
                Outils.notifier(id, ('[Staff] %s : lancé par %s avec %d braqueurs. Surveillez que ça reste RP.'):format(regle.Label, GetPlayerName(src), equipe), 'warning')
            end
        end
    end
    print(('[vox_braquages] Braquage de %s lancé par %s (%d braqueurs)'):format(place.Nom, GetPlayerName(src), equipe))

    SetTimeout(regle.DureeMax * 60000, function()
        if actifs[k] == braquage then
            terminer(nomType, lieu, 'temps')
        end
    end)
end)

-- Piratage en deux temps : on prend la carte, puis le joueur fait le mini-jeu
lib.callback.register('vox_braquages:gros:debutPiratage', function(src, nomType, lieu)
    local braquage, regle = braquageValide(src, nomType, lieu, 'piratage')
    if not braquage then
        return false, 'Rien à pirater ici.'
    end
    if braquage.pirate and braquage.pirate.fin > os.time() then
        return false, 'Quelqu\'un est déjà en train de pirater.'
    end
    if not Outils.retirer(src, regle.Piratage.Objet, 1) then
        return false, 'Il te faut une carte d\'accès.'
    end
    braquage.pirate = { src = src, fin = os.time() + 60 }
    return true, regle.Piratage.Difficulte
end)

RegisterNetEvent('vox_braquages:gros:finPiratage', function(nomType, lieu, reussi)
    local src = source
    local braquage, regle, place = braquageValide(src, nomType, lieu, 'piratage')
    if not braquage or not braquage.pirate or braquage.pirate.src ~= src then
        return
    end
    braquage.pirate = nil
    if reussi ~= true then
        return Outils.notifier(src, 'Piratage raté : la carte est grillée. Il en faut une autre.', 'error')
    end
    braquage.etat = regle.Porte and 'porte' or 'ouvert'
    diffuser(nomType, lieu, braquage)
    prevenirEquipe(place, regle.Porte
        and 'Sécurité coupée ! Posez la thermite sur la porte du coffre.'
        or 'Sécurité coupée ! Les vitrines sont à vous, faites vite.', 'success')
end)

RegisterNetEvent('vox_braquages:gros:thermite', function(nomType, lieu)
    local src = source
    local braquage, regle, place = braquageValide(src, nomType, lieu, 'porte', 3.0)
    if not braquage or not regle.Porte then
        return
    end
    if not Outils.retirer(src, regle.Porte.Objet, 1) then
        return Outils.notifier(src, 'Il te faut de la thermite.', 'error')
    end
    braquage.etat = 'thermite'
    braquage.finThermite = os.time() + regle.Porte.Delai
    diffuser(nomType, lieu, braquage)
    prevenirEquipe(place, ('Thermite posée ! La porte cède dans %d secondes.'):format(regle.Porte.Delai), 'warning')
    local k = cle(nomType, lieu)
    SetTimeout(regle.Porte.Delai * 1000, function()
        if actifs[k] == braquage then
            braquage.etat = 'ouvert'
            diffuser(nomType, lieu, braquage)
            prevenirEquipe(place, ('Le coffre est ouvert ! %s.'):format(regle.TexteButin), 'success')
        end
    end)
end)

RegisterNetEvent('vox_braquages:gros:piller', function(nomType, lieu)
    local src = source
    local braquage, regle, place = braquageValide(src, nomType, lieu, 'ouvert')
    if not braquage or braquage.butins <= 0 then
        return
    end
    -- Impossible d'aller plus vite que l'animation
    local maintenant = os.time()
    if (braquage.recharges[src] or 0) > maintenant then
        return
    end
    if regle.Outil and Outils.compter(src, regle.Outil) < 1 then
        return Outils.notifier(src, 'Il te faut une perceuse.', 'error')
    end
    braquage.recharges[src] = maintenant + regle.DureeButin - 1
    braquage.butins = braquage.butins - 1
    if regle.TableButin then
        -- Salle des saisies : on prend ce qui s'y trouve
        local saisie = Outils.tirage(regle.TableButin)
        local quantite = saisie.quantite or 1
        if type(quantite) == 'table' then
            quantite = math.random(quantite[1], quantite[2])
        end
        if Outils.donner(src, saisie.objet, quantite) then
            Outils.notifier(src, ('Saisie récupérée : %d x %s.'):format(quantite, saisie.objet), 'success')
        else
            Outils.notifier(src, 'Tu n\'as pas la place de porter ça : tu le laisses.', 'error')
        end
    else
        local montant = math.random(regle.ArgentButin[1], regle.ArgentButin[2])
        Outils.payer(src, montant)
        Outils.notifier(src, ('+%d $ d\'argent sale.'):format(montant), 'success')
    end
    diffuser(nomType, lieu, braquage)
    if braquage.butins <= 0 then
        prevenirEquipe(place, 'Tout est vidé ! Filez avant que la police boucle le secteur.', 'success')
        terminer(nomType, lieu, 'fini')
    end
end)

-- Descente au commissariat : forcer les cellules libère les gardés à vue (vox_justice)
RegisterNetEvent('vox_braquages:gros:cellules', function(nomType, lieu)
    local src = source
    local braquage, regle, place = braquageValide(src, nomType, lieu, 'ouvert')
    local position = Outils.positionJoueur(src)
    if not braquage or not regle.Cellules or braquage.cellulesForcees or not position or #(position - regle.Cellules) > 4.0 then
        return
    end
    braquage.cellulesForcees = true
    local liberes = 0
    if GetResourceState('vox_justice') == 'started' then
        local ok, nombre = pcall(function()
            return exports.vox_justice:LibererGardesAVue()
        end)
        liberes = ok and nombre or 0
    end
    diffuser(nomType, lieu, braquage)
    prevenirEquipe(place, liberes > 0 and ('Cellules forcées : %d gardé(s) à vue libéré(s) !'):format(liberes)
        or 'Cellules forcées… mais personne n\'était en garde à vue.', 'success')
end)

-- Un joueur qui arrive reçoit les braquages en cours
RegisterNetEvent('vox_braquages:demanderEtat', function()
    local src = source
    for k, braquage in pairs(actifs) do
        local nomType, lieu = k:match('^(.-):(%d+)$')
        TriggerClientEvent('vox_braquages:gros', src, nomType, tonumber(lieu), {
            etat = braquage.etat,
            butins = braquage.butins,
            resteThermite = braquage.etat == 'thermite' and math.max(0, braquage.finThermite - os.time()) or nil,
        })
    end
end)
