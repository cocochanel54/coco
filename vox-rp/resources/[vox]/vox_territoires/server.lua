-- Territoires (côté serveur). L'influence vient des ventes de drogue (vox_deal).
-- Les données sont gardées même si le serveur redémarre.

local donnees = { proprietaires = {}, influence = {}, labels = {} }
-- proprietaires[zone] = nom du gang ; influence[zone][gang] = unités ; labels[gang] = nom affiché
local intrusions = {}       -- [zone] = { { heure, quantite } }
local dernieresAlertes = {} -- [zone] = heure

local function charger()
    local brut = GetResourceKvpString('territoires')
    local ok, lu = pcall(json.decode, brut or '')
    if ok and type(lu) == 'table' then
        donnees.proprietaires = lu.proprietaires or {}
        donnees.influence = lu.influence or {}
        donnees.labels = lu.labels or {}
    end
end

local function sauvegarder()
    SetResourceKvp('territoires', json.encode(donnees))
end

-- Ce que voient les joueurs : quartier -> nom du gang propriétaire
local function publier()
    local carte = {}
    for zone, gang in pairs(donnees.proprietaires) do
        carte[zone] = donnees.labels[gang] or gang
    end
    GlobalState.voxTerritoires = carte
end

local function gangDe(src)
    local joueur = exports.qbx_core:GetPlayer(src)
    local gang = joueur and joueur.PlayerData and joueur.PlayerData.gang
    if not gang or not gang.name or Config.GangsIgnores[gang.name] then
        return nil
    end
    return gang
end

local function notifier(src, texte, genre)
    TriggerClientEvent('ox_lib:notify', src, {
        title = 'Territoires',
        description = texte,
        type = genre or 'inform',
        icon = 'flag',
        position = 'top',
    })
end

local function prevenirGang(nomGang, texte, genre)
    for _, idTexte in ipairs(GetPlayers()) do
        local id = tonumber(idTexte)
        local gang = gangDe(id)
        if gang and gang.name == nomGang then
            notifier(id, texte, genre)
        end
    end
end

local function influence(zone, gang)
    return (donnees.influence[zone] or {})[gang] or 0
end

charger()
publier()

---------------------------------------------------------------------------
-- Ventes (envoyées par vox_deal, uniquement côté serveur)
---------------------------------------------------------------------------

