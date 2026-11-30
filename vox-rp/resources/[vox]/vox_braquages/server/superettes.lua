-- Supérettes (côté serveur) : vérifie les règles, déclenche l'alarme, paie le butin

local enCours = {}   -- [index du magasin] = braquage en cours
local recharges = {} -- [index du magasin] = heure avant laquelle il est vide

local function diffuser(index, etat, duree)
    TriggerClientEvent('vox_braquages:etat', -1, index, etat, duree)
end

local function terminer(index, reussi)
    local braquage = enCours[index]
    if not braquage then
        return
    end
    enCours[index] = nil
    local regle = Config.Types[Config.Magasins[index].Type]
    if reussi then
        local montant = math.random(regle.Butin[1], regle.Butin[2])
        Outils.payer(braquage.src, montant)
        Outils.notifier(braquage.src, ('Le commerçant t\'a donné la caisse : %d $ d\'argent sale. File !'):format(montant), 'success')
        Outils.reputation(braquage.src, 'superette')
    end
    diffuser(index, reussi and 'termine' or 'echoue')
end

-- Le braqueur doit rester sur place jusqu'à la fin
local function surveiller(index, braquage)
    CreateThread(function()
        local magasin = Config.Magasins[index]
        while enCours[index] == braquage do
            local position = Outils.positionJoueur(braquage.src)
            if not position or #(position - magasin.Coords.xyz) > Config.RayonMax then
                Outils.notifier(braquage.src, 'Tu es parti trop tôt : le commerçant a gardé l\'argent.', 'error')
                terminer(index, false)
                return
            end
            if os.time() >= braquage.fin then
                terminer(index, true)
                return
            end
            Wait(1000)
        end
    end)
end

RegisterNetEvent('vox_braquages:commencer', function(index, description)
    local src = source
    local magasin = type(index) == 'number' and Config.Magasins[index]
    if not magasin or Outils.tropRapide(src, 'superette', 3) then
        return
    end
    local regle = Config.Types[magasin.Type]
    local position = Outils.positionJoueur(src)
    if not regle or not position or #(position - magasin.Coords.xyz) > 10.0 or enCours[index] then
        return
    end
    local maintenant = os.time()
    if (recharges[index] or 0) > maintenant then
        return Outils.notifier(src, 'La caisse est vide, ce magasin vient déjà d\'être braqué.', 'error')
    end
    if Outils.nombrePoliciers() < regle.MinPolice then
        return Outils.notifier(src, ('Il faut au moins %d policiers en service pour braquer une %s.'):format(regle.MinPolice, regle.Label), 'error')
    end
    if #Outils.braquagesRecents(magasin.Type, regle.Periode) >= regle.Limite then
        return Outils.notifier(src, ('Trop de braquages de %s ces dernières %d heures : la ville est sur ses gardes.'):format(regle.Label, regle.Periode), 'error')
    end

    -- C'est parti
    Outils.enregistrer(magasin.Type, regle.Periode)
    recharges[index] = maintenant + regle.RechargeMagasin * 60
    local braquage = { src = src, fin = maintenant + regle.Duree }
    enCours[index] = braquage
    diffuser(index, 'en_cours', regle.Duree)
    Outils.notifier(src, ('Le commerçant vide la caisse… reste dans le magasin %d secondes.'):format(regle.Duree), 'warning')

    -- Alarme : la police est prévenue tout de suite, au bon endroit
    Outils.alarme(magasin.Coords.xyz, magasin.Nom, 'Alarme : braquage en cours', description)
    print(('[vox_braquages] Braquage de %s par %s'):format(magasin.Nom, GetPlayerName(src)))
    surveiller(index, braquage)
end)

-- Un joueur qui arrive reçoit les braquages en cours
RegisterNetEvent('vox_braquages:demanderEtat', function()
    local src = source
    local maintenant = os.time()
    for index, braquage in pairs(enCours) do
        TriggerClientEvent('vox_braquages:etat', src, index, 'en_cours', math.max(0, braquage.fin - maintenant))
    end
end)

-- Outil pour corriger les positions (admins) : affiche la position et l'orientation actuelles
RegisterCommand('braquage_pos', function(src)
    if src == 0 then
        return
    end
    local ped = GetPlayerPed(src)
    local p = GetEntityCoords(ped)
    local texte = ('vector4(%.2f, %.2f, %.2f, %.2f)'):format(p.x, p.y, p.z, GetEntityHeading(ped))
    print('[vox_braquages] ' .. texte)
    TriggerClientEvent('chat:addMessage', src, { args = { 'Position', texte } })
end, true)
