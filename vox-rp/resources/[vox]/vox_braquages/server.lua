-- Braquages (côté serveur) : vérifie les règles, déclenche l'alarme, paie le butin

local enCours = {}    -- [index du magasin] = braquage en cours
local recharges = {}  -- [index du magasin] = heure avant laquelle il est vide
local demandes = {}   -- [joueur] = heure de la dernière demande (anti-spam)

---------------------------------------------------------------------------
-- Outils
---------------------------------------------------------------------------

local function joueurQbox(src)
    return exports.qbx_core:GetPlayer(src)
end

local function estPolice(src)
    local joueur = joueurQbox(src)
    local job = joueur and joueur.PlayerData and joueur.PlayerData.job
    if not job or not job.onduty then
        return false
    end
    for _, t in ipairs(Config.Police.types) do
        if job.type == t then
            return true
        end
    end
    for _, n in ipairs(Config.Police.noms) do
        if job.name == n then
            return true
        end
    end
    return false
end

local function nombrePoliciers()
    local nombre = 0
    for _, idTexte in ipairs(GetPlayers()) do
        if estPolice(tonumber(idTexte)) then
            nombre = nombre + 1
        end
    end
    return nombre
end

local function positionJoueur(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then
        return nil
    end
    return GetEntityCoords(ped)
end

local function notifier(src, texte, genre)
    TriggerClientEvent('ox_lib:notify', src, {
        title = 'Braquage',
        description = texte,
        type = genre or 'inform',
        icon = 'gun',
        position = 'top',
    })
end

local function payer(src, montant)
    local ok, paye = pcall(function()
        if not exports.ox_inventory:CanCarryItem(src, Config.Paiement, montant) then
            return false
        end
        return exports.ox_inventory:AddItem(src, Config.Paiement, montant)
    end)
    if not (ok and paye) then
        local joueur = joueurQbox(src)
        if joueur then
            joueur.Functions.AddMoney('cash', montant, 'vox_braquages')
        end
    end
end

local function enPanne()
    if GetResourceState('vox_events') ~= 'started' then
        return false
    end
    local ok, panne = pcall(function()
        return exports.vox_events:EnPanne()
    end)
    return ok and panne == true
end

---------------------------------------------------------------------------
-- Limites (gardées même si le serveur redémarre)
---------------------------------------------------------------------------

local function historique(nomType)
    local brut = GetResourceKvpString('historique_' .. nomType)
    local ok, liste = pcall(json.decode, brut or '[]')
    return ok and type(liste) == 'table' and liste or {}
end

local function braquagesRecents(nomType)
    local limite = os.time() - Config.Types[nomType].Periode * 3600
    local recents = {}
    for _, heure in ipairs(historique(nomType)) do
        if heure > limite then
            recents[#recents + 1] = heure
        end
    end
    return recents
end

local function enregistrer(nomType)
    local recents = braquagesRecents(nomType)
    recents[#recents + 1] = os.time()
    SetResourceKvp('historique_' .. nomType, json.encode(recents))
end

---------------------------------------------------------------------------
-- Déroulement
---------------------------------------------------------------------------

local function diffuser(index, etat, duree)
    TriggerClientEvent('vox_braquages:etat', -1, index, etat, duree)
end

local function terminer(index, reussi)
    local braquage = enCours[index]
    if not braquage then
        return
    end
    enCours[index] = nil
    local magasin = Config.Magasins[index]
    local regle = Config.Types[magasin.Type]
    if reussi then
        local montant = math.random(regle.Butin[1], regle.Butin[2])
        payer(braquage.src, montant)
        notifier(braquage.src, ('Le commerçant t\'a donné la caisse : %d $ d\'argent sale. File !'):format(montant), 'success')
    end
    diffuser(index, reussi and 'termine' or 'echoue')
end

-- Le braqueur doit rester sur place jusqu'à la fin
local function surveiller(index, braquage)
    CreateThread(function()
        local magasin = Config.Magasins[index]
        while enCours[index] == braquage do
            local position = positionJoueur(braquage.src)
            if not position or #(position - magasin.Coords.xyz) > Config.RayonMax then
                notifier(braquage.src, 'Tu es parti trop tôt : le commerçant a gardé l\'argent.', 'error')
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
    if not magasin then
        return
    end
    local maintenant = os.time()
    if (demandes[src] or 0) > maintenant then
        return
    end
    demandes[src] = maintenant + 3

    local regle = Config.Types[magasin.Type]
    local position = positionJoueur(src)
    if not regle or not position or #(position - magasin.Coords.xyz) > 10.0 then
        return
    end
    if enCours[index] then
        return
    end
    if (recharges[index] or 0) > maintenant then
        return notifier(src, 'La caisse est vide, ce magasin vient déjà d\'être braqué.', 'error')
    end
    if nombrePoliciers() < regle.MinPolice then
        return notifier(src, ('Il faut au moins %d policiers en service pour braquer une %s.'):format(regle.MinPolice, regle.Label), 'error')
    end
    if #braquagesRecents(magasin.Type) >= regle.Limite then
        return notifier(src, ('Trop de braquages de %s ces dernières %d heures : la ville est sur ses gardes.'):format(regle.Label, regle.Periode), 'error')
    end

    -- C'est parti
    enregistrer(magasin.Type)
    recharges[index] = maintenant + regle.RechargeMagasin * 60
    local braquage = { src = src, fin = maintenant + regle.Duree }
    enCours[index] = braquage
    diffuser(index, 'en_cours', regle.Duree)
    notifier(src, ('Le commerçant vide la caisse… reste dans le magasin %d secondes.'):format(regle.Duree), 'warning')

    -- Alarme : la police est prévenue tout de suite, au bon endroit
    local camera
    if enPanne() then
        camera = 'Caméras coupées par la panne de courant : aucune image.'
    else
        local suspect = type(description) == 'string' and description:gsub('[~<>]', ''):sub(1, 40) or 'un individu'
        camera = ('Caméra : %s.'):format(suspect)
    end
    exports.vox_temoins:Alerter('braquage', {
        position = magasin.Coords.xyz,
        zone = magasin.Nom,
        description = 'Alarme déclenchée. ' .. camera,
        exact = true,
        titre = 'Alarme : braquage en cours',
    })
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

AddEventHandler('playerDropped', function()
    demandes[source] = nil
end)

-- Outil pour corriger les positions des commerçants (admins)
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
