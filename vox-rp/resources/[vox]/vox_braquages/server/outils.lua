-- Outils partagés par tous les braquages (côté serveur)

Outils = {}

function Outils.joueur(src)
    return exports.qbx_core:GetPlayer(src)
end

function Outils.estPolice(src)
    local joueur = Outils.joueur(src)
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

function Outils.nombrePoliciers()
    local nombre = 0
    for _, idTexte in ipairs(GetPlayers()) do
        if Outils.estPolice(tonumber(idTexte)) then
            nombre = nombre + 1
        end
    end
    return nombre
end

function Outils.positionJoueur(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then
        return nil
    end
    return GetEntityCoords(ped)
end

-- Joueurs (hors policiers en service) à moins de « rayon » mètres d'un point
function Outils.joueursAutour(centre, rayon)
    local liste = {}
    for _, idTexte in ipairs(GetPlayers()) do
        local id = tonumber(idTexte)
        local position = Outils.positionJoueur(id)
        if position and #(position - centre) <= rayon and not Outils.estPolice(id) then
            liste[#liste + 1] = id
        end
    end
    return liste
end

function Outils.notifier(src, texte, genre)
    TriggerClientEvent('ox_lib:notify', src, {
        title = 'Braquage',
        description = texte,
        type = genre or 'inform',
        icon = 'gun',
        position = 'top',
    })
end

---------------------------------------------------------------------------
-- Inventaire (ox_inventory)
---------------------------------------------------------------------------

function Outils.compter(src, objet)
    local ok, nombre = pcall(function()
        return exports.ox_inventory:Search(src, 'count', objet)
    end)
    return ok and type(nombre) == 'number' and nombre or 0
end

function Outils.retirer(src, objet, quantite)
    local ok, retire = pcall(function()
        return exports.ox_inventory:RemoveItem(src, objet, quantite)
    end)
    return ok and retire and true or false
end

function Outils.peutPorter(src, objet, quantite)
    local ok, peut = pcall(function()
        return exports.ox_inventory:CanCarryItem(src, objet, quantite)
    end)
    return ok and peut and true or false
end

function Outils.donner(src, objet, quantite)
    if not Outils.peutPorter(src, objet, quantite) then
        return false
    end
    local ok, reussi = pcall(function()
        return exports.ox_inventory:AddItem(src, objet, quantite)
    end)
    return ok and reussi and true or false
end

-- Argent sale (objet), ou liquide si l'objet n'existe pas sur le serveur
function Outils.payer(src, montant)
    if not Outils.donner(src, Config.Paiement, montant) then
        local joueur = Outils.joueur(src)
        if joueur then
            joueur.Functions.AddMoney('cash', montant, 'vox_braquages')
        end
    end
end

---------------------------------------------------------------------------
-- Alarme et caméras
---------------------------------------------------------------------------

function Outils.enPanne()
    if GetResourceState('vox_events') ~= 'started' then
        return false
    end
    local ok, panne = pcall(function()
        return exports.vox_events:EnPanne()
    end)
    return ok and panne == true
end

-- Ce que montrent les caméras du commerce
function Outils.camera(description)
    if Outils.enPanne() then
        return 'Caméras coupées par la panne de courant : aucune image.'
    end
    local suspect = type(description) == 'string' and description:gsub('[~<>]', ''):sub(1, 40) or 'un individu'
    return ('Caméra : %s.'):format(suspect)
end

function Outils.alarme(position, nom, titre, description)
    exports.vox_temoins:Alerter('braquage', {
        position = position,
        zone = nom,
        description = 'Alarme déclenchée. ' .. Outils.camera(description),
        exact = true,
        titre = titre,
    })
end

---------------------------------------------------------------------------
-- Limites (gardées même si le serveur redémarre)
---------------------------------------------------------------------------

local function historique(nom)
    local brut = GetResourceKvpString('historique_' .. nom)
    local ok, liste = pcall(json.decode, brut or '[]')
    return ok and type(liste) == 'table' and liste or {}
end

-- Heures (os.time) des braquages de ce type pendant les « periode » dernières heures
function Outils.braquagesRecents(nom, periode)
    local limite = os.time() - periode * 3600
    local recents = {}
    for _, heure in ipairs(historique(nom)) do
        if heure > limite then
            recents[#recents + 1] = heure
        end
    end
    return recents
end

function Outils.enregistrer(nom, periode)
    local recents = Outils.braquagesRecents(nom, periode)
    recents[#recents + 1] = os.time()
    SetResourceKvp('historique_' .. nom, json.encode(recents))
end

-- Réputation criminelle (vox_economie), si la ressource est lancée
function Outils.reputation(src, cle, multiplicateur)
    if GetResourceState('vox_economie') == 'started' then
        pcall(function()
            exports.vox_economie:AjouterReputation(src, cle, multiplicateur)
        end)
    end
end

-- Renvoie ok, niveauRequis
function Outils.niveauOk(src, activite)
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

-- Tirage pondéré dans une liste d'éléments qui ont un champ « poids »
function Outils.tirage(liste)
    local total = 0
    for _, element in ipairs(liste) do
        total = total + (element.poids or 1)
    end
    local tirage = math.random() * total
    for _, element in ipairs(liste) do
        tirage = tirage - (element.poids or 1)
        if tirage <= 0 then
            return element
        end
    end
    return liste[#liste]
end

-- Anti-spam : une même action (cle) d'un joueur au maximum toutes les « secondes »
local demandes = {}

function Outils.tropRapide(src, cle, secondes)
    local maintenant = os.time()
    demandes[src] = demandes[src] or {}
    if (demandes[src][cle] or 0) > maintenant then
        return true
    end
    demandes[src][cle] = maintenant + secondes
    return false
end

AddEventHandler('playerDropped', function()
    demandes[source] = nil
end)
