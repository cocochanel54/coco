-- L'indic : on l'appelle avec un téléphone jetable pour acheter repérage et matériel

local indic = Config.Indic

exports.qbx_core:CreateUseableItem(indic.Telephone, function(source)
    TriggerClientEvent('vox_braquages:indic', source)
end)

RegisterNetEvent('vox_braquages:acheter', function(index)
    local src = source
    local article = type(index) == 'number' and indic.Articles[index]
    if not article or Outils.tropRapide(src, 'indic', 2) then
        return
    end
    if Outils.compter(src, indic.Telephone) < 1 then
        return
    end
    if article.Activite then
        local suffisant, requis = Outils.niveauOk(src, article.Activite)
        if not suffisant then
            return Outils.notifier(src, ('« T\'es pas encore assez connu pour ça. » (niveau %d requis, /reputation)'):format(requis or 0), 'error')
        end
    end
    if Outils.compter(src, indic.Paiement) < article.Prix then
        return Outils.notifier(src, ('L\'indic veut %d $ d\'argent sale pour ça. Reviens quand tu les auras.'):format(article.Prix), 'error')
    end
    if not Outils.peutPorter(src, article.Objet, 1) then
        return Outils.notifier(src, 'Tu n\'as plus de place sur toi.', 'error')
    end
    if not Outils.retirer(src, indic.Paiement, article.Prix) then
        return
    end
    if not Outils.donner(src, article.Objet, 1) then
        -- On rend l'argent si la livraison échoue
        Outils.donner(src, indic.Paiement, article.Prix)
        return Outils.notifier(src, 'L\'indic n\'a pas pu te livrer, réessaie.', 'error')
    end
    Outils.notifier(src, ('L\'indic t\'a fait livrer : %s. Ne parle de moi à personne.'):format(article.Label), 'success')
end)
