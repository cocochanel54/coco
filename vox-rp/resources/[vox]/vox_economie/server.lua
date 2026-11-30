-- Économie (côté serveur) : blanchiment tenu par un groupe, réputation criminelle

local cfgB = Config.Blanchiment
local cfgR = Config.Reputation

local experience = {} -- [citizenid] = XP (cache)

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

local function estMembre(src, groupe)
    local joueur = joueurQbox(src)
    local data = joueur and joueur.PlayerData
    if not data then
        return false
    end
    return (data.gang and data.gang.name == groupe) or (data.job and data.job.name == groupe)
end

local function positionJoueur(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then
        return nil
    end
    return GetEntityCoords(ped)
end

local function notifier(src, titre, texte, genre, icone)
    TriggerClientEvent('ox_lib:notify', src, {
        title = titre,
        description = texte,
        type = genre or 'inform',
        icon = icone or 'sack-dollar',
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

local function format(montant)
    local texte = tostring(math.floor(montant)):reverse():gsub('(%d%d%d)', '%1 '):reverse():gsub('^ ', '')
    return texte .. ' $'
end

-- ID du joueur connecté qui joue ce personnage (ou nil)
local function joueurDe(c)
    for _, idTexte in ipairs(GetPlayers()) do
        local id = tonumber(idTexte)
        if citizenid(id) == c then
            return id
        end
    end
    return nil
end

---------------------------------------------------------------------------
-- Base de données
---------------------------------------------------------------------------

CreateThread(function()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS vox_reputation (
            citizenid VARCHAR(64) PRIMARY KEY,
            xp INT NOT NULL DEFAULT 0
        )
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS vox_blanchiment (
            id INT AUTO_INCREMENT PRIMARY KEY,
            citizenid VARCHAR(64) NOT NULL,
            restant INT NOT NULL,
            tranche INT NOT NULL,
            prochaine INT NOT NULL
        )
    ]])
end)

---------------------------------------------------------------------------
-- Réputation
---------------------------------------------------------------------------

local function xpDe(c)
    if experience[c] == nil then
        local ligne = MySQL.single.await('SELECT xp FROM vox_reputation WHERE citizenid = ?', { c })
        experience[c] = ligne and ligne.xp or 0
    end
    return experience[c]
end

local function niveauPour(xp)
    local niveau = 1
    for i, seuil in ipairs(cfgR.Niveaux) do
        if xp >= seuil then
            niveau = i
        end
    end
    return niveau
end

local function niveau(src)
    local c = citizenid(src)
    return c and niveauPour(xpDe(c)) or 1
end

-- exports.vox_economie:NiveauSuffisant(source, 'banque') -> ok, niveauRequis
local function niveauSuffisant(src, activite)
    local requis = cfgR.Activites[activite]
    if not requis then
        return true, 1
    end
    return niveau(src) >= requis, requis
end

