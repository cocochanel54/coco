-- Économie (côté joueur) : la machine à blanchir

local cfgB = Config.Blanchiment
local aideAffichee = false
local occupe = false

local function notifier(texte, genre)
    lib.notify({ title = 'Blanchiment', description = texte, type = genre or 'inform', icon = 'sack-dollar', position = 'top' })
end

local function blanchir()
    occupe = true
    local ok, infos = lib.callback.await('vox_economie:infosBlanchiment', false)
    if not ok then
        notifier(infos or 'Impossible.', 'error')
        occupe = false
        return
    end
    if infos.reste < infos.minimum then
        notifier('Le groupe a atteint son plafond pour aujourd\'hui. Revenez demain.', 'error')
        occupe = false
        return
    end
    local maximum = math.min(infos.reste, infos.argentSale)
    if maximum < infos.minimum then
        notifier(('Il faut au moins %d $ d\'argent sale sur toi.'):format(infos.minimum), 'error')
        occupe = false
        return
    end
    local valeurs = lib.inputDialog('Blanchiment', {
        {
            type = 'number',
            label = 'Argent sale à blanchir',
            description = ('Frais : %d %%. Encore %d $ possibles aujourd\'hui pour le groupe.'):format(infos.frais, infos.reste),
            min = infos.minimum,
            max = maximum,
            default = maximum,
            required = true,
        },
    })
    if valeurs and valeurs[1] then
        local fini = lib.progressBar({
            duration = 8000,
            label = 'Tu glisses les billets dans le circuit…',
            canCancel = true,
            disable = { move = true, car = true, combat = true },
            anim = { dict = 'mini@repair', clip = 'fixing_a_ped' },
        })
        if fini then
            TriggerServerEvent('vox_economie:blanchir', valeurs[1])
        end
    end
    occupe = false
end

CreateThread(function()
    while true do
        local attente = 1000
        local distance = #(GetEntityCoords(PlayerPedId()) - cfgB.Position)
        if distance < 15.0 then
            attente = 0
        end
        if distance < cfgB.Rayon and not occupe then
            if not aideAffichee then
                aideAffichee = true
                lib.showTextUI('[E] Blanchir de l\'argent sale', { position = 'right-center' })
            end
            if IsControlJustReleased(0, 38) then
                aideAffichee = false
                lib.hideTextUI()
                blanchir()
            end
        elseif aideAffichee then
            aideAffichee = false
            lib.hideTextUI()
        end
        Wait(attente)
    end
end)

CreateThread(function()
    Wait(2000)
    TriggerEvent('chat:addSuggestion', '/reputation', 'Ta réputation criminelle et ce qu\'elle débloque')
end)
