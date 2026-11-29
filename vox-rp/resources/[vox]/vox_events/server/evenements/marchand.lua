-- Marchand mystère : il s'installe quelque part en ville avec un petit stock d'objets rares,
-- payé en argent sale, puis disparaît.

local cfg = Config.Evenements.marchand

local function donneesClient(instance)
    return {
        id = instance.id,
        lieu = instance.lieu,
        approx = instance.approx,
        position = instance.position,
        cap = instance.cap,
    }
end

Directeur.enregistrer({
    nom = 'marchand',
    titre = 'Marchand mystère',
    config = cfg,

    demarrer = function(instance)
        local lieu = Config.Lieux[math.random(#Config.Lieux)]
        local angle = math.random() * 2 * math.pi
        local ecart = math.random() * cfg.Ecart
        instance.lieu = lieu.nom
        instance.approx = vector3(lieu.coords.x + math.cos(angle) * ecart, lieu.coords.y + math.sin(angle) * ecart, lieu.coords.z)
        instance.position = nil
        instance.cap = math.random(0, 359) + 0.0
        instance.stock = {}
        for index, article in ipairs(cfg.Articles) do
            instance.stock[index] = article.Stock
        end
        TriggerClientEvent('vox_events:marchand:debut', -1, donneesClient(instance))
        Bridge.notifier(-1, {
            title = 'Rumeur',
            description = ('Un marchand pas très net s\'est installé du côté de %s. Il ne restera pas longtemps…'):format(lieu.nom),
            type = 'inform',
            icon = 'user-secret',
            duration = 12000,
        })
    end,

    arreter = function(instance)
        TriggerClientEvent('vox_events:marchand:fin', -1, instance.id)
    end,

    envoyerEtat = function(instance, src)
        TriggerClientEvent('vox_events:marchand:debut', src, donneesClient(instance))
    end,
})

RegisterNetEvent('vox_events:marchand:placer', function(id, position)
    local src = source
    local instance = Directeur.actif('marchand')
    position = Outils.vecteur(position)
    if not instance or instance.id ~= id or instance.position or not position then
        return
    end
    local joueur = Outils.positionJoueur(src)
    if Outils.distance2D(position, instance.approx) > 60.0 or not joueur or Outils.distance2D(joueur, position) > 300.0 then
        return
    end
    instance.position = position
    TriggerClientEvent('vox_events:marchand:position', -1, id, position, instance.cap)
end)

local function marchandProche(src, id)
    local instance = Directeur.actif('marchand')
    local joueur = Outils.positionJoueur(src)
    if not instance or instance.id ~= id or not instance.position or not joueur or Outils.distance2D(joueur, instance.position) > 4.0 then
        return nil
    end
    return instance
end

lib.callback.register('vox_events:marchand:stock', function(src, id)
    local instance = marchandProche(src, id)
    if not instance then
        return nil
    end
    return instance.stock
end)

local derniersAchats = {}

RegisterNetEvent('vox_events:marchand:acheter', function(id, index)
    local src = source
    local instance = marchandProche(src, id)
    local article = type(index) == 'number' and cfg.Articles[index]
    if not instance or not article then
        return
    end
    if (derniersAchats[src] or 0) > os.time() then
        return
    end
    derniersAchats[src] = os.time() + 2
    if (instance.stock[index] or 0) <= 0 then
        return Bridge.notifier(src, { title = 'Marchand', description = '« Plus rien, mon gars. Faut venir plus tôt. »', type = 'error' })
    end
    if not Bridge.retirerObjet(src, cfg.Paiement, article.Prix) then
        return Bridge.notifier(src, { title = 'Marchand', description = ('« C\'est %d $ en liquide sale, sinon rien. »'):format(article.Prix), type = 'error' })
    end
    if not Bridge.donnerObjet(src, article.Objet, 1) then
        Bridge.donnerObjet(src, cfg.Paiement, article.Prix)
        return Bridge.notifier(src, { title = 'Marchand', description = 'Tu n\'as plus de place sur toi.', type = 'error' })
    end
    instance.stock[index] = instance.stock[index] - 1
    Bridge.notifier(src, { title = 'Marchand', description = ('Tu as acheté : %s.'):format(article.Label), type = 'success', icon = 'bag-shopping' })
end)

AddEventHandler('playerDropped', function()
    derniersAchats[source] = nil
end)
