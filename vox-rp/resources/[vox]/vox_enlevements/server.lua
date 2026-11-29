-- Enlèvements (côté serveur). L'état de la personne (ligotée, escortée, cagoule) est gardé
-- dans son « state bag » de joueur, visible par tout le monde.

local function joueurConnecte(id)
    for _, idTexte in ipairs(GetPlayers()) do
        if tonumber(idTexte) == id then
            return true
        end
    end
    return false
end

local function position(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then
        return nil
    end
    return GetEntityCoords(ped)
end

local function notifier(src, texte, genre)
    TriggerClientEvent('ox_lib:notify', src, {
        title = 'Enlèvement',
        description = texte,
        type = genre or 'inform',
        icon = 'handcuffs',
        position = 'top',
    })
end

local function retirer(src, objet)
    local ok, retire = pcall(function()
        return exports.ox_inventory:RemoveItem(src, objet, 1)
    end)
    return ok and retire and true or false
end

local function donner(src, objet)
    pcall(function()
        if exports.ox_inventory:CanCarryItem(src, objet, 1) then
            exports.ox_inventory:AddItem(src, objet, 1)
        end
    end)
end

-- Vérifie que « src » peut agir sur « cible » : connectés, différents, assez proches, src libre
local function valide(src, cible)
    if type(cible) ~= 'number' or cible == src or not joueurConnecte(cible) then
        return false
    end
    if Player(src).state.voxLigote then
        return false
    end
    local a, b = position(src), position(cible)
    return a ~= nil and b ~= nil and #(a - b) <= Config.Distance + 1.5
end

local function liberer(cible)
    local etat = Player(cible).state
    etat:set('voxLigote', false, true)
    etat:set('voxEscorteur', false, true)
    etat:set('voxCagoule', false, true)
end

RegisterNetEvent('vox_enlevements:ligoter', function(cible)
    local src = source
    if not valide(src, cible) or Player(cible).state.voxLigote then
        return
    end
    if not retirer(src, Config.Serflex) then
        return notifier(src, 'Il te faut des serflex.', 'error')
    end
    Player(cible).state:set('voxLigote', true, true)
    notifier(cible, 'Tu as été ligoté(e) !', 'error')
    notifier(src, 'Personne ligotée. Appuie sur G pour la suite.', 'success')
    -- Le ravisseur cherche des témoins autour de lui (personne = pas d'alerte)
    TriggerClientEvent('vox_enlevements:temoins', src)
end)

RegisterNetEvent('vox_enlevements:escorter', function(cible)
    local src = source
    if not valide(src, cible) or not Player(cible).state.voxLigote then
        return
    end
    local etat = Player(cible).state
    if etat.voxEscorteur == src then
        etat:set('voxEscorteur', false, true)
    elseif not etat.voxEscorteur then
        etat:set('voxEscorteur', src, true)
    else
        notifier(src, 'Quelqu\'un d\'autre l\'escorte déjà.', 'error')
    end
end)

RegisterNetEvent('vox_enlevements:cagoule', function(cible)
    local src = source
    if not valide(src, cible) or not Player(cible).state.voxLigote then
        return
    end
    local etat = Player(cible).state
    if etat.voxCagoule then
        etat:set('voxCagoule', false, true)
        donner(src, Config.Cagoule)
        notifier(cible, 'On t\'a retiré la cagoule.')
    elseif retirer(src, Config.Cagoule) then
        etat:set('voxCagoule', true, true)
        notifier(cible, 'On t\'a mis une cagoule sur la tête…', 'error')
    else
        notifier(src, 'Il te faut une cagoule.', 'error')
    end
end)

RegisterNetEvent('vox_enlevements:vehicule', function(cible, netId)
    local src = source
    if not valide(src, cible) or not Player(cible).state.voxLigote or type(netId) ~= 'number' then
        return
    end
    local vehicule = NetworkGetEntityFromNetworkId(netId)
    local a = position(src)
    if vehicule == 0 or not DoesEntityExist(vehicule) or GetEntityType(vehicule) ~= 2 or #(GetEntityCoords(vehicule) - a) > 8.0 then
        return
    end
    Player(cible).state:set('voxEscorteur', false, true)
    TriggerClientEvent('vox_enlevements:monter', cible, netId)
end)

RegisterNetEvent('vox_enlevements:sortir', function(cible)
    local src = source
    if not valide(src, cible) or not Player(cible).state.voxLigote then
        return
    end
    TriggerClientEvent('vox_enlevements:descendre', cible)
end)

RegisterNetEvent('vox_enlevements:detacher', function(cible)
    local src = source
    if not valide(src, cible) or not Player(cible).state.voxLigote then
        return
    end
    if Player(cible).state.voxCagoule then
        donner(src, Config.Cagoule)
    end
    liberer(cible)
    notifier(cible, 'Tu es détaché(e).', 'success')
    notifier(src, 'Personne détachée.', 'success')
end)

-- Si le ravisseur se déconnecte, la personne qu'il escortait est lâchée
AddEventHandler('playerDropped', function()
    local src = source
    for _, idTexte in ipairs(GetPlayers()) do
        local id = tonumber(idTexte)
        if id ~= src and Player(id).state.voxEscorteur == src then
            Player(id).state:set('voxEscorteur', false, true)
        end
    end
end)

-- Pour les autres scripts : exports.vox_enlevements:EstLigote(source)
exports('EstLigote', function(src)
    return Player(src).state.voxLigote == true
end)
