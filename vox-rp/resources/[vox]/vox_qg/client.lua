-- QG (côté joueur) : zone sur la carte des membres, coffre, message en entrant chez les autres

local mesQG = {}  -- [index] = true
local blips = {}
local aideAffichee = false

local function supprimerBlips()
    for _, blip in ipairs(blips) do
        if DoesBlipExist(blip) then
            RemoveBlip(blip)
        end
    end
    blips = {}
end

local function afficherBlips()
    supprimerBlips()
    for index in pairs(mesQG) do
        local qg = Config.QG[index]
        local zone = AddBlipForRadius(qg.Centre.x, qg.Centre.y, qg.Centre.z, qg.Rayon)
        SetBlipColour(zone, qg.Couleur or 1)
        SetBlipAlpha(zone, 90)
        local point = AddBlipForCoord(qg.Centre.x, qg.Centre.y, qg.Centre.z)
        SetBlipSprite(point, 437)
        SetBlipColour(point, qg.Couleur or 1)
        SetBlipAsShortRange(point, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(qg.Label)
        EndTextCommandSetBlipName(point)
        blips[#blips + 1] = zone
        blips[#blips + 1] = point
    end
end

-- On demande régulièrement ses QG (le gang peut changer)
CreateThread(function()
    while true do
        if NetworkIsPlayerActive(PlayerId()) then
            local liste = lib.callback.await('vox_qg:mesQG', false) or {}
            local nouveaux = {}
            for _, index in ipairs(liste) do
                nouveaux[index] = true
            end
            local change = false
            for index in pairs(nouveaux) do
                if not mesQG[index] then
                    change = true
                end
            end
            for index in pairs(mesQG) do
                if not nouveaux[index] then
                    change = true
                end
            end
            if change then
                mesQG = nouveaux
                afficherBlips()
            end
        end
        Wait(30000)
    end
end)

CreateThread(function()
    local dansQG = nil
    while true do
        local attente = 1000
        local position = GetEntityCoords(PlayerPedId())
        local coffre = nil
        local zoneActuelle = nil
        for index, qg in ipairs(Config.QG) do
            if #(position - qg.Centre) < qg.Rayon then
                zoneActuelle = index
            end
            if mesQG[index] and #(position - qg.Coffre) < 10.0 then
                attente = 0
                if #(position - qg.Coffre) < 1.8 then
                    coffre = qg
                end
            end
        end

        -- Message en entrant dans le QG d'un autre groupe
        if zoneActuelle ~= dansQG then
            dansQG = zoneActuelle
            if zoneActuelle and not mesQG[zoneActuelle] then
                lib.notify({
                    title = Config.QG[zoneActuelle].Label,
                    description = 'Tu n\'es pas chez toi ici…',
                    type = 'warning',
                    icon = 'house-flag',
                    position = 'top',
                    duration = 4000,
                })
            end
        end

        if coffre then
            if not aideAffichee then
                aideAffichee = true
                lib.showTextUI('[E] Ouvrir le coffre du QG', { position = 'right-center' })
            end
            if IsControlJustReleased(0, 38) then
                exports.ox_inventory:openInventory('stash', 'vox_qg_' .. coffre.Groupe)
            end
        elseif aideAffichee then
            aideAffichee = false
            lib.hideTextUI()
        end
        Wait(attente)
    end
end)

AddEventHandler('onResourceStop', function(ressource)
    if ressource == GetCurrentResourceName() then
        supprimerBlips()
        if aideAffichee then
            lib.hideTextUI()
        end
    end
end)
