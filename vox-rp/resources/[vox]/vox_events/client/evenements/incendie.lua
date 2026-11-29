-- Feu de forêt (côté joueur) : les foyers sont allumés chez chaque joueur proche, au même endroit

local cfg = Config.Evenements.incendie
local incendie = nil

local function eteindreLocal(foyer)
    if foyer.feu then
        RemoveScriptFire(foyer.feu)
        foyer.feu = nil
    end
    if foyer.z then
        StopFireInRange(foyer.x, foyer.y, foyer.z, 5.0)
    end
end

local function nettoyer()
    if not incendie then
        return
    end
    for _, foyer in ipairs(incendie.foyers) do
        eteindreLocal(foyer)
    end
    Outils.supprimerBlips(incendie.blips)
    Outils.cacherAide('incendie')
    incendie = nil
end

RegisterNetEvent('vox_events:incendie:debut', function(donnees)
    nettoyer()
    incendie = donnees
    incendie.blips = Outils.blipZone(donnees.centre, donnees.rayon, 1, 'Feu de forêt')
end)

RegisterNetEvent('vox_events:incendie:foyer', function(id, index, foyer)
    if incendie and incendie.id == id then
        incendie.foyers[index] = foyer
    end
end)

RegisterNetEvent('vox_events:incendie:maj', function(id, index)
    if not incendie or incendie.id ~= id or not incendie.foyers[index] then
        return
    end
    local foyer = incendie.foyers[index]
    foyer.etat = 'eteint'
    eteindreLocal(foyer)
end)

RegisterNetEvent('vox_events:incendie:fin', function(id)
    if incendie and incendie.id == id then
        nettoyer()
    end
end)

-- Hauteur du sol sous un foyer (on part de haut, on est en pleine nature). Pas de feu sur l'eau.
-- Renvoie 'ok', 'eau' (jamais de feu ici) ou nil (décor pas encore chargé : on réessaiera)
local function poserAuSol(foyer)
    local depart = (incendie.centre.z or 0.0) + 300.0
    local trouve, z = GetGroundZFor_3dCoord(foyer.x, foyer.y, depart, false)
    if not trouve then
        return nil
    end
    local eau, hauteurEau = GetWaterHeight(foyer.x, foyer.y, z)
    if eau and hauteurEau > z then
        return 'eau'
    end
    foyer.z = z
    return 'ok'
end

local function eteindre(index)
    incendie.occupe = true
    Outils.cacherAide('incendie')
    local id = incendie.id
    local reussi = lib.progressBar({
        duration = cfg.DureeExtinction * 1000,
        label = 'Extinction du foyer…',
        canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { dict = 'weapon@w_sp_jerrycan', clip = 'fire' },
    })
    if reussi and incendie and incendie.id == id then
        TriggerServerEvent('vox_events:incendie:eteindre', id, index)
    end
    if incendie then
        incendie.occupe = false
    end
end

CreateThread(function()
    while true do
        local attente = 1000
        if incendie then
            local ped = PlayerPedId()
            local joueur = GetEntityCoords(ped)
            local procheDuFeu = Outils.distance2D(joueur, incendie.centre) < 200.0
            local cible = nil
            for index, foyer in ipairs(incendie.foyers) do
                if foyer.etat == 'feu' then
                    if procheDuFeu and not foyer.feu and not foyer.horsSol then
                        local resultat = poserAuSol(foyer)
                        if resultat == 'ok' then
                            foyer.feu = StartScriptFire(foyer.x, foyer.y, foyer.z, 25, false)
                        elseif resultat == 'eau' then
                            foyer.horsSol = true
                        end
                    elseif not procheDuFeu and foyer.feu then
                        eteindreLocal(foyer)
                    end
                    if foyer.z and Outils.distance2D(joueur, foyer) < 4.5 then
                        cible = index
                    end
                end
            end
            if procheDuFeu then
                attente = 0
            end
            if cible and not incendie.occupe and not IsPedInAnyVehicle(ped, false) then
                Outils.afficherAide('incendie', '[E] Éteindre le foyer')
                if IsControlJustReleased(0, 38) then
                    eteindre(cible)
                end
            else
                Outils.cacherAide('incendie')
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
