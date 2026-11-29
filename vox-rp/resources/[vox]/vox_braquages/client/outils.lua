-- Outils partagés par les braquages (côté joueur)

Outils = {}

function Outils.notifier(texte, genre)
    lib.notify({ title = 'Braquage', description = texte, type = genre or 'inform', icon = 'gun', position = 'top' })
end

function Outils.chargerModele(nom)
    local hash = GetHashKey(nom)
    if not IsModelInCdimage(hash) then
        return nil
    end
    RequestModel(hash)
    local limite = GetGameTimer() + 5000
    while not HasModelLoaded(hash) do
        if GetGameTimer() > limite then
            return nil
        end
        Wait(0)
    end
    return hash
end

function Outils.chargerAnim(dictionnaire)
    RequestAnimDict(dictionnaire)
    local limite = GetGameTimer() + 2000
    while not HasAnimDictLoaded(dictionnaire) and GetGameTimer() < limite do
        Wait(0)
    end
    return HasAnimDictLoaded(dictionnaire)
end

-- Ce que voient les caméras : homme ou femme, masqué ou non
function Outils.descriptionCamera()
    local ped = PlayerPedId()
    local homme = IsPedMale(ped)
    if GetPedDrawableVariation(ped, 1) ~= 0 then
        return homme and 'un homme masqué' or 'une femme masquée'
    end
    return homme and 'un homme à visage découvert' or 'une femme à visage découvert'
end

function Outils.compter(objet)
    local ok, nombre = pcall(function()
        return exports.ox_inventory:Search('count', objet)
    end)
    return ok and type(nombre) == 'number' and nombre or 0
end

function Outils.dessinerTexte(texte)
    SetTextFont(4)
    SetTextScale(0.5, 0.5)
    SetTextColour(255, 90, 90, 255)
    SetTextOutline()
    SetTextCentre(true)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(texte)
    EndTextCommandDisplayText(0.5, 0.86)
end

-- Texte d'aide « [E] ... » : un seul à la fois
local aideActuelle = nil

function Outils.afficherAide(texte)
    if aideActuelle ~= texte then
        aideActuelle = texte
        lib.showTextUI(texte, { position = 'right-center' })
    end
end

function Outils.cacherAide()
    if aideActuelle then
        aideActuelle = nil
        lib.hideTextUI()
    end
end

-- À l'arrivée, on récupère les braquages en cours
CreateThread(function()
    while not NetworkIsPlayerActive(PlayerId()) do
        Wait(500)
    end
    Wait(5000)
    TriggerServerEvent('vox_braquages:demanderEtat')
end)

AddEventHandler('onResourceStop', function(ressource)
    if ressource == GetCurrentResourceName() then
        Outils.cacherAide()
    end
end)
