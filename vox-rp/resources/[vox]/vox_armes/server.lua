-- Trafic d'armes (côté serveur) : commandes, livraisons, assemblage

local livraisons = {}   -- [id] = { src, gang, commande, etat, point, approx, position }
local compteur = 0
local recharges = {}    -- [joueur] = heure avant la prochaine commande
local assemblages = {}  -- [joueur] = { recette, debut }

---------------------------------------------------------------------------
-- Outils
---------------------------------------------------------------------------

local function joueurQbox(src)
    return exports.qbx_core:GetPlayer(src)
end

local function gangDe(src)
    local joueur = joueurQbox(src)
    local gang = joueur and joueur.PlayerData and joueur.PlayerData.gang
    if not gang or not gang.name or Config.GangsIgnores[gang.name] then
        return nil
    end
    return gang.name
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
        title = 'Fournisseur',
        description = texte,
        type = genre or 'inform',
        icon = 'gun',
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

local function donner(src, objet, quantite, metadonnees)
    local ok, reussi = pcall(function()
        if not exports.ox_inventory:CanCarryItem(src, objet, quantite) then
            return false
        end
        return exports.ox_inventory:AddItem(src, objet, quantite, metadonnees)
    end)
    return ok and reussi and true or false
end

-- Le commanditaire et les membres de son gang connectés
local function destinataires(livraison)
    local liste = {}
    for _, idTexte in ipairs(GetPlayers()) do
        local id = tonumber(idTexte)
        if id == livraison.src or (livraison.gang and gangDe(id) == livraison.gang) then
            liste[#liste + 1] = id
        end
    end
    return liste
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

local function terminer(id)
    livraisons[id] = nil
    TriggerClientEvent('vox_armes:fin', -1, id)
end

---------------------------------------------------------------------------
-- Commandes
---------------------------------------------------------------------------

lib.callback.register('vox_armes:catalogue', function(src)
    if Config.GangObligatoire and not gangDe(src) then
        return false, '« Je ne travaille qu\'avec les groupes sérieux. Reviens quand t\'auras une équipe. »'
    end
    local suffisant, requis = niveauOk(src, 'armes')
    if not suffisant then
        return false, ('« Je te connais pas. Fais-toi un nom d\'abord. » (niveau %d requis, /reputation)'):format(requis or 0)
    end
    local reste = math.max(0, (recharges[src] or 0) - os.time())
    return true, { commandes = Config.Commandes, attente = reste }
end)

local function deposer(id)
    local livraison = livraisons[id]
    if not livraison then
        return
    end
    local point = Config.PointsLivraison[math.random(#Config.PointsLivraison)]
    local angle = math.random() * 2 * math.pi
    local ecart = math.random() * 40.0
    livraison.etat = 'prete'
    livraison.point = point
    livraison.approx = vector3(point.coords.x + math.cos(angle) * ecart, point.coords.y + math.sin(angle) * ecart, point.coords.z)

    for _, destinataire in ipairs(destinataires(livraison)) do
        TriggerClientEvent('vox_armes:livraison', destinataire, { id = id, lieu = point.nom, approx = livraison.approx, minutes = Config.DureeLivraison })
        notifier(destinataire, ('La caisse est déposée près de %s. Vous avez %d minutes.'):format(point.nom, Config.DureeLivraison), 'success')
    end

    -- Un indic peut avoir prévenu la police
    if math.random(100) <= Config.ChanceTuyauPolice and GetResourceState('vox_temoins') == 'started' then
        pcall(function()
            exports.vox_temoins:Alerter('armes', {
                position = livraison.approx,
                zone = point.nom,
                description = 'Un informateur signale une livraison d\'armes imminente.',
                titre = 'Tuyau : trafic d\'armes',
            })
        end)
    end

    SetTimeout(Config.DureeLivraison * 60000, function()
        if livraisons[id] == livraison then
            notifier(livraison.src, 'Personne n\'est venu : la livraison est repartie avec le fournisseur.', 'error')
            terminer(id)
        end
    end)
end

RegisterNetEvent('vox_armes:commander', function(index)
    local src = source
    local commande = type(index) == 'number' and Config.Commandes[index]
    if not commande then
        return
    end
    local gang = gangDe(src)
    if Config.GangObligatoire and not gang then
        return notifier(src, '« Je ne travaille qu\'avec les groupes sérieux. »', 'error')
    end
    if not niveauOk(src, 'armes') then
        return notifier(src, '« Fais-toi un nom d\'abord. »', 'error')
    end
    local maintenant = os.time()
    if (recharges[src] or 0) > maintenant then
        return notifier(src, ('« Doucement. Rappelle dans %d minutes. »'):format(math.ceil((recharges[src] - maintenant) / 60)), 'error')
    end
    for _, livraison in pairs(livraisons) do
        if livraison.src == src then
            return notifier(src, '« T\'as déjà une livraison en cours. »', 'error')
        end
    end
    if compter(src, Config.Paiement) < commande.Prix or not retirer(src, Config.Paiement, commande.Prix) then
        return notifier(src, ('« C\'est %d $ d\'argent sale, d\'avance. »'):format(commande.Prix), 'error')
    end

    recharges[src] = maintenant + Config.RechargeCommande * 60
    compteur = compteur + 1
    local id = compteur
    livraisons[id] = { src = src, gang = gang, commande = commande, etat = 'attente' }
    local delai = math.random(Config.DelaiLivraison[1], Config.DelaiLivraison[2])
    notifier(src, ('« Ok. Je te dis où la récupérer d\'ici %d minutes. »'):format(delai), 'success')
    SetTimeout(delai * 60000, function()
        deposer(id)
    end)
end)

-- Le premier joueur du groupe qui arrive pose la caisse au sol (position vérifiée)
RegisterNetEvent('vox_armes:placer', function(id, position)
    local src = source
    local livraison = livraisons[id]
    position = vecteur(position)
    if not livraison or livraison.etat ~= 'prete' or livraison.position or not position then
        return
    end
    local joueur = positionJoueur(src)
    if distance2D(position, livraison.approx) > 60.0 or not joueur or distance2D(joueur, position) > 300.0 then
        return
    end
    livraison.position = position
    TriggerClientEvent('vox_armes:caisse', -1, id, position)
end)

-- N'importe qui peut récupérer la caisse : le groupe, un rival… ou la police
RegisterNetEvent('vox_armes:recuperer', function(id)
    local src = source
    local livraison = livraisons[id]
    if not livraison or not livraison.position then
        return
    end
    local joueur = positionJoueur(src)
    if not joueur or distance2D(joueur, livraison.position) > 3.0 then
        return
    end
    if estPolice(src) then
        joueurQbox(src).Functions.AddMoney('bank', Config.PrimeSaisie, 'vox_armes:saisie')
        notifier(src, ('Livraison d\'armes saisie. Prime : %d $'):format(Config.PrimeSaisie), 'success')
        notifier(livraison.src, 'La police a saisi ta livraison…', 'error')
        return terminer(id)
    end
    local commande = livraison.commande
    if not donner(src, commande.Objet, commande.Quantite) then
        return notifier(src, 'Tu n\'as pas la place de tout porter.', 'error')
    end
    notifier(src, ('Récupéré : %d x %s.'):format(commande.Quantite, Config.NomsPieces[commande.Objet] or commande.Objet), 'success')
    reputation(src, 'livraison')
    if src ~= livraison.src and gangDe(src) ~= livraison.gang then
        notifier(livraison.src, 'Quelqu\'un a récupéré ta livraison avant vous !', 'error')
    end
    terminer(id)
end)

---------------------------------------------------------------------------
-- Atelier : assemblage
---------------------------------------------------------------------------

local function atelierAccessible(src, index)
    local atelier = type(index) == 'number' and Config.Ateliers[index]
    local position = positionJoueur(src)
    if not atelier or not position or #(position - atelier.Position) > atelier.Rayon + 1.0 then
        return nil
    end
    local gang = gangDe(src)
    if Config.GangObligatoire and not gang then
        return nil, 'Il faut faire partie d\'un gang ou d\'une orga.'
    end
    if atelier.Groupes then
        local autorise = false
        for _, groupe in ipairs(atelier.Groupes) do
            if groupe == gang then
                autorise = true
            end
        end
        if not autorise then
            return nil, 'Cet atelier n\'est pas à vous.'
        end
    end
    return atelier
end

lib.callback.register('vox_armes:debutAssemblage', function(src, indexAtelier, indexRecette)
    local atelier, erreur = atelierAccessible(src, indexAtelier)
    local recette = type(indexRecette) == 'number' and Config.Recettes[indexRecette]
    if not atelier or not recette then
        return false, erreur or 'Impossible ici.'
    end
    local suffisant, requis = niveauOk(src, 'armes')
    if not suffisant then
        return false, ('Tu ne sais pas encore assembler ça (niveau %d requis, /reputation).'):format(requis or 0)
    end
    if assemblages[src] then
        return false, 'Tu es déjà en train d\'assembler.'
    end
    for objet, quantite in pairs(recette.Pieces) do
        if compter(src, objet) < quantite then
            return false, ('Il te manque des %s (%d nécessaires).'):format(Config.NomsPieces[objet] or objet, quantite)
        end
    end
    for objet, quantite in pairs(recette.Pieces) do
        if not retirer(src, objet, quantite) then
            return false, 'Il te manque des pièces.'
        end
    end
    assemblages[src] = { recette = recette, debut = os.time() }
    return true, { duree = recette.Duree, difficulte = Config.Difficulte }
end)

RegisterNetEvent('vox_armes:finAssemblage', function(reussi)
    local src = source
    local assemblage = assemblages[src]
    if not assemblage then
        return
    end
    assemblages[src] = nil
    local recette = assemblage.recette
    -- Impossible d'aller plus vite que l'assemblage
    if os.time() - assemblage.debut < recette.Duree - 1 then
        return
    end
    if reussi ~= true then
        return notifier(src, 'Une pièce a cassé : l\'assemblage est raté.', 'error')
    end
    local metadonnees = nil
    if Config.NumeroLime and recette.Objet:sub(1, 7) == 'WEAPON_' then
        metadonnees = { serial = 'Numéro limé', registered = false }
    end
    if not donner(src, recette.Objet, recette.Quantite or 1, metadonnees) then
        return notifier(src, 'Tu n\'as pas la place de porter ça : l\'arme reste en pièces détachées sur l\'établi.', 'error')
    end
    notifier(src, ('Assemblé : %s.'):format(recette.Label), 'success')
    reputation(src, 'assemblage')
end)

AddEventHandler('playerDropped', function()
    assemblages[source] = nil
end)
