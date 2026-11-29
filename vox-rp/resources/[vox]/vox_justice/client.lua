-- Justice (côté joueur) : cellule, prison, corvées, évasion

local peine = nil       -- { genre, fin, motif, position, evade }
local verifie = false
local blipsTravaux = {}
local aideAffichee = false
local occupe = false

local function notifier(texte, genre)
    lib.notify({ title = 'Justice', description = texte, type = genre or 'inform', icon = 'scale-balanced', position = 'top' })
end

local function teleporter(position)
    local ped = PlayerPedId()
    DoScreenFadeOut(500)
    while not IsScreenFadedOut() do
        Wait(0)
    end
    RequestCollisionAtCoord(position.x, position.y, position.z)
    SetEntityCoordsNoOffset(ped, position.x, position.y, position.z, false, false, false)
    SetEntityHeading(ped, position.w or 0.0)
    local limite = GetGameTimer() + 3000
    while not HasCollisionLoadedAroundEntity(ped) and GetGameTimer() < limite do
        Wait(0)
    end
    DoScreenFadeIn(500)
end

local function supprimerBlips()
    for _, blip in ipairs(blipsTravaux) do
        if DoesBlipExist(blip) then
            RemoveBlip(blip)
        end
    end
    blipsTravaux = {}
end

local function afficherBlipsTravaux()
    supprimerBlips()
    for _, lieu in ipairs(Config.Prison.Travaux) do
        local blip = AddBlipForCoord(lieu.x, lieu.y, lieu.z)
        SetBlipSprite(blip, 566)
        SetBlipScale(blip, 0.7)
        SetBlipColour(blip, 5)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName('Corvée')
        EndTextCommandSetBlipName(blip)
        blipsTravaux[#blipsTravaux + 1] = blip
    end
end

local function cacherAide()
    if aideAffichee then
        aideAffichee = false
        lib.hideTextUI()
    end
end

RegisterNetEvent('vox_justice:incarcerer', function(donnees)
    peine = {
        genre = donnees.genre,
        fin = GetGameTimer() + donnees.reste * 1000,
        motif = donnees.motif,
        position = donnees.position,
        evade = donnees.evade,
    }
    if not donnees.evade then
        RemoveAllPedWeapons(PlayerPedId(), true)
        teleporter(donnees.position)
    end
    if peine.genre == 'prison' then
        afficherBlipsTravaux()
    end
end)

RegisterNetEvent('vox_justice:maj', function(reste, evade)
    if peine then
        peine.fin = GetGameTimer() + reste * 1000
        peine.evade = evade
    end
end)

RegisterNetEvent('vox_justice:liberer', function(genre, surPlace)
    peine = nil
    supprimerBlips()
    cacherAide()
    if not surPlace then
        teleporter(genre == 'gav' and Config.GardeAVue.Sortie or Config.Prison.Sortie)
    end
end)

RegisterNetEvent('vox_justice:verifie', function()
    verifie = true
end)

-- Au chargement du personnage, on vérifie s'il reste une peine à purger
CreateThread(function()
    while not verifie do
        if NetworkIsPlayerActive(PlayerId()) then
            TriggerServerEvent('vox_justice:verifier')
        end
        Wait(5000)
    end
end)

local function dessinerTexte(texte)
    SetTextFont(4)
    SetTextScale(0.45, 0.45)
    SetTextColour(255, 200, 90, 255)
    SetTextOutline()
    SetTextCentre(true)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(texte)
    EndTextCommandDisplayText(0.5, 0.92)
end

local function tempsRestant()
    local secondes = math.max(0, math.ceil((peine.fin - GetGameTimer()) / 1000))
    return ('%d:%02d'):format(secondes // 60, secondes % 60)
end

local function faireCorvee(index)
    occupe = true
    cacherAide()
    local reussi = lib.progressBar({
        duration = Config.Prison.DureeTravail * 1000,
        label = 'Corvée en cours…',
        canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { dict = 'amb@world_human_maid_clean@', clip = 'base' },
    })
    if reussi then
        TriggerServerEvent('vox_justice:travail', index)
    end
    occupe = false
end

CreateThread(function()
    local prochainControle = 0
    while true do
        local attente = 500
        if peine then
            attente = 0
            local ped = PlayerPedId()
            local position = GetEntityCoords(ped)
            if peine.genre == 'gav' then
                dessinerTexte(('Garde à vue : %s'):format(tempsRestant()))
            elseif peine.evade then
                dessinerTexte('En cavale : la police te recherche')
            else
                dessinerTexte(('Prison : %s restantes (/peine)'):format(tempsRestant()))
            end

            -- Rester dans la cellule ou dans la prison
            if GetGameTimer() > prochainControle then
                prochainControle = GetGameTimer() + 1000
                if peine.genre == 'gav' then
                    if #(position - vector3(peine.position.x, peine.position.y, peine.position.z)) > Config.GardeAVue.RayonCellule then
                        teleporter(peine.position)
                    end
                elseif not peine.evade and #(position - Config.Prison.Centre) > Config.Prison.Rayon then
                    if Config.Prison.Evasion then
                        peine.evade = true
                        TriggerServerEvent('vox_justice:evasion')
                    else
                        teleporter(Config.Prison.Arrivee[1])
                    end
                end
            end

            -- Corvées
            local corvee = nil
            if peine.genre == 'prison' and not peine.evade and not occupe then
                for index, lieu in ipairs(Config.Prison.Travaux) do
                    if #(position - lieu) < 2.0 then
                        corvee = index
                        break
                    end
                end
            end
            if corvee then
                if not aideAffichee then
                    aideAffichee = true
                    lib.showTextUI('[E] Faire une corvée (moins de prison)', { position = 'right-center' })
                end
                if IsControlJustReleased(0, 38) then
                    faireCorvee(corvee)
                end
            else
                cacherAide()
            end
        end
        Wait(attente)
    end
end)

AddEventHandler('onResourceStop', function(ressource)
    if ressource == GetCurrentResourceName() then
        supprimerBlips()
        cacherAide()
    end
end)
