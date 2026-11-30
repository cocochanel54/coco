-- Labos cachés (côté serveur) : accès, cuissons, risques, alertes

local cuissons = {}  -- [index du labo] = { src, debut, erreurs }
local recharges = {} -- [index du labo] = heure avant de pouvoir recuisiner (après une explosion)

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

local function positionJoueur(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then
        return nil
    end
    return GetEntityCoords(ped)
end

local function notifier(src, texte, genre)
    TriggerClientEvent('ox_lib:notify', src, {
        title = 'Labo',
        description = texte,
        type = genre or 'inform',
        icon = 'flask',
        position = 'top',
    })
end

local function compter(src, objet)
    local ok, nombre = pcall(function()
        return exports.ox_inventory:Search(src, 'count', objet)
    end)
    return ok and type(nombre) == 'number' and nombre or 0
end

local function retirer(src, objet, quantite)
    local ok, retire = pcall(function()
        return exports.ox_inventory:RemoveItem(src, objet, quantite)
    end)
    return ok and retire and true or false
end

local function donner(src, objet, quantite)
    local ok, reussi = pcall(function()
        if not exports.ox_inventory:CanCarryItem(src, objet, quantite) then
            return false
        end
        return exports.ox_inventory:AddItem(src, objet, quantite)
    end)
    return ok and reussi and true or false
end

-- Réputation criminelle (vox_economie), si la ressource est lancée
local function reputation(src, cle, multiplicateur)
    if GetResourceState('vox_economie') == 'started' then
        pcall(function()
            exports.vox_economie:AjouterReputation(src, cle, multiplicateur)
        end)
    end
end

local function niveauOk(src, activite)
    if GetResourceState('vox_economie') ~= 'started' then
        return true
    end
    local ok, suffisant, requis = pcall(function()
        return exports.vox_economie:NiveauSuffisant(src, activite)
    end)
    if not ok then
        return true
    end
    return suffisant, requis
end

local function alerterPolice(labo, titre, description)
    if GetResourceState('vox_temoins') ~= 'started' then
        return
    end
    pcall(function()
        exports.vox_temoins:Alerter('labo', {
            position = labo.Entree.xyz,
            zone = 'un bâtiment du quartier',
            description = description,
            titre = titre,
        })
    end)
end

-- Joueurs à l'intérieur d'un labo
local function joueursDedans(labo)
    local liste = {}
    for _, idTexte in ipairs(GetPlayers()) do
        local id = tonumber(idTexte)
        local position = positionJoueur(id)
        if position and #(position - labo.Interieur.xyz) < 40.0 then
            liste[#liste + 1] = id
        end
    end
    return liste
end

---------------------------------------------------------------------------
-- Entrer
---------------------------------------------------------------------------

lib.callback.register('vox_labos:entrer', function(src, index)
    local labo = type(index) == 'number' and Config.Labos[index]
    local position = positionJoueur(src)
    if not labo or not position or #(position - labo.Entree.xyz) > 4.0 then
        return false
    end
    if estPolice(src) then
        for _, id in ipairs(joueursDedans(labo)) do
            notifier(id, 'La police débarque dans le labo !', 'error')
        end
        return true, 'Perquisition : tu entres dans ' .. labo.Nom .. '.'
    end
    if labo.Groupe then
        local joueur = joueurQbox(src)
        local data = joueur and joueur.PlayerData or {}
        if not ((data.gang and data.gang.name == labo.Groupe) or (data.job and data.job.name == labo.Groupe)) then
            return false, 'La porte ne s\'ouvre que pour ceux qui ont leur place ici.'
        end
        return true
    end
    if compter(src, labo.Cle) < 1 then
        return false, 'La porte est verrouillée. Il te faut la clé.'
    end
    return true
end)

---------------------------------------------------------------------------
-- Synthèse
---------------------------------------------------------------------------

local function laboDeSynthese(src, index)
    local labo = type(index) == 'number' and Config.Labos[index]
    local position = positionJoueur(src)
    if not labo or labo.Type ~= 'synthese' or not position or #(position - labo.Poste) > 3.0 then
        return nil
    end
    return labo
end

lib.callback.register('vox_labos:commencer', function(src, index)
    local labo = laboDeSynthese(src, index)
    if not labo then
        return false, 'Il faut être à la table de synthèse.'
    end
    local suffisant, requis = niveauOk(src, 'labo')
    if not suffisant then
        return false, ('Tu ne sais pas encore t\'y prendre (niveau %d requis, /reputation).'):format(requis or 0)
    end
    local maintenant = os.time()
    local cuisson = cuissons[index]
    if cuisson and maintenant - cuisson.debut < Config.Synthese.DureeMax * 60 then
        return false, 'Une cuisson est déjà en cours ici.'
    end
    if (recharges[index] or 0) > maintenant then
        return false, ('Le labo est encore sens dessus dessous après l\'explosion (%d min).'):format(math.ceil((recharges[index] - maintenant) / 60))
    end
    for _, ingredient in ipairs(Config.Synthese.Ingredients) do
        if compter(src, ingredient.Objet) < ingredient.Quantite then
            return false, ('Il te manque : %d x %s.'):format(ingredient.Quantite, ingredient.Label)
        end
    end
    for _, ingredient in ipairs(Config.Synthese.Ingredients) do
        if not retirer(src, ingredient.Objet, ingredient.Quantite) then
            return false, 'Il te manque des produits.'
        end
    end
    cuissons[index] = { src = src, debut = maintenant, erreurs = 0 }

    -- L'odeur peut attirer l'attention des voisins
    if math.random(100) <= Config.Synthese.ChanceOdeur then
        SetTimeout(math.random(30, 90) * 1000, function()
            alerterPolice(labo, 'Odeur chimique suspecte', 'Des voisins signalent une forte odeur chimique qui sort d\'un bâtiment.')
        end)
    end
    return true, {
        melange = Config.Synthese.Melange,
        chauffe = Config.Synthese.Chauffe,
        refroidissement = Config.Synthese.Refroidissement,
    }
end)

RegisterNetEvent('vox_labos:erreur', function(index, etape)
    local src = source
    local cuisson = cuissons[index]
    local labo = laboDeSynthese(src, index)
    if not cuisson or cuisson.src ~= src or not labo then
        return
    end
    cuisson.erreurs = cuisson.erreurs + 1
    if etape ~= 'chauffe' then
        return
    end
    local tirage = math.random(100)
    if tirage <= Config.Synthese.ChanceExplosion then
        cuissons[index] = nil
        recharges[index] = os.time() + Config.Synthese.RechargeApresExplosion * 60
        TriggerClientEvent('vox_labos:explosion', src)
        alerterPolice(labo, 'Explosion signalée', 'Une explosion a été entendue dans un bâtiment, de la fumée s\'en échappe.')
    elseif tirage <= Config.Synthese.ChanceExplosion + Config.Synthese.ChanceFumees then
        TriggerClientEvent('vox_labos:fumees', src)
    end
end)

RegisterNetEvent('vox_labos:terminer', function(index)
    local src = source
    local cuisson = cuissons[index]
    local labo = laboDeSynthese(src, index)
    if not cuisson or cuisson.src ~= src or not labo then
        return
    end
    local duree = os.time() - cuisson.debut
    -- Impossible d'aller plus vite que le refroidissement
    if duree < Config.Synthese.Refroidissement then
        return
    end
    cuissons[index] = nil
    if duree > Config.Synthese.DureeMax * 60 then
        return notifier(src, 'Trop tard : le mélange a tourné, tout est perdu.', 'error')
    end
    local qualite = math.max(10, 100 - cuisson.erreurs * Config.Synthese.PerteParErreur)
    local quantite = math.max(1, math.floor(Config.Synthese.QuantiteMax * qualite / 100))
    if not donner(src, Config.Synthese.Produit, quantite) then
        return notifier(src, 'Tu n\'as pas la place de tout emporter : la production est perdue.', 'error')
    end
    notifier(src, ('Cuisson terminée : %d x %s (qualité %d %%).'):format(quantite, Config.Synthese.Produit, qualite), 'success')
    reputation(src, 'synthese')
end)

AddEventHandler('playerDropped', function()
    local src = source
    for index, cuisson in pairs(cuissons) do
        if cuisson.src == src then
            cuissons[index] = nil
        end
    end
end)

-- Outil pour placer les entrées (admins)
RegisterCommand('labo_pos', function(src)
    if src == 0 then
        return
    end
    local ped = GetPlayerPed(src)
    local p = GetEntityCoords(ped)
    local texte = ('vector4(%.2f, %.2f, %.2f, %.2f)'):format(p.x, p.y, p.z, GetEntityHeading(ped))
    print('[vox_labos] ' .. texte)
    TriggerClientEvent('chat:addMessage', src, { args = { 'Position', texte } })
end, true)
