RegisterNUICallback('getConfig', function(_, cb)
    cb({
        MaxAccounts = Config.MaxAccounts or 3,
        IBANPrefix = Config.IBANPrefix or '',
        IBANLength = Config.IBANLength or 16,
        Framework = Config.Framework,
        SocietyEnabled = Config.SocietyEnabled,
    })
end)

RegisterNUICallback('getTranslations', function(_, cb)
    cb({})
end)

RegisterNUICallback('withdrawAmount', function(data, cb)
    local result = lib.callback.await('zyra_banking:server:WithdrawFromAccount', false, data)
    lib.notify({
        title = result.success and 'Éxito' or 'Error',
        description = result.message,
        type = result.success and 'success' or 'error',
        position = 'top-right',
        duration = 5000
    })
    cb(result.success)
end)

RegisterNUICallback('depositAmount', function(data, cb)
    local result = lib.callback.await('zyra_banking:server:DepositToAccount', false, data)
    lib.notify({
        title = result.success and 'Éxito' or 'Error',
        description = result.message,
        type = result.success and 'success' or 'error',
        position = 'top-right',
        duration = 5000
    })
    cb(result.success)
end)

RegisterNUICallback('transferAmount', function(data, cb)
    local result = lib.callback.await('zyra_banking:server:TransferFromAccount', false, data)
    lib.notify({
        title = result.success and 'Éxito' or 'Error',
        description = result.message,
        type = result.success and 'success' or 'error',
        position = 'top-right',
        duration = 5000
    })
    cb(result.success)
end)

RegisterNUICallback('renameAccount', function(data, cb)
    local result = lib.callback.await('zyra_banking:server:RenameAccount', false, data)
    lib.notify({
        title = result.success and 'Éxito' or 'Error',
        description = result.message,
        type = result.success and 'success' or 'error',
        position = 'top-right',
        duration = 5000
    })
    cb(result.success)
end)

RegisterNUICallback('loaded', function(_, cb)
    cb('ok')
end)

RegisterNUICallback('logout', function(_, cb)
    SetNuiFocus(false, false)
    IsInside = false
    cb('ok')
end)

RegisterNUICallback('selectAccount', function(data, cb)
    local transactions = lib.callback.await('zyra_banking:cb:setActiveAccount', false, data.accountId)
    cb(transactions)
end)

RegisterNUICallback('addUserToAccount', function(data, cb)
    local result = lib.callback.await('zyra_banking:server:addUserToAccount', false, data)
    lib.notify({
        title = result.success and 'Éxito' or 'Error',
        description = result.message,
        type = result.success and 'success' or 'error',
        position = 'top-right',
        duration = 5000
    })
    cb(result)
end)

RegisterNUICallback('convertAccountToShared', function(data, cb)
    local result = lib.callback.await('zyra_banking:server:ConvertAccountToShared', false, data)
    lib.notify({
        title = result.success and 'Éxito' or 'Error',
        description = result.message,
        type = result.success and 'success' or 'error',
        position = 'top-right',
        duration = 5000
    })
    cb(result.success)
end)

RegisterNUICallback('updateUserRole', function(data, cb)
    local result = lib.callback.await('zyra_banking:server:updateUserRole', false, data)
    lib.notify({
        title = result.success and 'Éxito' or 'Error',
        description = result.message,
        type = result.success and 'success' or 'error',
        position = 'top-right',
        duration = 5000
    })
    cb(result)
end)

RegisterNUICallback('removeUserFromAccount', function(data, cb)
    local result = lib.callback.await('zyra_banking:server:removeUserFromAccount', false, data)
    lib.notify({
        title = result.success and 'Éxito' or 'Error',
        description = result.message,
        type = result.success and 'success' or 'error',
        position = 'top-right',
        duration = 5000
    })
    cb(result)
end)
