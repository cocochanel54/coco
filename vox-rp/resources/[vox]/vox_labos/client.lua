-- Labos cachés (côté joueur) : entrée discrète, sortie, table de synthèse

local occupe = false
local aideActuelle = nil
local cuissonAnnulee = false

local function notifier(texte, genre)
    lib.notify({ title = 'Labo', description = texte, type = genre or 'inform', icon = 'flask', position = 'top' })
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

-- Téléportation, en reposant le joueur sur le sol si la position est un peu trop basse ou haute
local function teleporter(position)
    local ped = PlayerPedId()
    DoScreenFadeOut(400)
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
    local trouve, sol = GetGroundZFor_3dCoord(position.x, position.y, position.z + 2.0, false)
    if trouve and math.abs(sol - position.z) < 5.0 then
        SetEntityCoordsNoOffset(ped, position.x, position.y, sol + 1.0, false, false, false)
    end
    DoScreenFadeIn(400)
end

local function entrer(index)
    occupe = true
    cacherAide()
    local ok, message = lib.callback.await('vox_labos:entrer', false, index)
    if ok then
        if message then
            notifier(message, 'warning')
        end
        teleporter(Config.Labos[index].Interieur)
    else
        notifier(message or 'La porte ne s\'ouvre pas.', 'error')
    end
    occupe = false
end

---------------------------------------------------------------------------
-- Synthèse : mélange, chauffe, refroidissement, conditionnement
---------------------------------------------------------------------------

local function etape(duree, label, annulable)
    return lib.progressBar({
        duration = duree * 1000,
        label = label,
        canCancel = annulable ~= false,
        disable = { move = true, car = true, combat = true },
        anim = { scenario = 'PROP_HUMAN_BBQ' },
    })
end

local function cuisiner(index)
    occupe = true
    cacherAide()
    cuissonAnnulee = false
    local ok, reglages = lib.callback.await('vox_labos:commencer', false, index)
    if not ok then
        notifier(reglages or 'Impossible de cuisiner.', 'error')
        occupe = false
        return
    end

    notifier('Étape 1 : mélange les produits avec précision.')
    if etape(6, 'Mélange des produits…') and not lib.skillCheck(reglages.melange) then
        notifier('Mauvais dosage : la qualité baisse.', 'warning')
        TriggerServerEvent('vox_labos:erreur', index, 'melange')
    end
    Wait(300)

    if not cuissonAnnulee then
        notifier('Étape 2 : contrôle la température. Attention, ça peut mal tourner…')
        if etape(5, 'Chauffe…') and not lib.skillCheck(reglages.chauffe) then
            notifier('La température s\'emballe !', 'error')
            TriggerServerEvent('vox_labos:erreur', index, 'chauffe')
        end
        Wait(500)
    end

    if not cuissonAnnulee then
        etape(reglages.refroidissement, 'Refroidissement… ne touche à rien', false)
    end
    if not cuissonAnnulee and etape(6, 'Conditionnement…') then
        TriggerServerEvent('vox_labos:terminer', index)
    end
    occupe = false
end

RegisterNetEvent('vox_labos:explosion', function()
    cuissonAnnulee = true
    if lib.progressActive() then
        lib.cancelProgress()
    end
    local p = GetEntityCoords(PlayerPedId())
    AddExplosion(p.x + 1.0, p.y, p.z, 0, 0.3, true, false, 1.0)
    notifier('BOUM ! Le mélange a explosé. Sortez, ça va attirer du monde…', 'error')
end)

RegisterNetEvent('vox_labos:fumees', function()
    local ped = PlayerPedId()
    AnimpostfxPlay('DrugsMichaelAliensFight', 15000, false)
    ApplyDamageToPed(ped, 15, false)
    notifier('Fumées toxiques ! Tu tousses, tout tourne…', 'warning')
    SetTimeout(15000, function()
        AnimpostfxStop('DrugsMichaelAliensFight')
    end)
end)

---------------------------------------------------------------------------
-- Boucle : entrées (discrètes, sans marqueur), sorties, table de synthèse
---------------------------------------------------------------------------

CreateThread(function()
    while true do
        local attente = 1000
        local ped = PlayerPedId()
        local position = GetEntityCoords(ped)
        local texte, action, cible = nil, nil, nil

        if not occupe and not IsPedInAnyVehicle(ped, false) then
            for index, labo in ipairs(Config.Labos) do
                local entree = #(position - labo.Entree.xyz)
                local sortie = #(position - labo.Interieur.xyz)
                if entree < 15.0 or sortie < 40.0 then
                    attente = 0
                end
                if entree < 1.5 then
                    texte, action, cible = '[E] Entrer', 'entrer', index
                elseif sortie < 1.5 then
                    texte, action, cible = '[E] Sortir', 'sortir', index
                elseif labo.Type == 'synthese' and #(position - labo.Poste) < 2.0 then
                    texte, action, cible = '[E] Lancer une cuisson', 'cuisiner', index
                end
            end
        end

        if action then
            afficherAide(texte)
            if IsControlJustReleased(0, 38) then
                if action == 'entrer' then
                    entrer(cible)
                elseif action == 'sortir' then
                    cacherAide()
                    teleporter(Config.Labos[cible].Entree)
                else
                    cuisiner(cible)
                end
            end
        else
            cacherAide()
        end
        Wait(attente)
    end
end)

AddEventHandler('onResourceStop', function(ressource)
    if ressource == GetCurrentResourceName() then
        cacherAide()
    end
end)
