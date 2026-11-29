-- Enlèvements (côté joueur) : menu G près d'un joueur, et ce que subit la personne ligotée

local function notifier(texte, genre)
    lib.notify({ title = 'Enlèvement', description = texte, type = genre or 'inform', icon = 'handcuffs', position = 'top' })
end

local function chargerAnim(dictionnaire)
    RequestAnimDict(dictionnaire)
    local limite = GetGameTimer() + 2000
    while not HasAnimDictLoaded(dictionnaire) and GetGameTimer() < limite do
        Wait(0)
    end
    return HasAnimDictLoaded(dictionnaire)
end

-- Le joueur le plus proche (ID serveur, ped)
local function joueurProche()
    local moi = PlayerPedId()
    local position = GetEntityCoords(moi)
    local choix, pedChoix, distanceMin = nil, nil, Config.Distance
    for _, joueur in ipairs(GetActivePlayers()) do
        local ped = GetPlayerPed(joueur)
        if ped ~= moi then
            local distance = #(position - GetEntityCoords(ped))
            if distance < distanceMin then
                choix, pedChoix, distanceMin = GetPlayerServerId(joueur), ped, distance
            end
        end
    end
    return choix, pedChoix
end

-- On ne peut ligoter que quelqu'un qui se rend (mains en l'air) ou qui est à terre
local function peutEtreLigote(ped)
    return IsEntityPlayingAnim(ped, 'missminuteman_1ig_2', 'handsup_base', 3)
        or IsEntityPlayingAnim(ped, 'random@mugging3', 'handsup_standing_base', 3)
        or IsPedRagdoll(ped)
        or IsPedDeadOrDying(ped, true)
end

local function vehiculeProche()
    local position = GetEntityCoords(PlayerPedId())
    local choix, distanceMin = nil, 6.0
    for _, vehicule in ipairs(GetGamePool('CVehicle')) do
        local distance = #(position - GetEntityCoords(vehicule))
        if distance < distanceMin and NetworkGetEntityIsNetworked(vehicule) then
            choix, distanceMin = vehicule, distance
        end
    end
    return choix
end

local function progression(duree, label, anim)
    return lib.progressBar({
        duration = duree * 1000,
        label = label,
        canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = anim,
    })
end

local function ouvrirMenu(cible, pedCible)
    local etat = Player(cible).state
    local options = {}
    if not etat.voxLigote then
        local possible = peutEtreLigote(pedCible)
        options[#options + 1] = {
            title = 'Ligoter',
            description = possible and 'Avec des serflex.' or 'Il faut qu\'elle ait les mains en l\'air ou qu\'elle soit à terre.',
            icon = 'link',
            disabled = not possible,
            onSelect = function()
                if progression(Config.DureeLigoter, 'Tu ligotes la personne…', { dict = 'mp_arresting', clip = 'a_uncuff' }) then
                    TriggerServerEvent('vox_enlevements:ligoter', cible)
                end
            end,
        }
    else
        local escorte = etat.voxEscorteur == GetPlayerServerId(PlayerId())
        options[#options + 1] = {
            title = escorte and 'Lâcher' or 'Escorter',
            icon = 'person-walking',
            onSelect = function() TriggerServerEvent('vox_enlevements:escorter', cible) end,
        }
        options[#options + 1] = {
            title = etat.voxCagoule and 'Enlever la cagoule' or 'Mettre une cagoule',
            icon = 'mask',
            onSelect = function() TriggerServerEvent('vox_enlevements:cagoule', cible) end,
        }
        if IsPedInAnyVehicle(pedCible, false) then
            options[#options + 1] = {
                title = 'Sortir du véhicule',
                icon = 'car-side',
                onSelect = function() TriggerServerEvent('vox_enlevements:sortir', cible) end,
            }
        else
            local vehicule = vehiculeProche()
            options[#options + 1] = {
                title = 'Mettre dans le véhicule',
                description = vehicule and 'Sur une place libre à l\'arrière.' or 'Aucun véhicule à côté.',
                icon = 'car',
                disabled = not vehicule,
                onSelect = function()
                    TriggerServerEvent('vox_enlevements:vehicule', cible, NetworkGetNetworkIdFromEntity(vehicule))
                end,
            }
        end
        options[#options + 1] = {
            title = 'Détacher',
            icon = 'link-slash',
            onSelect = function()
                if progression(Config.DureeDetacher, 'Tu détaches la personne…', { dict = 'mp_arresting', clip = 'a_uncuff' }) then
                    TriggerServerEvent('vox_enlevements:detacher', cible)
                end
            end,
        }
    end
    lib.registerContext({ id = 'vox_enlevement', title = 'Personne à côté de toi', options = options })
    lib.showContext('vox_enlevement')
