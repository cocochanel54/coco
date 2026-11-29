-- Feu de forêt : plusieurs foyers dans une zone boisée. La police les éteint un par un.
-- Si personne ne s'en occupe, le feu se propage.

local cfg = Config.Evenements.incendie

local function nouveauFoyer(centre, distanceMax)
    local angle = math.random() * 2 * math.pi
    local distance = math.random() * distanceMax
    return { x = centre.x + math.cos(angle) * distance, y = centre.y + math.sin(angle) * distance, etat = 'feu' }
end

local function enFeu(instance)
    local n = 0
    for _, foyer in ipairs(instance.foyers) do
        if foyer.etat == 'feu' then
            n = n + 1
        end
    end
    return n
end

local function donneesClient(instance)
    return { id = instance.id, lieu = instance.lieu, centre = instance.centre, rayon = cfg.RayonFeu + 30.0, foyers = instance.foyers }
end

local function propager(instance)
    CreateThread(function()
        while Directeur.actif('incendie') == instance do
            Wait(cfg.Propagation * 1000)
            if Directeur.actif('incendie') ~= instance then
                return
            end
            if #instance.foyers < cfg.FoyersMax then
                -- Un nouveau foyer part d'un foyer encore en feu
                local sources = {}
                for _, foyer in ipairs(instance.foyers) do
                    if foyer.etat == 'feu' then
                        sources[#sources + 1] = foyer
                    end
                end
                if #sources > 0 then
                    local origine = sources[math.random(#sources)]
                    local foyer = nouveauFoyer(vector3(origine.x, origine.y, 0.0), 12.0)
                    instance.foyers[#instance.foyers + 1] = foyer
                    TriggerClientEvent('vox_events:incendie:foyer', -1, instance.id, #instance.foyers, foyer)
                end
            end
        end
    end)
end

Directeur.enregistrer({
    nom = 'incendie',
    titre = 'Feu de forêt',
    config = cfg,

    demarrer = function(instance)
        local lieu = cfg.Lieux[math.random(#cfg.Lieux)]
        instance.lieu = lieu.nom
        instance.centre = lieu.coords
        instance.foyers = {}
        for i = 1, cfg.FoyersDepart do
            instance.foyers[i] = nouveauFoyer(lieu.coords, cfg.RayonFeu)
        end
        TriggerClientEvent('vox_events:incendie:debut', -1, donneesClient(instance))
        Bridge.alerter({ 'police' }, {
            id = 'incendie' .. instance.id,
            coords = lieu.coords,
            titre = 'Feu de forêt',
            texte = ('Un incendie s\'est déclaré dans %s. Éteignez les foyers avant qu\'il ne se propage !'):format(lieu.nom),
            icone = 'fire',
            couleur = 1,
            duree = cfg.Duree * 60,
        })
        Bridge.notifier(-1, {
            title = 'Feu de forêt',
            description = ('Un incendie s\'est déclaré dans %s. Les forces de l\'ordre sont mobilisées, évitez le secteur.'):format(lieu.nom),
            type = 'warning',
            icon = 'fire',
            duration = 12000,
        })
        propager(instance)
    end,

    arreter = function(instance, raison)
        TriggerClientEvent('vox_events:incendie:fin', -1, instance.id)
        for _, id in ipairs(Bridge.joueursEnService('police')) do
            TriggerClientEvent('vox_events:alerteFin', id, 'incendie' .. instance.id)
        end
        if raison == 'fini' then
            Bridge.notifier(-1, {
                title = 'Feu de forêt',
                description = ('Le feu est maîtrisé dans %s. Bravo aux forces de l\'ordre !'):format(instance.lieu),
                type = 'success',
                icon = 'fire-extinguisher',
            })
        else
            Bridge.notifier(-1, {
                title = 'Feu de forêt',
                description = ('Les bombardiers d\'eau de l\'État ont fini par éteindre le feu dans %s, après de gros dégâts.'):format(instance.lieu),
                type = 'inform',
                icon = 'fire',
            })
        end
    end,

    envoyerEtat = function(instance, src)
        TriggerClientEvent('vox_events:incendie:debut', src, donneesClient(instance))
    end,
})

RegisterNetEvent('vox_events:incendie:eteindre', function(id, index)
    local src = source
    local instance = Directeur.actif('incendie')
    local foyer = instance and type(index) == 'number' and instance.foyers[index]
    if not instance or instance.id ~= id or not foyer or foyer.etat ~= 'feu' then
        return
    end
    local joueur = Outils.positionJoueur(src)
    if not joueur or Outils.distance2D(joueur, foyer) > 5.0 then
        return
    end
    local police = Bridge.estEnService(src, 'police')
    if not police and not (cfg.CivilsSansPolice and Bridge.compterEnService('police') == 0) then
        return Bridge.notifier(src, { title = 'Feu de forêt', description = 'Recule, la police s\'en occupe !', type = 'error' })
    end
    foyer.etat = 'eteint'
    TriggerClientEvent('vox_events:incendie:maj', -1, instance.id, index)
    if police then
        Bridge.donnerArgent(src, cfg.Prime, 'vox_events:incendie')
        Bridge.notifier(src, { title = 'Feu de forêt', description = ('Foyer éteint. Prime : %s'):format(Outils.argent(cfg.Prime)), type = 'success', icon = 'fire-extinguisher' })
    end
    if enFeu(instance) == 0 then
        Directeur.terminer('incendie', 'fini')
    end
end)
