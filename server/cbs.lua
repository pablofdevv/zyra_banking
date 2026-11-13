local function ok(msg)
    return { success = true, message = msg or 'OK' }
end

local function fail(msg)
    return { success = false, message = msg or 'Error' }
end

local function moneyAmount(value)
    local n = tonumber(value)
    if not n or n <= 0 then return nil end
    return math.floor(n + 0.5)
end

lib.callback.register('zyra_banking:cb:getManagementData', function(source)
    local cid = Internal.GetCitizenId(source)
    if not cid then return { accounts = {}, activeAccount = nil, cid = '' } end
    return Accounts.FormatForNui(cid, source)
end)

lib.callback.register('zyra_banking:cb:setActiveAccount', function(source, accountId)
    local cid = Internal.GetCitizenId(source)
    if not cid then return {} end
    local can = Accounts.PlayerCanAccess(cid, accountId, nil, source)
    if not can then return {} end
    return Accounts.GetTransactions(accountId)
end)

lib.callback.register('zyra_banking:server:DepositToAccount', function(source, data)
    local cid = Internal.GetCitizenId(source)
    if not cid then return fail('Jugador no válido') end
    local amount = moneyAmount(data and data.amount)
    local accountId = data and data.accountId
    if not amount or not accountId then return fail('Datos inválidos') end

    local can, row = Accounts.PlayerCanAccess(cid, accountId, { 'manager', 'operator' }, source)
    if row and row.owner == cid then can = true end
    if Accounts.IsSocietyAccount(accountId) and Internal.IsBoss(source) then can = true end
    if not can or not row then return fail('Sin permiso para depositar') end

    if Internal.GetCash(source) < amount then
        return fail('No tienes suficiente efectivo')
    end
    if not Internal.RemoveCash(source, amount, 'zyra-banking-deposit') then
        return fail('No se pudo retirar el efectivo')
    end

    if Config.SyncDefaultWithPlayerBank and Accounts.IsDefaultPersonal(row) then
        if not Internal.AddBank(source, amount, 'zyra-banking-deposit') then
            Internal.AddCash(source, amount, 'zyra-banking-refund')
            return fail('No se pudo ingresar al banco')
        end
        local bank = Internal.GetBank(source)
        MySQL.update.await('UPDATE zyra_banking_accounts SET balance = ? WHERE id = ?', { bank, accountId })
    else
        MySQL.update.await('UPDATE zyra_banking_accounts SET balance = balance + ? WHERE id = ?', { amount, accountId })
    end

    Accounts.AddTransaction(accountId, 'deposit', amount, 'Depósito', row.name)
    return ok(('Depositados $%s'):format(amount))
end)

lib.callback.register('zyra_banking:server:WithdrawFromAccount', function(source, data)
    local cid = Internal.GetCitizenId(source)
    if not cid then return fail('Jugador no válido') end
    local amount = moneyAmount(data and data.amount)
    local accountId = data and data.accountId
    if not amount or not accountId then return fail('Datos inválidos') end

    local can, row = Accounts.PlayerCanAccess(cid, accountId, { 'manager', 'operator' }, source)
    if row and row.owner == cid then can = true end
    if Accounts.IsSocietyAccount(accountId) and Internal.IsBoss(source) then can = true end
    if not can or not row then return fail('Sin permiso para retirar') end

    local balance = tonumber(row.balance) or 0
    if Config.SyncDefaultWithPlayerBank and Accounts.IsDefaultPersonal(row) then
        balance = Internal.GetBank(source) or 0
    end
    if balance < amount then return fail('Saldo insuficiente') end

    if Config.SyncDefaultWithPlayerBank and Accounts.IsDefaultPersonal(row) then
        if not Internal.RemoveBank(source, amount, 'zyra-banking-withdraw') then
            return fail('No se pudo retirar del banco')
        end
        if not Internal.AddCash(source, amount, 'zyra-banking-withdraw') then
            Internal.AddBank(source, amount, 'zyra-banking-refund')
            return fail('No se pudo añadir el efectivo')
        end
        local bank = Internal.GetBank(source)
        MySQL.update.await('UPDATE zyra_banking_accounts SET balance = ? WHERE id = ?', { bank, accountId })
    else
        MySQL.update.await('UPDATE zyra_banking_accounts SET balance = balance - ? WHERE id = ?', { amount, accountId })
        if not Internal.AddCash(source, amount, 'zyra-banking-withdraw') then
            MySQL.update.await('UPDATE zyra_banking_accounts SET balance = balance + ? WHERE id = ?', { amount, accountId })
            return fail('No se pudo añadir el efectivo')
        end
    end

    Accounts.AddTransaction(accountId, 'withdrawal', amount, 'Retiro', row.name)
    return ok(('Retirados $%s'):format(amount))
end)

