-- Largage (côté joueur) : caisse avec un fumigène, quelque part dans le cercle

local cfg = Config.Evenements.largage
local largage = nil

local function supprimerScene()
    if not largage then
        return
    end
    if largage.objet and DoesEntityExist(largage.objet) then
        DeleteObject(largage.objet)
    end
    if largage.fumee then
        StopParticleFxLooped(largage.fumee, false)
    end
    largage.objet, largage.fumee = nil, nil
end

local function nettoyer()
    if not largage then
        return
    end
    supprimerScene()
    Outils.supprimerBlips(largage.blips)
    Outils.cacherAide('largage')
    largage = nil
end

RegisterNetEvent('vox_events:largage:debut', function(donnees)
    nettoyer()
    largage = donnees
    largage.blips = Outils.blipZone(donnees.zone, donnees.rayon, 47, 'Largage')
end)

RegisterNetEvent('vox_events:largage:position', function(id, position)
    if largage and largage.id == id then
        largage.position = position
    end
end)

RegisterNetEvent('vox_events:largage:fin', function(id)
    if largage and largage.id == id then
        nettoyer()
    end
end)

-- Un endroit au sol (pas forcément un trottoir : on est en pleine nature)
local function trouverEmplacement(approx)
    local z = Outils.sol(approx.x, approx.y, approx.z + 100.0)
    local trouve, position = GetSafeCoordForPed(approx.x, approx.y, z, false, 0)
    if not trouve then
        return vector3(largage.zone.x, largage.zone.y, largage.zone.z)
    end
    return vector3(position.x, position.y, position.z)
end

local function creerScene(position)
    local hash = Outils.chargerModele(cfg.Modele) or Outils.chargerModele('prop_box_wood02a_pu')
    if hash then
        local objet = CreateObject(hash, position.x, position.y, position.z, false, false, false)
        PlaceObjectOnGroundProperly(objet)
        FreezeEntityPosition(objet, true)
        SetModelAsNoLongerNeeded(hash)
        largage.objet = objet
    end
    -- Fumigène pour repérer la caisse de loin
    RequestNamedPtfxAsset('core')
    local limite = GetGameTimer() + 2000
    while not HasNamedPtfxAssetLoaded('core') and GetGameTimer() < limite do
        Wait(0)
    end
    if HasNamedPtfxAssetLoaded('core') then
        UseParticleFxAssetNextCall('core')
        largage.fumee = StartParticleFxLoopedAtCoord('exp_grd_flare', position.x, position.y, position.z, 0.0, 0.0, 0.0, 1.0, false, false, false, false)
    end
end

local function ouvrir()
    largage.ouverture = true
    Outils.cacherAide('largage')
    local id = largage.id
    local reussi = lib.progressBar({
        duration = cfg.DureeOuverture * 1000,
        label = 'Ouverture de la caisse…',
        canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { dict = 'mini@repair', clip = 'fixing_a_ped' },
    })
    if reussi and largage and largage.id == id then
        TriggerServerEvent('vox_events:largage:ouvrir', id)
    end
    if largage then
        largage.ouverture = false
    end
end

CreateThread(function()
    while true do
        local attente = 1000
        if largage then
            local ped = PlayerPedId()
            local joueur = GetEntityCoords(ped)
            if not largage.position then
                if not largage.placementDemande and Outils.distance2D(joueur, largage.approx) < 200.0 then
                    largage.placementDemande = true
                    TriggerServerEvent('vox_events:largage:placer', largage.id, trouverEmplacement(largage.approx))
                end
            else
                local distance = #(joueur - largage.position)
                if distance < 250.0 and not largage.objet then
                    creerScene(largage.position)
                elseif distance > 300.0 and largage.objet then
                    supprimerScene()
                end
                if distance < 25.0 then
                    attente = 0
                end
                if distance < 2.5 and not largage.ouverture and not IsPedInAnyVehicle(ped, false) then
                    Outils.afficherAide('largage', '[E] Ouvrir la caisse')
                    if IsControlJustReleased(0, 38) then
                        ouvrir()
                    end
                else
                    Outils.cacherAide('largage')
                end
            end
        end
        Wait(attente)
    end
end)

AddEventHandler('onResourceStop', function(ressource)
    if ressource == GetCurrentResourceName() then
        nettoyer()
    end
end)
