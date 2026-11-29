-- Trafic d'armes (côté joueur) : menu du fournisseur, caisses à récupérer, atelier

local livraisons = {} -- [id] = { approx, position, blips, objet }
local occupe = false
local aideActuelle = nil

local function notifier(texte, genre)
    lib.notify({ title = 'Fournisseur', description = texte, type = genre or 'inform', icon = 'gun', position = 'top' })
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

---------------------------------------------------------------------------
-- Le fournisseur (ouvert depuis le menu de l'indic)
---------------------------------------------------------------------------

AddEventHandler('vox_armes:fournisseur', function()
    local ok, infos = lib.callback.await('vox_armes:catalogue', false)
    if not ok then
        return notifier(infos or 'Pas de réponse.', 'error')
    end
    local options = {
        {
            title = '« Qu\'est-ce qu\'il te faut ? »',
            description = infos.attente > 0 and ('Prochaine commande possible dans %d min.'):format(math.ceil(infos.attente / 60))
                or 'Paiement d\'avance, en argent sale. Je te dirai où récupérer la caisse.',
            icon = 'user-secret',
            readOnly = true,
        },
    }
    for index, commande in ipairs(infos.commandes) do
        options[#options + 1] = {
            title = commande.Label,
            description = ('%d pièces pour %d $'):format(commande.Quantite, commande.Prix),
            icon = commande.Icone,
            disabled = infos.attente > 0,
            onSelect = function()
                TriggerServerEvent('vox_armes:commander', index)
            end,
        }
    end
    lib.registerContext({ id = 'vox_armes_fournisseur', title = 'Fournisseur d\'armes', options = options })
    lib.showContext('vox_armes_fournisseur')
end)

---------------------------------------------------------------------------
-- Livraisons
---------------------------------------------------------------------------

local function supprimerCaisse(livraison)
    if livraison.objet and DoesEntityExist(livraison.objet) then
        DeleteObject(livraison.objet)
    end
    livraison.objet = nil
end

RegisterNetEvent('vox_armes:livraison', function(donnees)
    local livraison = livraisons[donnees.id] or {}
    livraison.approx = donnees.approx
    local blip = AddBlipForRadius(donnees.approx.x, donnees.approx.y, donnees.approx.z, 60.0)
    SetBlipColour(blip, 1)
    SetBlipAlpha(blip, 120)
    local point = AddBlipForCoord(donnees.approx.x, donnees.approx.y, donnees.approx.z)
    SetBlipColour(point, 1)
    SetBlipRoute(point, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName('Livraison')
    EndTextCommandSetBlipName(point)
    livraison.blips = { blip, point }
    livraisons[donnees.id] = livraison
end)

RegisterNetEvent('vox_armes:caisse', function(id, position)
    livraisons[id] = livraisons[id] or {}
    livraisons[id].position = position
end)

RegisterNetEvent('vox_armes:fin', function(id)
    local livraison = livraisons[id]
    if not livraison then
        return
    end
    supprimerCaisse(livraison)
    for _, blip in ipairs(livraison.blips or {}) do
        if DoesBlipExist(blip) then
            RemoveBlip(blip)
        end
    end
    livraisons[id] = nil
end)

local function trouverEmplacement(approx)
    local trouve, z = GetGroundZFor_3dCoord(approx.x, approx.y, approx.z + 50.0, false)
    z = trouve and z or approx.z
    local ok, position = GetSafeCoordForPed(approx.x, approx.y, z, false, 0)
    if ok then
        return vector3(position.x, position.y, position.z)
    end
    return vector3(approx.x, approx.y, z)
end

local function creerCaisse(livraison)
    local hash = GetHashKey('prop_box_ammo04a')
    if not IsModelInCdimage(hash) then
        hash = GetHashKey('prop_box_wood02a_pu')
    end
    RequestModel(hash)
    local limite = GetGameTimer() + 3000
    while not HasModelLoaded(hash) and GetGameTimer() < limite do
        Wait(0)
    end
    local p = livraison.position
    local objet = CreateObject(hash, p.x, p.y, p.z, false, false, false)
    PlaceObjectOnGroundProperly(objet)
    FreezeEntityPosition(objet, true)
    SetModelAsNoLongerNeeded(hash)
    livraison.objet = objet
end

local function recuperer(id)
    occupe = true
    cacherAide()
    local reussi = lib.progressBar({
        duration = Config.DureeRecuperation * 1000,
        label = 'Tu ouvres la caisse…',
        canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { dict = 'mini@repair', clip = 'fixing_a_ped' },
    })
    if reussi then
        TriggerServerEvent('vox_armes:recuperer', id)
    end
    occupe = false
end

---------------------------------------------------------------------------
-- Atelier
---------------------------------------------------------------------------

local function assembler(indexAtelier, indexRecette)
    occupe = true
    local ok, infos = lib.callback.await('vox_armes:debutAssemblage', false, indexAtelier, indexRecette)
    if not ok then
        notifier(infos or 'Impossible.', 'error')
        occupe = false
        return
    end
    local fini = lib.progressBar({
        duration = infos.duree * 1000,
        label = 'Assemblage…',
        canCancel = false,
        disable = { move = true, car = true, combat = true },
        anim = { dict = 'mini@repair', clip = 'fixing_a_ped' },
    })
    local reussi = fini and lib.skillCheck(infos.difficulte) or false
    TriggerServerEvent('vox_armes:finAssemblage', reussi == true)
    occupe = false
end

local function menuAtelier(indexAtelier)
    local options = {}
    for index, recette in ipairs(Config.Recettes) do
        local besoin = {}
        for objet, quantite in pairs(recette.Pieces) do
            besoin[#besoin + 1] = ('%d %s'):format(quantite, Config.NomsPieces[objet] or objet)
        end
        options[#options + 1] = {
            title = recette.Label,
            description = table.concat(besoin, ' + '),
            icon = 'screwdriver-wrench',
            onSelect = function()
                assembler(indexAtelier, index)
            end,
        }
    end
    lib.registerContext({ id = 'vox_armes_atelier', title = 'Atelier', options = options })
    lib.showContext('vox_armes_atelier')
end

---------------------------------------------------------------------------
-- Boucle principale
---------------------------------------------------------------------------

CreateThread(function()
    while true do
        local attente = 1000
        local ped = PlayerPedId()
        local position = GetEntityCoords(ped)
        local texte, action, cible = nil, nil, nil

        for id, livraison in pairs(livraisons) do
            if livraison.approx and not livraison.position and not livraison.placementDemande and #(position - livraison.approx) < 150.0 then
                livraison.placementDemande = true
                TriggerServerEvent('vox_armes:placer', id, trouverEmplacement(livraison.approx))
            end
            if livraison.position then
                local distance = #(position - livraison.position)
                if distance < 100.0 and not livraison.objet then
                    creerCaisse(livraison)
                elseif distance > 130.0 and livraison.objet then
                    supprimerCaisse(livraison)
                end
                if distance < 20.0 then
                    attente = 0
                end
                if distance < 2.5 then
                    texte, action, cible = '[E] Récupérer la caisse', 'recuperer', id
                end
            end
        end

        for index, atelier in ipairs(Config.Ateliers) do
            local distance = #(position - atelier.Position)
            if distance < 15.0 then
                attente = 0
            end
            if distance < atelier.Rayon then
                texte, action, cible = '[E] Atelier d\'armes', 'atelier', index
            end
        end

        if action and not occupe and not IsPedInAnyVehicle(ped, false) then
            afficherAide(texte)
            if IsControlJustReleased(0, 38) then
                cacherAide()
                if action == 'recuperer' then
                    recuperer(cible)
                else
                    menuAtelier(cible)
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
    for id in pairs(livraisons) do
        TriggerEvent('vox_armes:fin', id)
    end
    cacherAide()
end)