end

-- Touche G près d'un joueur
CreateThread(function()
    while true do
        Wait(0)
        if IsControlJustReleased(0, Config.Touche) and not LocalPlayer.state.voxLigote and not IsPedInAnyVehicle(PlayerPedId(), false) then
            local cible, ped = joueurProche()
            if cible then
                ouvrirMenu(cible, ped)
            end
        end
    end
end)

RegisterNetEvent('vox_enlevements:temoins', function()
    pcall(function()
        exports.vox_temoins:ActeSuspect('enlevement')
    end)
end)

---------------------------------------------------------------------------
-- Ce que vit la personne ligotée
---------------------------------------------------------------------------

local TOUCHES_BLOQUEES = { 21, 22, 23, 24, 25, 37, 44, 45, 47, 58, 75, 140, 141, 142, 143, 257, 263, 264 }

RegisterNetEvent('vox_enlevements:monter', function(netId)
    if not NetworkDoesNetworkIdExist(netId) then
        return
    end
    local vehicule = NetworkGetEntityFromNetworkId(netId)
    local ped = PlayerPedId()
    DetachEntity(ped, true, false)
    for place = GetVehicleMaxNumberOfPassengers(vehicule) - 1, 0, -1 do
        if IsVehicleSeatFree(vehicule, place) then
            TaskWarpPedIntoVehicle(ped, vehicule, place)
            return
        end
    end
end)

RegisterNetEvent('vox_enlevements:descendre', function()
    local ped = PlayerPedId()
    local vehicule = GetVehiclePedIsIn(ped, false)
    if vehicule ~= 0 then
        TaskLeaveVehicle(ped, vehicule, 16)
    end
end)

local function ecranNoir()
    DrawRect(0.5, 0.5, 1.0, 1.0, 0, 0, 0, 255)
    SetTextFont(4)
    SetTextScale(0.45, 0.45)
    SetTextColour(200, 200, 200, 255)
    SetTextCentre(true)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName('Tu as une cagoule sur la tête… tu ne vois plus rien.')
    EndTextCommandDisplayText(0.5, 0.48)
end

CreateThread(function()
    local etaitLigote, attacheA = false, nil
    while true do
        local attente = 500
        local etat = LocalPlayer.state
        local ped = PlayerPedId()
        if etat.voxLigote then
            attente = 0
            etaitLigote = true
            for _, touche in ipairs(TOUCHES_BLOQUEES) do
                DisableControlAction(0, touche, true)
            end
            SetEnableHandcuffs(ped, true)
            SetCurrentPedWeapon(ped, GetHashKey('WEAPON_UNARMED'), true)
            if not IsPedInAnyVehicle(ped, false) and not IsEntityPlayingAnim(ped, 'mp_arresting', 'idle', 3) and chargerAnim('mp_arresting') then
                TaskPlayAnim(ped, 'mp_arresting', 'idle', 8.0, -8.0, -1, 49, 0, false, false, false)
            end
            if etat.voxCagoule then
                ecranNoir()
            end

            -- Escorté : on suit le ravisseur
            local escorteur = etat.voxEscorteur
            local joueur = escorteur and GetPlayerFromServerId(escorteur) or -1
            if joueur ~= -1 and not IsPedInAnyVehicle(ped, false) then
                if attacheA ~= escorteur then
                    AttachEntityToEntity(ped, GetPlayerPed(joueur), 11816, 0.38, 0.4, 0.0, 0.0, 0.0, 0.0, false, false, false, false, 2, true)
                    attacheA = escorteur
                end
            elseif attacheA then
                DetachEntity(ped, true, false)
                attacheA = nil
            end
        elseif etaitLigote then
            etaitLigote = false
            if attacheA then
                DetachEntity(ped, true, false)
                attacheA = nil
            end
            SetEnableHandcuffs(ped, false)
            ClearPedTasks(ped)
        end
        Wait(attente)
    end
end)
