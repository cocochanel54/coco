-- L'indic (côté joueur) : menu qui s'ouvre quand on utilise le téléphone jetable

RegisterNetEvent('vox_braquages:indic', function()
    local options = {
        {
            title = '« Qu\'est-ce que tu veux ? Fais vite. »',
            description = 'Paiement en argent sale uniquement.',
            icon = 'user-secret',
            readOnly = true,
        },
    }
    for index, article in ipairs(Config.Indic.Articles) do
        options[#options + 1] = {
            title = article.Label,
            description = ('%d $ d\'argent sale'):format(article.Prix),
            icon = article.Icone,
            onSelect = function()
                TriggerServerEvent('vox_braquages:acheter', index)
            end,
        }
    end
    if GetResourceState('vox_armes') == 'started' then
        options[#options + 1] = {
            title = 'Contacter le fournisseur d\'armes',
            description = '« J\'ai un numéro. Mais tu ne l\'as pas eu par moi. »',
            icon = 'gun',
            onSelect = function()
                TriggerEvent('vox_armes:fournisseur')
            end,
        }
    end
    options[#options + 1] = {
        title = 'Et une carte d\'accès ?',
        description = '« Ça, je n\'en vends pas. Trouve-la toi-même. »',
        icon = 'id-card',
        readOnly = true,
    }
    lib.registerContext({ id = 'vox_indic', title = 'Indic', options = options })
    lib.showContext('vox_indic')
end)
