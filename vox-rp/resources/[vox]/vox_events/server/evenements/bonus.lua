-- Soirée bonus : pendant un moment, la rue paie plus cher ou les plants donnent plus.
-- Les autres ressources lisent GlobalState.voxBonus = { genre, multiplicateur }.

local cfg = Config.Evenements.bonus

Directeur.enregistrer({
    nom = 'bonus',
    titre = 'Soirée bonus',
    config = cfg,

    demarrer = function(instance)
        local choix = cfg.Genres[math.random(#cfg.Genres)]
        instance.genre = choix.genre
        GlobalState.voxBonus = { genre = choix.genre, multiplicateur = choix.multiplicateur, titre = choix.titre }
        Bridge.notifier(-1, {
            title = choix.titre,
            description = choix.texte,
            type = 'success',
            icon = 'star',
            duration = 12000,
        })
    end,

    arreter = function()
        GlobalState.voxBonus = false
        Bridge.notifier(-1, {
            title = 'Fin du bonus',
            description = 'Le bonus de la soirée est terminé.',
            type = 'inform',
            icon = 'star',
        })
    end,
})

GlobalState.voxBonus = false
