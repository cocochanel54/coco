-- Braquages (côté joueur) : un commerçant derrière chaque comptoir. Pointe une arme sur lui pour braquer.

local commercants = {} -- [index du magasin] = ped créé chez ce joueur
local etats = {}       -- [index du magasin] = { etat, fin }
local derniereDemande = 0

local function chargerModele(nom)
    local hash = GetHashKey(nom)
    if not IsModelInCdimage(hash) then
        return nil
    end
    RequestModel(hash)
    local limite = GetGameTimer() + 5000
    while not HasModelLoaded(hash) do
        if GetGameTimer() > limite then
            return nil
        end
        Wait(0)
    end
    return hash
end

local function chargerAnim(dictionnaire)
    RequestAnimDict(dictionnaire)
    local limite = GetGameTimer() + 2000
    while not HasAnimDictLoaded(dictionnaire) and GetGameTimer() < limite do
        Wait(0)
    end
    return HasAnimDictLoaded(dictionnaire)
end

local function creerCommercant(magasin)
    local hash = chargerModele(Config.ModeleCommercant)
    if not hash then
        return nil
    end
    local c = magasin.Coords
    local ped = CreatePed(4, hash, c.x, c.y, c.z - 1.0, c.w, false, false)
    SetModelAsNoLongerNeeded(hash)
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetPedCanRagdoll(ped, false)
    return ped
end

-- Ce que voit la caméra : homme ou femme, masqué ou non
local function descriptionCamera()
    local ped = PlayerPedId()
    local homme = IsPedMale(ped)
    local masque = GetPedDrawableVariation(ped, 1) ~= 0
    if masque then
        return homme and 'un homme masqué' or 'une femme masquée'
    end
    return homme and 'un homme à visage découvert' or 'une femme à visage découvert'
end

local function animer(index)
    local ped = commercants[index]
    local etat = etats[index]
    if not ped or not DoesEntityExist(ped) then
        return
    end
    ClearPedTasks(ped)
    if etat and etat.etat == 'en_cours' then
        if chargerAnim('mp_am_hold_up') then
            TaskPlayAnim(ped, 'mp_am_hold_up', 'holdup_victim_20s', 8.0, -8.0, -1, 1, 0, false, false, false)
        else
            TaskHandsUp(ped, -1, PlayerPedId(), -1, true)
        end
    end
end

RegisterNetEvent('vox_braquages:etat', function(index, etat, duree)
    if not Config.Magasins[index] then
        return
    end
    if etat == 'en_cours' then
        etats[index] = { etat = etat, fin = GetGameTimer() + (duree or 0) * 1000 }
    else
        etats[index] = nil
    end
    animer(index)
end)

local function dessinerTexte(texte)
    SetTextFont(4)
    SetTextScale(0.5, 0.5)
    SetTextColour(255, 90, 90, 255)
    SetTextOutline()
    SetTextCentre(true)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(texte)
    EndTextCommandDisplayText(0.5, 0.86)
end

CreateThread(function()
    while true do
        local attente = 1000
        local moi = PlayerPedId()
        local position = GetEntityCoords(moi)
        for index, magasin in ipairs(Config.Magasins) do
            local distance = #(position - magasin.Coords.xyz)
            -- Créer / supprimer le commerçant selon la distance
            if distance < 60.0 and not commercants[index] then
                commercants[index] = creerCommercant(magasin)
                animer(index)
            elseif distance > 80.0 and commercants[index] then
                DeletePed(commercants[index])
                commercants[index] = nil
            end

            if distance < 15.0 then
                attente = 0
                local etat = etats[index]
                if etat and etat.etat == 'en_cours' then
                    local reste = math.max(0, math.ceil((etat.fin - GetGameTimer()) / 1000))
                    dessinerTexte(('Braquage en cours : %d s'):format(reste))
                elseif commercants[index] and IsPlayerFreeAiming(PlayerId()) and IsPedArmed(moi, 4) then
                    -- Arme pointée sur le commerçant : on demande au serveur de lancer le braquage
                    local _, cible = GetEntityPlayerIsFreeAimingAt(PlayerId())
                    if cible == commercants[index] and GetGameTimer() > derniereDemande then
                        derniereDemande = GetGameTimer() + 5000
                        TriggerServerEvent('vox_braquages:commencer', index, descriptionCamera())
                    end
                end
            end
        end
        Wait(attente)
    end
end)

-- À l'arrivée, on récupère les braquages en cours
CreateThread(function()
    while not NetworkIsPlayerActive(PlayerId()) do
        Wait(500)
    end
    Wait(5000)
    TriggerServerEvent('vox_braquages:demanderEtat')
end)

AddEventHandler('onResourceStop', function(ressource)
    if ressource ~= GetCurrentResourceName() then
        return
    end
    for _, ped in pairs(commercants) do
        if DoesEntityExist(ped) then
            DeletePed(ped)
        end
    end
end)
