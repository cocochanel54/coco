-- Appels ambulanciers (côté joueur) : patient sur place, soins, transport

local appels = {} -- [id] = { type, lieu, approx, modele, etat, position, transporteur, blips, ped }
local occupe = false
local aideActuelle = nil

local function notifier(texte, genre)
    lib.notify({ title = 'Ambulance', description = texte, type = genre or 'inform', icon = 'truck-medical', position = 'top' })
end

local function afficherAide(texte)
    if aideActuelle ~= texte then
        aideActuelle = texte
        lib.showTextUI(texte, { position = 'right-center' })
    end
end

local function cacherAide()
    if aideActuelle then
        aideActuelle = nil
        lib.hideTextUI()
    end
end

local function supprimerBlips(appel)
    for _, blip in ipairs(appel.blips or {}) do
        if DoesBlipExist(blip) then
            RemoveBlip(blip)
        end
    end
    appel.blips = {}
end

local function supprimerPatient(appel)
    if appel.ped and DoesEntityExist(appel.ped) then
        DeletePed(appel.ped)
    end
    appel.ped = nil
end

local function blipPoint(position, nom, itineraire)
    local blip = AddBlipForCoord(position.x, position.y, position.z)
    SetBlipSprite(blip, 153)
    SetBlipColour(blip, 1)
    SetBlipFlashes(blip, true)
    if itineraire then
        SetBlipRoute(blip, true)
    end
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(nom)
    EndTextCommandSetBlipName(blip)
    return blip
end

local function hopitalLePlusProche()
    local position = GetEntityCoords(PlayerPedId())
    local choix, meilleure = Config.Hopitaux[1], math.huge
    for _, hopital in ipairs(Config.Hopitaux) do
        local distance = #(position - hopital.coords)
        if distance < meilleure then
            choix, meilleure = hopital, distance
        end
    end
    return choix
end

RegisterNetEvent('vox_ems:appel', function(donnees)
    if appels[donnees.id] then
        return
    end
    local appel = donnees
    appel.etat = 'attente'
    appel.blips = { blipPoint(donnees.approx, 'Appel : ' .. Config.Types[donnees.type].Titre, false) }
    appels[donnees.id] = appel
    PlaySoundFrontend(-1, 'Event_Start_Text', 'GTAO_FM_Events_Soundset', false)
end)

RegisterNetEvent('vox_ems:etat', function(id, etat, position, transporteur)
    local appel = appels[id]
    if not appel then
        return
    end
    appel.etat, appel.position, appel.transporteur = etat, position, transporteur
    if etat == 'transport' then
        supprimerPatient(appel)
        supprimerBlips(appel)
        if transporteur == GetPlayerServerId(PlayerId()) then
            local hopital = hopitalLePlusProche()
            appel.blips = { blipPoint(hopital.coords, 'Hôpital : ' .. hopital.nom, true) }
        end
    end
end)

RegisterNetEvent('vox_ems:fin', function(id)
    local appel = appels[id]
    if not appel then
        return
    end
    supprimerPatient(appel)
    supprimerBlips(appel)
    appels[id] = nil
end)

