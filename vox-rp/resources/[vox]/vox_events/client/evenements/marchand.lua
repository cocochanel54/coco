-- Marchand mystère (côté joueur) : un PNJ sur le trottoir, menu pour acheter

local cfg = Config.Evenements.marchand
local marchand = nil

local function supprimerPed()
    if marchand and marchand.ped and DoesEntityExist(marchand.ped) then
        DeletePed(marchand.ped)
    end
    if marchand then
        marchand.ped = nil
    end
end

local function nettoyer()
    if not marchand then
        return
    end
    supprimerPed()
    Outils.supprimerBlips(marchand.blips)
    Outils.cacherAide('marchand')
    marchand = nil
end

RegisterNetEvent('vox_events:marchand:debut', function(donnees)
    nettoyer()
    marchand = donnees
    marchand.blips = Outils.blipZone(donnees.approx, 150.0, 27, 'Marchand mystère')
end)

RegisterNetEvent('vox_events:marchand:position', function(id, position, cap)
    if marchand and marchand.id == id then
        marchand.position, marchand.cap = position, cap
    end
end)

RegisterNetEvent('vox_events:marchand:fin', function(id)
    if marchand and marchand.id == id then
        nettoyer()
    end
end)

local function trouverEmplacement(approx)
    local z = Outils.sol(approx.x, approx.y, approx.z)
    local trouve, position = GetSafeCoordForPed(approx.x, approx.y, z, true, 16)
    if not trouve then
        return vector3(approx.x, approx.y, z)
    end
    return vector3(position.x, position.y, position.z)
end

local function creerPed()
    local hash = Outils.chargerModele(cfg.Modele) or Outils.chargerModele('s_m_y_dealer_01')
    if not hash then
        return
    end
    local p = marchand.position
    local ped = CreatePed(4, hash, p.x, p.y, p.z + 1.0, marchand.cap or 0.0, false, false)
    SetModelAsNoLongerNeeded(hash)
    SetEntityInvincible(ped, true)
    -- On le fige une fois posé au sol
    SetTimeout(1500, function()
        if DoesEntityExist(ped) then
            FreezeEntityPosition(ped, true)
        end
    end)
    SetBlockingOfNonTemporaryEvents(ped, true)
    TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_SMOKING', 0, true)
    marchand.ped = ped
end

local function ouvrirMenu()
    local id = marchand.id
    local stock = lib.callback.await('vox_events:marchand:stock', false, id)
    if not stock then
        return
    end
    local options = {
        { title = '« T\'as vu de la lumière ? Sois rapide. »', description = 'Argent sale uniquement.', icon = 'user-secret', readOnly = true },
    }
    for index, article in ipairs(cfg.Articles) do
        local reste = stock[index] or 0
        options[#options + 1] = {
            title = article.Label,
            description = reste > 0 and ('%d $ (encore %d)'):format(article.Prix, reste) or 'Épuisé',
            icon = article.Icone,
            disabled = reste <= 0,
            onSelect = function()
                TriggerServerEvent('vox_events:marchand:acheter', id, index)
            end,
        }
    end
    lib.registerContext({ id = 'vox_marchand', title = 'Marchand mystère', options = options })
    lib.showContext('vox_marchand')
end

CreateThread(function()
    while true do
        local attente = 1000
        if marchand then
            local ped = PlayerPedId()
            local joueur = GetEntityCoords(ped)
            if not marchand.position then
                if not marchand.placementDemande and Outils.distance2D(joueur, marchand.approx) < 150.0 then
                    marchand.placementDemande = true
                    TriggerServerEvent('vox_events:marchand:placer', marchand.id, trouverEmplacement(marchand.approx))
                end
            else
                local distance = #(joueur - marchand.position)
                if distance < 100.0 and not marchand.ped then
                    creerPed()
                elseif distance > 130.0 and marchand.ped then
                    supprimerPed()
                end
                if distance < 20.0 then
                    attente = 0
                end
                if distance < 2.5 and not IsPedInAnyVehicle(ped, false) then
                    Outils.afficherAide('marchand', '[E] Parler au marchand')
                    if IsControlJustReleased(0, 38) then
                        Outils.cacherAide('marchand')
                        ouvrirMenu()
                    end
                else
                    Outils.cacherAide('marchand')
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
