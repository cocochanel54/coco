-- Événements annoncés par le staff : un point sur la carte avec la description

local points = {}

RegisterNetEvent('vox_events:staff', function(evenement)
    if type(evenement) ~= 'table' or not evenement.position then
        return
    end
    Outils.supprimerBlips(points[evenement.id])
    local blip = Outils.blipPoint(evenement.position, 5, 'Événement : ' .. (evenement.texte or ''), false)
    SetBlipSprite(blip[1], 304)
    points[evenement.id] = blip
end)

RegisterNetEvent('vox_events:staffFin', function(id)
    Outils.supprimerBlips(points[id])
    points[id] = nil
end)

AddEventHandler('onResourceStop', function(ressource)
    if ressource == GetCurrentResourceName() then
        for _, blips in pairs(points) do
            Outils.supprimerBlips(blips)
        end
    end
end)