AddEventHandler('vox_territoires:vente', function(src, zone, quantite)
    if not Config.Zones[zone] or type(quantite) ~= 'number' or quantite <= 0 then
        return
    end
    local gang = gangDe(src)
    if gang then
        donnees.influence[zone] = donnees.influence[zone] or {}
        donnees.influence[zone][gang.name] = influence(zone, gang.name) + quantite
        donnees.labels[gang.name] = gang.label or gang.name
    end

    -- Quelqu'un d'autre vend sur un territoire tenu : on compte, et on prévient le gang si c'est beaucoup
    local proprietaire = donnees.proprietaires[zone]
    if proprietaire and (not gang or gang.name ~= proprietaire) then
        local maintenant = os.time()
        local liste = intrusions[zone] or {}
        local recentes, total = {}, 0
        for _, vente in ipairs(liste) do
            if maintenant - vente.heure < Config.Alerte.Fenetre * 60 then
                recentes[#recentes + 1] = vente
                total = total + vente.quantite
            end
        end
        recentes[#recentes + 1] = { heure = maintenant, quantite = quantite }
        total = total + quantite
        intrusions[zone] = recentes
        if total >= Config.Alerte.Quantite and maintenant - (dernieresAlertes[zone] or 0) >= Config.Alerte.Recharge * 60 then
            dernieresAlertes[zone] = maintenant
            prevenirGang(proprietaire, ('Quelqu\'un deale gros sur votre territoire à %s !'):format(Config.Zones[zone]), 'warning')
        end
    end
    sauvegarder()
end)

-- Pour vox_deal : vendre sur son propre territoire rapporte plus
exports('BonusPrix', function(src, zone)
    local gang = gangDe(src)
    if gang and donnees.proprietaires[zone] == gang.name then
        return Config.BonusPrix
    end
    return 1.0
end)

exports('Proprietaire', function(zone)
    return donnees.proprietaires[zone]
end)

---------------------------------------------------------------------------
-- Revendiquer et consulter
---------------------------------------------------------------------------

RegisterNetEvent('vox_territoires:revendiquer', function(zone)
    local src = source
    local nomZone = Config.Zones[zone]
    if not nomZone then
        return notifier(src, 'Ce quartier ne peut pas être contrôlé.', 'error')
    end
    local gang = gangDe(src)
    if not gang then
        return notifier(src, 'Il faut faire partie d\'un gang.', 'error')
    end
    if Config.ChefSeulement and not gang.isboss then
        return notifier(src, 'Seul le chef du gang peut revendiquer un quartier.', 'error')
    end
    local proprietaire = donnees.proprietaires[zone]
    if proprietaire == gang.name then
        return notifier(src, ('%s est déjà à vous.'):format(nomZone))
    end
    local nous = influence(zone, gang.name)
    if nous < Config.InfluenceMin then
        return notifier(src, ('Pas assez d\'influence à %s : %d / %d unités vendues.'):format(nomZone, math.floor(nous), Config.InfluenceMin), 'error')
    end
    if proprietaire and nous <= influence(zone, proprietaire) then
        return notifier(src, ('%s tiennent encore %s : vendez plus qu\'eux pour le prendre.'):format(donnees.labels[proprietaire] or proprietaire, nomZone), 'error')
    end

    donnees.proprietaires[zone] = gang.name
    donnees.labels[gang.name] = gang.label or gang.name
    sauvegarder()
    publier()
    prevenirGang(gang.name, ('%s est maintenant votre territoire !'):format(nomZone), 'success')
    if proprietaire then
        prevenirGang(proprietaire, ('Vous avez perdu %s, repris par %s.'):format(nomZone, gang.label or gang.name), 'error')
    end
    print(('[vox_territoires] %s revendiqué par %s'):format(nomZone, gang.name))
end)

RegisterNetEvent('vox_territoires:infos', function(zone)
    local src = source
    local nomZone = Config.Zones[zone]
    if not nomZone then
        return notifier(src, 'Ce quartier ne peut pas être contrôlé.')
    end
    local proprietaire = donnees.proprietaires[zone]
    local texte = proprietaire and ('%s est tenu par %s.'):format(nomZone, donnees.labels[proprietaire] or proprietaire)
        or ('%s n\'appartient à personne.'):format(nomZone)
    local gang = gangDe(src)
    if gang then
        texte = texte .. (' Votre influence : %d'):format(math.floor(influence(zone, gang.name)))
        if proprietaire and proprietaire ~= gang.name then
            texte = texte .. (' (eux : %d)'):format(math.floor(influence(zone, proprietaire)))
        end
        texte = texte .. '.'
    end
    notifier(src, texte)
end)

RegisterCommand('territoires', function(src)
    local lignes = {}
    for zone, gang in pairs(donnees.proprietaires) do
        lignes[#lignes + 1] = ('%s : %s'):format(Config.Zones[zone] or zone, donnees.labels[gang] or gang)
    end
    table.sort(lignes)
    local texte = #lignes > 0 and table.concat(lignes, '\n') or 'Aucun quartier n\'est contrôlé pour l\'instant.'
    if src == 0 then
        print(texte)
    else
        TriggerClientEvent('chat:addMessage', src, { color = { 200, 120, 255 }, multiline = true, args = { 'Territoires', texte } })
    end
end, false)

-- Commande admin : remettre un quartier à zéro
RegisterCommand('territoire_reset', function(src, args)
    local zone = args[1] and args[1]:upper()
    if not Config.Zones[zone] then
        return
    end
    donnees.proprietaires[zone] = nil
    donnees.influence[zone] = nil
    sauvegarder()
    publier()
end, true)

---------------------------------------------------------------------------
-- L'influence baisse un peu chaque heure
---------------------------------------------------------------------------

CreateThread(function()
    local facteur = Config.Declin ^ (1 / 24)
    while true do
        Wait(3600000)
        for zone, gangs in pairs(donnees.influence) do
            for gang, valeur in pairs(gangs) do
                local nouvelle = valeur * facteur
                gangs[gang] = nouvelle >= 0.5 and nouvelle or nil
            end
            if next(gangs) == nil then
                donnees.influence[zone] = nil
            end
        end
        sauvegarder()
    end
end)