-- exports.vox_economie:AjouterReputation(source, 'superette') (clé de Config.Reputation.Gains), ou un nombre
local function ajouterReputation(src, cle, multiplicateur)
    local c = citizenid(src)
    local gain = type(cle) == 'number' and cle or cfgR.Gains[cle]
    if not c or not gain or gain <= 0 then
        return
    end
    gain = math.floor(gain * (multiplicateur or 1))
    local avant = xpDe(c)
    local apres = avant + gain
    experience[c] = apres
    MySQL.query.await(
        'INSERT INTO vox_reputation (citizenid, xp) VALUES (?, ?) ON DUPLICATE KEY UPDATE xp = ?',
        { c, apres, apres }
    )
    local ancien, nouveau = niveauPour(avant), niveauPour(apres)
    if nouveau > ancien then
        local debloque = {}
        for activite, requis in pairs(cfgR.Activites) do
            if requis == nouveau then
                debloque[#debloque + 1] = cfgR.Labels[activite] or activite
            end
        end
        local texte = ('Ta réputation grandit : tu es maintenant « %s » (niveau %d).'):format(cfgR.Noms[nouveau] or '?', nouveau)
        if #debloque > 0 then
            texte = texte .. ' Débloqué : ' .. table.concat(debloque, ', ') .. '.'
        end
        notifier(src, 'Réputation', texte, 'success', 'star')
    end
end

exports('Niveau', niveau)
exports('NiveauSuffisant', niveauSuffisant)
exports('AjouterReputation', ajouterReputation)

RegisterCommand('reputation', function(src)
    if src == 0 then
        return
    end
    local c = citizenid(src)
    if not c then
        return
    end
    local xp = xpDe(c)
    local n = niveauPour(xp)
    local lignes = { ('%s (niveau %d) : %d points'):format(cfgR.Noms[n] or '?', n, xp) }
    if cfgR.Niveaux[n + 1] then
        lignes[#lignes + 1] = ('Prochain niveau à %d points.'):format(cfgR.Niveaux[n + 1])
    end
    for activite, requis in pairs(cfgR.Activites) do
        lignes[#lignes + 1] = ('%s %s (niveau %d)'):format(n >= requis and '✔' or '✘', cfgR.Labels[activite] or activite, requis)
    end
    TriggerClientEvent('chat:addMessage', src, { color = { 255, 200, 90 }, multiline = true, args = { 'Réputation', table.concat(lignes, '\n') } })
end, false)

AddEventHandler('playerDropped', function()
    local c = citizenid(source)
    if c then
        experience[c] = nil
    end
end)

---------------------------------------------------------------------------
-- Blanchiment
---------------------------------------------------------------------------

local function historiqueGroupe()
    local brut = GetResourceKvpString('blanchiment_' .. cfgB.Groupe)
    local ok, liste = pcall(json.decode, brut or '[]')
    local limite = os.time() - 24 * 3600
    local recents = {}
    for _, operation in ipairs(ok and type(liste) == 'table' and liste or {}) do
        if type(operation) == 'table' and operation.heure and operation.heure > limite then
            recents[#recents + 1] = operation
        end
    end
    return recents
end

local function resteAujourdhui()
    local total = 0
    for _, operation in ipairs(historiqueGroupe()) do
        total = total + operation.montant
    end
    return math.max(0, cfgB.PlafondJour - total)
end

local function aLaMachine(src)
    local position = positionJoueur(src)
    return position ~= nil and #(position - cfgB.Position) <= cfgB.Rayon + 1.0
end

lib.callback.register('vox_economie:infosBlanchiment', function(src)
    if not estMembre(src, cfgB.Groupe) then
        return false, 'Cette machine ne t\'appartient pas.'
    end
    if not aLaMachine(src) then
        return false, 'Approche-toi de la machine.'
    end
    return true, {
        reste = resteAujourdhui(),
        frais = cfgB.Frais,
        minimum = cfgB.Minimum,
        argentSale = compter(src, cfgB.ArgentSale),
    }
end)

RegisterNetEvent('vox_economie:blanchir', function(montant)
    local src = source
    montant = math.floor(tonumber(montant) or 0)
    if not estMembre(src, cfgB.Groupe) or not aLaMachine(src) then
        return
    end
    local c = citizenid(src)
    if not c then
        return
    end
    if montant < cfgB.Minimum then
        return notifier(src, 'Blanchiment', ('Minimum %s par opération.'):format(format(cfgB.Minimum)), 'error')
    end
    local reste = resteAujourdhui()
    if montant > reste then
        return notifier(src, 'Blanchiment', ('Trop d\'argent d\'un coup, ça va se voir. Encore %s possible sur 24 h.'):format(format(reste)), 'error')
    end
    if compter(src, cfgB.ArgentSale) < montant or not retirer(src, cfgB.ArgentSale, montant) then
        return notifier(src, 'Blanchiment', 'Tu n\'as pas cet argent sur toi.', 'error')
    end

    local historique = historiqueGroupe()
    historique[#historique + 1] = { heure = os.time(), montant = montant }
    SetResourceKvp('blanchiment_' .. cfgB.Groupe, json.encode(historique))

    local propre = math.floor(montant * (100 - cfgB.Frais) / 100)
    local tranche = math.ceil(propre / cfgB.Tranches)
    MySQL.insert.await(
        'INSERT INTO vox_blanchiment (citizenid, restant, tranche, prochaine) VALUES (?, ?, ?, ?)',
        { c, propre, tranche, os.time() + cfgB.IntervalleTranches * 60 }
    )
    notifier(src, 'Blanchiment', ('La machine tourne : %s propres arriveront sur ton compte en %d versements.'):format(format(propre), cfgB.Tranches), 'success')
end)

-- Versements progressifs (seulement aux joueurs connectés ; le reste attend leur retour)
CreateThread(function()
    while true do
        Wait(30000)
        local maintenant = os.time()
        local dus = MySQL.query.await('SELECT * FROM vox_blanchiment WHERE prochaine <= ?', { maintenant }) or {}
        for _, ligne in ipairs(dus) do
            local src = joueurDe(ligne.citizenid)
            local joueur = src and joueurQbox(src)
            if joueur then
                local versement = math.min(ligne.tranche, ligne.restant)
                joueur.Functions.AddMoney('bank', versement, 'vox_economie:blanchiment')
                local restant = ligne.restant - versement
                if restant <= 0 then
                    MySQL.query.await('DELETE FROM vox_blanchiment WHERE id = ?', { ligne.id })
                    notifier(src, 'Blanchiment', ('Dernier versement reçu : %s. Tout est propre.'):format(format(versement)), 'success')
                else
                    MySQL.update.await('UPDATE vox_blanchiment SET restant = ?, prochaine = ? WHERE id = ?',
                        { restant, maintenant + cfgB.IntervalleTranches * 60, ligne.id })
                    notifier(src, 'Blanchiment', ('Versement reçu : %s (reste %s).'):format(format(versement), format(restant)))
                end
            end
        end
    end
end)