lib.callback.register('zyra_banking:server:TransferFromAccount', function(source, data)
    local cid = Internal.GetCitizenId(source)
    if not cid then return fail('Jugador no válido') end
    local amount = moneyAmount(data and data.amount)
    local fromId = data and data.accountId
    local toId = data and data.toAccount
    local detail = (data and data.detail) or 'Transferencia'
    if not amount or not fromId or not toId or toId == '' then return fail('Datos inválidos') end
    if fromId == toId then return fail('No puedes transferir a la misma cuenta') end

    local can, fromRow = Accounts.PlayerCanAccess(cid, fromId, { 'manager', 'operator' }, source)
    if fromRow and fromRow.owner == cid then can = true end
    if Accounts.IsSocietyAccount(fromId) and Internal.IsBoss(source) then can = true end
    if not can or not fromRow then return fail('Sin permiso para transferir') end

    local balance = tonumber(fromRow.balance) or 0
    if Config.SyncDefaultWithPlayerBank and Accounts.IsDefaultPersonal(fromRow) then
        balance = Internal.GetBank(source) or 0
    end
    if balance < amount then return fail('Saldo insuficiente') end

    local toRow = MySQL.single.await('SELECT * FROM zyra_banking_accounts WHERE id = ?', { toId })
    if not toRow then return fail('Cuenta destino no encontrada') end

    if Config.SyncDefaultWithPlayerBank and Accounts.IsDefaultPersonal(fromRow) then
        if not Internal.RemoveBank(source, amount, 'zyra-banking-transfer') then
            return fail('No se pudo retirar del banco')
        end
        local bank = Internal.GetBank(source)
        MySQL.update.await('UPDATE zyra_banking_accounts SET balance = ? WHERE id = ?', { bank, fromId })
    else
        MySQL.update.await('UPDATE zyra_banking_accounts SET balance = balance - ? WHERE id = ?', { amount, fromId })
    end

    if Config.SyncDefaultWithPlayerBank and Accounts.IsDefaultPersonal(toRow) then
        local targetSrc = Internal.GetSourceByCitizenId(toRow.owner)
        if targetSrc then
            Internal.AddBank(targetSrc, amount, 'zyra-banking-transfer')
            local bank = Internal.GetBank(targetSrc)
            MySQL.update.await('UPDATE zyra_banking_accounts SET balance = ? WHERE id = ?', { bank, toId })
        else
            MySQL.update.await('UPDATE zyra_banking_accounts SET balance = balance + ? WHERE id = ?', { amount, toId })
        end
    else
        MySQL.update.await('UPDATE zyra_banking_accounts SET balance = balance + ? WHERE id = ?', { amount, toId })
    end

    Accounts.AddTransaction(fromId, 'transfer_out', amount, detail, fromRow.name)
    Accounts.AddTransaction(toId, 'deposit', amount, detail, toRow.name)
    return ok(('Transferidos $%s'):format(amount))
end)

lib.callback.register('zyra_banking:server:RenameAccount', function(source, data)
    local cid = Internal.GetCitizenId(source)
    if not cid then return fail('Jugador no válido') end
    local accountId = data and data.accountId
    local newName = data and data.newName
    if not accountId or not newName or newName == '' then return fail('Nombre inválido') end
    if Accounts.IsSocietyAccount(accountId) then return fail('No puedes renombrar la cuenta de sociedad') end
    newName = tostring(newName):sub(1, 64)

    local row = MySQL.single.await('SELECT * FROM zyra_banking_accounts WHERE id = ?', { accountId })
    if not row or row.owner ~= cid then return fail('Solo el dueño puede renombrar') end

    MySQL.update.await('UPDATE zyra_banking_accounts SET name = ? WHERE id = ?', { newName, accountId })
    return ok('Cuenta renombrada')
end)

lib.callback.register('zyra_banking:server:ConvertAccountToShared', function(source, data)
    local cid = Internal.GetCitizenId(source)
    if not cid then return fail('Jugador no válido') end
    local accountId = data and data.accountId
    if Accounts.IsSocietyAccount(accountId) then return fail('La sociedad ya es compartida') end
    local row = MySQL.single.await('SELECT * FROM zyra_banking_accounts WHERE id = ?', { accountId })
    if not row or row.owner ~= cid then return fail('Solo el dueño puede compartirla') end

    MySQL.update.await(
        'UPDATE zyra_banking_accounts SET shared = 1, type = ? WHERE id = ?',
        { 'shared', accountId }
    )
    return ok('Cuenta convertida a compartida')
end)

