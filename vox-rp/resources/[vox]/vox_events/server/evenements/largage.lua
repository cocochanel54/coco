-- Largage : un avion lâche une caisse dans la campagne. Le premier qui l'ouvre la garde.
-- La police est prévenue aussi : c'est la course.

local cfg = Config.Evenements.largage

local function donneesClient(instance)
    return {
        id = instance.id,
        lieu = instance.lieu,
        zone = instance.zone,
        rayon = cfg.RayonZone,
        approx = instance.approx,
        position = instance.position,
    }
end

local function donnerRecompense(src)
    local recompense = Outils.tirage(cfg.Recompenses)
    local quantite = recompense.quantite or 1
    if type(quantite) == 'table' then
        quantite = math.random(quantite[1], quantite[2])
    end
    if Bridge.donnerObjet(src, recompense.objet, quantite) then
        return ('%d x %s'):format(quantite, recompense.objet)
    end
    local montant = math.random(3000, 6000)
    Bridge.donnerArgent(src, montant, 'vox_events:largage')
    return Outils.argent(montant)
end

Directeur.enregistrer({
    nom = 'largage',
    titre = 'Largage',
    config = cfg,

    demarrer = function(instance)
        local lieu = cfg.Lieux[math.random(#cfg.Lieux)]
        local angle = math.random() * 2 * math.pi
        local ecart = math.random() * cfg.Ecart
        instance.lieu = lieu.nom
        instance.zone = lieu.coords
        instance.approx = vector3(lieu.coords.x + math.cos(angle) * ecart, lieu.coords.y + math.sin(angle) * ecart, lieu.coords.z)
        instance.position = nil
        instance.ouvert = false

        TriggerClientEvent('vox_events:largage:debut', -1, donneesClient(instance))
        local police = {}
        for _, id in ipairs(Bridge.joueursEnService('police')) do
            police[id] = true
            Bridge.notifier(id, {
                title = 'Largage suspect',
                description = ('Un avion non identifié a largué une cargaison près de %s. Récupérez-la avant les gangs !'):format(lieu.nom),
                type = 'warning',
                icon = 'plane',
                duration = 12000,
            })
        end
        for _, idTexte in ipairs(GetPlayers()) do
            local id = tonumber(idTexte)
            if not police[id] then
                Bridge.notifier(id, {
                    title = 'Largage',
                    description = ('Un avion vient de larguer une caisse près de %s. Premier arrivé, premier servi… les flics sont au courant.'):format(lieu.nom),
                    type = 'inform',
                    icon = 'parachute-box',
                    duration = 12000,
                })
            end
        end
    end,

    arreter = function(instance, raison)
        TriggerClientEvent('vox_events:largage:fin', -1, instance.id)
        if raison ~= 'fini' then
            Bridge.notifier(-1, {
                title = 'Largage',
                description = 'Personne n\'a récupéré la caisse… elle a disparu.',
                type = 'inform',
                icon = 'parachute-box',
            })
        end
    end,

    envoyerEtat = function(instance, src)
        TriggerClientEvent('vox_events:largage:debut', src, donneesClient(instance))
    end,
})

RegisterNetEvent('vox_events:largage:placer', function(id, position)
    local src = source
    local instance = Directeur.actif('largage')
    position = Outils.vecteur(position)
    if not instance or instance.id ~= id or instance.position or not position then
        return
    end
    local joueur = Outils.positionJoueur(src)
    if Outils.distance2D(position, instance.approx) > 120.0 or not joueur or Outils.distance2D(joueur, position) > 350.0 then
        return
    end
    instance.position = position
    TriggerClientEvent('vox_events:largage:position', -1, id, position)
end)

RegisterNetEvent('vox_events:largage:ouvrir', function(id)
    local src = source
    local instance = Directeur.actif('largage')
    if not instance or instance.id ~= id or not instance.position then
        return
    end
    if instance.ouvert then
        return Bridge.notifier(src, { title = 'Largage', description = 'Trop tard, la caisse est déjà vide !', type = 'error' })
    end
    local joueur = Outils.positionJoueur(src)
    if not joueur or Outils.distance2D(joueur, instance.position) > 3.0 or math.abs(joueur.z - instance.position.z) > 3.0 then
        return
    end
    instance.ouvert = true
    -- Un policier qui récupère la caisse la saisit (pas de butin, une prime)
    if Bridge.estEnService(src, 'police') then
        Bridge.donnerArgent(src, cfg.PrimeSaisie, 'vox_events:largage')
        Bridge.notifier(src, { title = 'Largage', description = ('Cargaison saisie. Prime : %s'):format(Outils.argent(cfg.PrimeSaisie)), type = 'success', icon = 'shield-halved' })
        Bridge.notifier(-1, { title = 'Largage', description = 'La police a saisi la cargaison.', type = 'inform', icon = 'parachute-box' })
    else
        local gain = donnerRecompense(src)
        Bridge.reputation(src, 'largage')
        Bridge.notifier(src, { title = 'Largage', description = ('Dans la caisse : %s'):format(gain), type = 'success', icon = 'box-open', duration = 10000 })
        Bridge.notifier(-1, { title = 'Largage', description = 'Quelqu\'un a récupéré la caisse.', type = 'inform', icon = 'parachute-box' })
    end
    Directeur.terminer('largage', 'fini')
end)
