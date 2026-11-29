-- QG (côté serveur) : coffres partagés et alertes quand quelqu'un rôde

local dernieresAlertes = {} -- [index du QG .. genre] = heure

local function joueurQbox(src)
    return exports.qbx_core:GetPlayer(src)
end

-- Membre = gang ou métier qui porte le nom du groupe
local function estMembre(src, groupe)
    local joueur = joueurQbox(src)
    local data = joueur and joueur.PlayerData
    if not data then
        return false
    end
    return (data.gang and data.gang.name == groupe) or (data.job and data.job.name == groupe)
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

local function notifier(src, texte, genre)
    TriggerClientEvent('ox_lib:notify', src, {
        title = 'QG',
        description = texte,
        type = genre or 'inform',
        icon = 'house-flag',
        position = 'top',
    })
end

local function idCoffre(qg)
    return 'vox_qg_' .. qg.Groupe
end

-- Coffres : seuls les membres du groupe peuvent les ouvrir (vérifié par ox_inventory)
CreateThread(function()
    while GetResourceState('ox_inventory') ~= 'started' do
        Wait(1000)
    end
    for _, qg in ipairs(Config.QG) do
        local ok, erreur = pcall(function()
            exports.ox_inventory:RegisterStash(idCoffre(qg), qg.Label .. ' : coffre', Config.Coffre.Places, Config.Coffre.Poids, false, { [qg.Groupe] = 0 }, qg.Coffre)
        end)
        if not ok then
            print(('[vox_qg] Impossible de créer le coffre de %s : %s'):format(qg.Label, erreur))
        end
    end
end)

-- Liste des QG dont le joueur est membre (pour afficher le point et le coffre)
lib.callback.register('vox_qg:mesQG', function(src)
    local liste = {}
    for index, qg in ipairs(Config.QG) do
        if estMembre(src, qg.Groupe) then
            liste[#liste + 1] = index
        end
    end
    return liste
end)

local function prevenirMembres(index, genre, texte)
    local cle = index .. genre
    local maintenant = os.time()
    if maintenant - (dernieresAlertes[cle] or 0) < Config.RechargeAlerte * 60 then
        return
    end
    dernieresAlertes[cle] = maintenant
    local qg = Config.QG[index]
    for _, idTexte in ipairs(GetPlayers()) do
        local id = tonumber(idTexte)
        if estMembre(id, qg.Groupe) then
            notifier(id, texte, genre == 'police' and 'error' or 'warning')
        end
    end
end

-- Toutes les 5 secondes : quelqu'un d'étranger dans un QG ?
CreateThread(function()
    while true do
        Wait(5000)
        for index, qg in ipairs(Config.QG) do
            for _, idTexte in ipairs(GetPlayers()) do
                local id = tonumber(idTexte)
                local ped = GetPlayerPed(id)
                if ped ~= 0 and #(GetEntityCoords(ped) - qg.Centre) < qg.Rayon and not estMembre(id, qg.Groupe) then
                    if estPolice(id) then
                        prevenirMembres(index, 'police', ('La police est au %s !'):format(qg.Label))
                    else
                        prevenirMembres(index, 'intrus', ('Quelqu\'un rôde autour du %s.'):format(qg.Label))
                    end
                end
            end
        end
    end
end)

-- Outil pour placer les QG et les coffres (admins)
RegisterCommand('qg_pos', function(src)
    if src == 0 then
        return
    end
    local p = GetEntityCoords(GetPlayerPed(src))
    local texte = ('vector3(%.2f, %.2f, %.2f)'):format(p.x, p.y, p.z)
    print('[vox_qg] ' .. texte)
    TriggerClientEvent('chat:addMessage', src, { args = { 'Position', texte } })
end, true)
