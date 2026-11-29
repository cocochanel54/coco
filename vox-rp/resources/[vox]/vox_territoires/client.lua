-- Territoires (côté joueur) : commandes et message quand on entre sur un territoire

local function zoneActuelle()
    local p = GetEntityCoords(PlayerPedId())
    return GetNameOfZone(p.x, p.y, p.z)
end

RegisterCommand('territoire', function()
    TriggerServerEvent('vox_territoires:infos', zoneActuelle())
end, false)

RegisterCommand('revendiquer', function()
    TriggerServerEvent('vox_territoires:revendiquer', zoneActuelle())
end, false)

CreateThread(function()
    Wait(2000)
    TriggerEvent('chat:addSuggestion', '/territoire', 'Qui contrôle le quartier où tu es')
    TriggerEvent('chat:addSuggestion', '/territoires', 'Liste des quartiers contrôlés')
    TriggerEvent('chat:addSuggestion', '/revendiquer', 'Prendre le contrôle du quartier (chef de gang)')
end)

-- Petit message en entrant sur le territoire d'un gang
CreateThread(function()
    local derniere = nil
    while true do
        Wait(3000)
        local zone = zoneActuelle()
        if zone ~= derniere then
            derniere = zone
            local proprietaire = (GlobalState.voxTerritoires or {})[zone]
            if proprietaire and Config.Zones[zone] then
                lib.notify({
                    title = Config.Zones[zone],
                    description = ('Territoire de %s'):format(proprietaire),
                    type = 'inform',
                    icon = 'flag',
                    position = 'top',
                    duration = 4000,
                })
            end
        end
    end
end)