lib.callback.register('zyra_banking:server:addUserToAccount', function(source, data)
    local cid = Internal.GetCitizenId(source)
    if not cid then return fail('Jugador no válido') end
    local accountId = data and data.accountId
    local targetSrc = tonumber(data and data.playerId)
    local permission = (data and data.permission) or 'contributor'
    if not accountId or not targetSrc then return fail('Datos inválidos') end
    if Accounts.IsSocietyAccount(accountId) then return fail('Usa el menú de jefe para la sociedad') end

    local row = MySQL.single.await('SELECT * FROM zyra_banking_accounts WHERE id = ?', { accountId })
    if not row or row.owner ~= cid then return fail('Solo el dueño puede añadir miembros') end
    if row.shared ~= 1 then return fail('Convierte la cuenta a compartida primero') end

    local targetCid = Internal.GetCitizenId(targetSrc)
    if not targetCid then return fail('Jugador destino no conectado') end
    if targetCid == cid then return fail('Ya eres el dueño') end

    local name = Internal.GetPlayerName(targetSrc)
    MySQL.insert.await(
        'INSERT INTO zyra_banking_members (account_id, citizenid, name, role) VALUES (?, ?, ?, ?) ON DUPLICATE KEY UPDATE name = VALUES(name), role = VALUES(role)',
        { accountId, targetCid, name, permission }
    )

    return {
        success = true,
        message = 'Usuario añadido',
        userData = {
            citizenid = targetCid,
            name = name,
            role = permission,
        }
    }
end)

lib.callback.register('zyra_banking:server:updateUserRole', function(source, data)
    local cid = Internal.GetCitizenId(source)
    if not cid then return fail('Jugador no válido') end
    local accountId = data and data.accountId
    local targetCid = data and data.citizenId
    local role = data and data.role
    if not accountId or not targetCid or not role then return fail('Datos inválidos') end
    if Accounts.IsSocietyAccount(accountId) then return fail('No disponible en sociedad') end

    local row = MySQL.single.await('SELECT * FROM zyra_banking_accounts WHERE id = ?', { accountId })
    if not row or row.owner ~= cid then return fail('Solo el dueño puede cambiar roles') end

    local affected = MySQL.update.await(
        'UPDATE zyra_banking_members SET role = ? WHERE account_id = ? AND citizenid = ?',
        { role, accountId, targetCid }
    )
    if not affected or affected < 1 then return fail('Miembro no encontrado') end
    return ok('Rol actualizado')
end)

lib.callback.register('zyra_banking:server:removeUserFromAccount', function(source, data)
    local cid = Internal.GetCitizenId(source)
    if not cid then return fail('Jugador no válido') end
    local accountId = data and data.accountId
    local targetCid = data and data.citizenId
    if not accountId or not targetCid then return fail('Datos inválidos') end
    if Accounts.IsSocietyAccount(accountId) then return fail('No disponible en sociedad') end

    local row = MySQL.single.await('SELECT * FROM zyra_banking_accounts WHERE id = ?', { accountId })
    if not row or row.owner ~= cid then return fail('Solo el dueño puede expulsar') end

    MySQL.update.await(
        'DELETE FROM zyra_banking_members WHERE account_id = ? AND citizenid = ?',
        { accountId, targetCid }
    )
    return ok('Usuario eliminado')
end)

print('[^2zyra_banking^0] Callbacks registrados')


lib.callback.register('zyra_banking:server:CreateAccount', function(source, data)
    local cid = Internal.GetCitizenId(source)
    if not cid then return { success = false, message = 'Jugador no válido' } end
    local name = data and data.name or 'Nueva cuenta'
    local theme = data and data.theme or 'blue'
    local id, err = Accounts.CreatePersonal(cid, name, theme)
    if not id then return { success = false, message = err or 'No se pudo crear' } end
    return { success = true, message = 'Cuenta creada', accountId = id }
end)

lib.callback.register('zyra_banking:server:SetAccountTheme', function(source, data)
    local cid = Internal.GetCitizenId(source)
    if not cid then return { success = false, message = 'Jugador no válido' } end
    local accountId = data and data.accountId
    local theme = data and data.theme
    if not accountId or not theme then return { success = false, message = 'Datos inválidos' } end

    local row = MySQL.single.await('SELECT * FROM zyra_banking_accounts WHERE id = ?', { accountId })
    if not row then return { success = false, message = 'Cuenta no encontrada' } end
    if Accounts.IsSocietyAccount(accountId) then
        if not Internal.IsBoss(source) then
            return { success = false, message = 'Solo el jefe puede diseñar la sociedad' }
        end
    elseif row.owner ~= cid then
        return { success = false, message = 'Solo el dueño puede diseñar la tarjeta' }
    end

    if not Accounts.SetTheme(accountId, theme) then
        return { success = false, message = 'Tema inválido' }
    end
    return { success = true, message = 'Diseño actualizado', theme = theme }
end)

lib.callback.register('zyra_banking:server:GetCardThemes', function()
    return {
        { id = 'magenta', label = 'Blanco/Negro' },
        { id = 'blue', label = 'Azul' },
        { id = 'emerald', label = 'Esmeralda' },
        { id = 'gold', label = 'Dorado' },
        { id = 'violet', label = 'Violeta' },
        { id = 'cyan', label = 'Cian' },
        { id = 'slate', label = 'Pizarra' },
        { id = 'crimson', label = 'Carmesí' },
        { id = 'rose', label = 'Gris Claro' },
        { id = 'lime', label = 'Lima' },
    }
end)
