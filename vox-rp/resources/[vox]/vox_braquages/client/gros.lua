-- Gros braquages (côté joueur) : lancer, pirater, thermite, piller

local etats = {}          -- ['type:lieu'] = { etat, butins, finThermite }
local portesOuvertes = {} -- ['type:lieu'] = true quand la porte du coffre a été tournée chez ce joueur
local stock = {}          -- [objet] = quantité sur soi (mise à jour toutes les 2 s près d'une cible)
local occupe = false

RegisterNetEvent('vox_braquages:gros', function(nomType, lieu, donnees)
    local k = nomType .. ':' .. tostring(lieu)
    if donnees then
        if donnees.resteThermite then
            donnees.finThermite = GetGameTimer() + donnees.resteThermite * 1000
        end
        etats[k] = donnees
    else
        etats[k] = nil
        portesOuvertes[k] = nil
    end
end)

local function objetsUtiles(regle)
    local liste = { regle.Reperage, regle.Piratage.Objet }
    if regle.Porte then
        liste[#liste + 1] = regle.Porte.Objet
    end
    if regle.Outil then
        liste[#liste + 1] = regle.Outil
    end
    return liste
end

-- La porte du coffre (objet de la carte) pivote pour s'ouvrir
local function ouvrirPorte(regle, place, k)
    if portesOuvertes[k] or not regle.Porte then
        return
    end
    local c = place.Centre
    local porte = GetClosestObjectOfType(c.x, c.y, c.z, 6.0, GetHashKey(regle.Porte.Modele), false, false, false)
    if porte ~= 0 then
        FreezeEntityPosition(porte, true)
        SetEntityHeading(porte, (GetEntityHeading(porte) - 90.0) % 360)
        portesOuvertes[k] = true
    end
end

local function progression(duree, label, anim)
    return lib.progressBar({
        duration = duree * 1000,
        label = label,
        canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = anim,
    })
end

local actions = {}

function actions.lancer(nomType, lieu)
    TriggerServerEvent('vox_braquages:gros:lancer', nomType, lieu, Outils.descriptionCamera())
end

function actions.pirater(nomType, lieu)
    local ok, info = lib.callback.await('vox_braquages:gros:debutPiratage', false, nomType, lieu)
    if not ok then
        return Outils.notifier(info or 'Impossible.', 'error')
    end
    local reussi = lib.skillCheck(info)
    TriggerServerEvent('vox_braquages:gros:finPiratage', nomType, lieu, reussi == true)
end

function actions.thermite(nomType, lieu)
    if progression(5, 'Pose de la thermite…', { dict = 'anim@heists@ornate_bank@thermal_charge', clip = 'thermal_charge' }) then
        TriggerServerEvent('vox_braquages:gros:thermite', nomType, lieu)
    end
end

function actions.cellules(nomType, lieu, regle)
    if progression(regle.DureeCellules or 20, 'Tu forces les portes des cellules…', { dict = 'mini@repair', clip = 'fixing_a_ped' }) then
        TriggerServerEvent('vox_braquages:gros:cellules', nomType, lieu)
    end
end

function actions.piller(nomType, lieu, regle)
    if progression(regle.DureeButin, regle.TexteButin .. '…', regle.AnimButin) then
        TriggerServerEvent('vox_braquages:gros:piller', nomType, lieu)
    end
end

-- Quelle action est possible ici, et son texte d'aide
local function actionPossible(regle, place, etat, distance, position)
    if distance > place.Rayon then
        return nil
    end
    if etat and etat.etat == 'ouvert' and regle.Cellules and not etat.cellules and #(position - regle.Cellules) < 2.5 then
        return 'cellules', '[E] Forcer les cellules de garde à vue'
    end
    if not etat then
        if (stock[regle.Reperage] or 0) > 0 then
            return 'lancer', ('[E] Lancer le braquage de %s'):format(regle.Label)
        end
    elseif etat.etat == 'piratage' then
        if (stock[regle.Piratage.Objet] or 0) > 0 then
            return 'pirater', '[E] Pirater la sécurité (carte d\'accès)'
        end
    elseif etat.etat == 'porte' then
        if distance <= 2.5 and (stock[regle.Porte.Objet] or 0) > 0 then
            return 'thermite', '[E] Poser la thermite sur la porte du coffre'
        end
    elseif etat.etat == 'ouvert' and (etat.butins or 0) > 0 then
        if not regle.Outil or (stock[regle.Outil] or 0) > 0 then
            return 'piller', ('[E] %s (%d restant%s)'):format(regle.TexteButin, etat.butins, etat.butins > 1 and 's' or '')
        end
    end
    return nil
end

CreateThread(function()
    local prochainStock = 0
    while true do
        local attente = 1000
        local moi = PlayerPedId()
        local position = GetEntityCoords(moi)
        local action, texte, cible = nil, nil, nil

        for nomType, regle in pairs(Config.GrosBraquages) do
            for lieu, place in ipairs(regle.Lieux) do
                local distance = #(position - place.Centre)
                if distance < place.Rayon + 20.0 then
                    attente = 0
                    local k = nomType .. ':' .. lieu
                    local etat = etats[k]
                    if GetGameTimer() > prochainStock then
                        prochainStock = GetGameTimer() + 2000
                        for _, objet in ipairs(objetsUtiles(regle)) do
                            stock[objet] = Outils.compter(objet)
                        end
                    end
                    if etat and etat.etat == 'ouvert' then
                        ouvrirPorte(regle, place, k)
                    end
                    if etat and etat.etat == 'thermite' and etat.finThermite then
                        local reste = math.max(0, math.ceil((etat.finThermite - GetGameTimer()) / 1000))
                        Outils.dessinerTexte(('Thermite : la porte cède dans %d s'):format(reste))
                    end
                    if not action and not occupe and not IsPedInAnyVehicle(moi, false) then
                        action, texte = actionPossible(regle, place, etat, distance, position)
                        if action then
                            cible = { nomType = nomType, lieu = lieu, regle = regle }
                        end
                    end
                end
            end
        end

        if action then
            Outils.afficherAide(texte)
            if IsControlJustReleased(0, 38) then
                occupe = true
                Outils.cacherAide()
                actions[action](cible.nomType, cible.lieu, cible.regle)
                prochainStock = 0
                occupe = false
            end
        else
            Outils.cacherAide()
        end
        Wait(attente)
    end
end)