-- En prenant son service (ou à l'arrivée), on récupère les appels en cours
CreateThread(function()
    while not NetworkIsPlayerActive(PlayerId()) do
        Wait(1000)
    end
    while true do
        TriggerServerEvent('vox_ems:demanderAppels')
        Wait(60000)
    end
end)

---------------------------------------------------------------------------
-- Patient
---------------------------------------------------------------------------

local function trouverEmplacement(approx)
    local trouve, z = GetGroundZFor_3dCoord(approx.x, approx.y, approx.z + 20.0, false)
    z = trouve and z or approx.z
    local ok, position = GetSafeCoordForPed(approx.x, approx.y, z, true, 16)
    if ok then
        return vector3(position.x, position.y, position.z)
    end
    return vector3(approx.x, approx.y, z)
end

local function chargerAnim(dictionnaire)
    RequestAnimDict(dictionnaire)
    local limite = GetGameTimer() + 2000
    while not HasAnimDictLoaded(dictionnaire) and GetGameTimer() < limite do
        Wait(0)
    end
    return HasAnimDictLoaded(dictionnaire)
end

local function creerPatient(appel)
    local hash = GetHashKey(appel.modele)
    if not IsModelInCdimage(hash) then
        hash = GetHashKey('a_m_y_business_01')
    end
    RequestModel(hash)
    local limite = GetGameTimer() + 3000
    while not HasModelLoaded(hash) and GetGameTimer() < limite do
        Wait(0)
    end
    local p = appel.position
    local ped = CreatePed(4, hash, p.x, p.y, p.z + 1.0, math.random(0, 359) + 0.0, false, false)
    SetModelAsNoLongerNeeded(hash)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetPedCanRagdoll(ped, false)
    local inconscient = Config.Types[appel.type].Inconscient
    local dict, clip = 'combat@damage@writhe', 'writhe_loop'
    if inconscient then
        dict, clip = 'missarmenian2', 'corpse_search_exit_ped'
    end
    if chargerAnim(dict) then
        TaskPlayAnim(ped, dict, clip, 8.0, -8.0, -1, 1, 0, false, false, false)
    end
    SetTimeout(1500, function()
        if DoesEntityExist(ped) then
            FreezeEntityPosition(ped, true)
        end
    end)
    appel.ped = ped
end

local function soigner(id)
    occupe = true
    cacherAide()
    local ok, infos = lib.callback.await('vox_ems:debutSoin', false, id)
    if not ok then
        notifier(infos or 'Impossible.', 'error')
        occupe = false
        return
    end
    local fini = lib.progressBar({
        duration = infos.duree * 1000,
        label = infos.soin .. '…',
        canCancel = false,
        disable = { move = true, car = true, combat = true },
        anim = infos.anim,
    })
    local reussi = fini and lib.skillCheck(infos.difficulte) or false
    TriggerServerEvent('vox_ems:finSoin', id, reussi == true)
    occupe = false
end

---------------------------------------------------------------------------
-- Boucle
---------------------------------------------------------------------------

CreateThread(function()
    while true do
        local attente = 1000
        local ped = PlayerPedId()
        local position = GetEntityCoords(ped)
        local moi = GetPlayerServerId(PlayerId())
        local texte, action, cible = nil, nil, nil

        for id, appel in pairs(appels) do
            -- Le premier ambulancier qui arrive pose le patient sur le trottoir
            if not appel.position and not appel.placementDemande and #(position - appel.approx) < 150.0 then
                appel.placementDemande = true
                TriggerServerEvent('vox_ems:placer', id, trouverEmplacement(appel.approx))
            end
            if appel.position and appel.etat ~= 'transport' then
                local distance = #(position - appel.position)
                if distance < 120.0 and not appel.ped then
                    creerPatient(appel)
                elseif distance > 150.0 and appel.ped then
                    supprimerPatient(appel)
                end
                if distance < 20.0 then
                    attente = 0
                end
                if distance < 2.5 then
                    if appel.etat == 'attente' then
                        texte, action, cible = ('[E] %s'):format(Config.Types[appel.type].Soin), 'soigner', id
                    elseif appel.etat == 'stabilise' then
                        texte, action, cible = '[E] Installer le patient dans l\'ambulance', 'charger', id
                    end
                end
            elseif appel.etat == 'transport' and appel.transporteur == moi then
                for _, hopital in ipairs(Config.Hopitaux) do
                    if #(position - hopital.coords) < 25.0 then
                        attente = 0
                        texte, action, cible = '[E] Confier le patient à l\'hôpital', 'deposer', id
                    end
                end
            end
        end

        if action and not occupe then
            afficherAide(texte)
            if IsControlJustReleased(0, 38) then
                if action == 'soigner' then
                    soigner(cible)
                elseif action == 'charger' then
                    cacherAide()
                    TriggerServerEvent('vox_ems:charger', cible)
                else
                    cacherAide()
                    TriggerServerEvent('vox_ems:deposer', cible)
                end
            end
        else
            cacherAide()
        end
        Wait(attente)
    end
end)

AddEventHandler('onResourceStop', function(ressource)
    if ressource ~= GetCurrentResourceName() then
        return
    end
    for _, appel in pairs(appels) do
        supprimerPatient(appel)
        supprimerBlips(appel)
    end
    cacherAide()
end)
