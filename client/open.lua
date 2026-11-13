function OpenZyraBank()
    if IsInside then return end
    if not Internal.isPlayerLoaded or not Internal.isPlayerLoaded() then
        lib.notify({ title = 'Banco', description = 'Personaje no cargado', type = 'error' })
        return
    end

    local data = lib.callback.await('zyra_banking:cb:getManagementData', false)
    if not data then
        lib.notify({ title = 'Banco', description = 'No se pudo abrir el banco', type = 'error' })
        return
    end
    data.cid = Internal.GetPlayerIdentifier()

    SendNUIMessage({
        action = 'openBankManager',
        data = data
    })
    SetNuiFocus(true, true)
    IsInside = true
end
