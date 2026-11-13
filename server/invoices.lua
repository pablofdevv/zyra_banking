local function ok(msg, extra)
    local r = { success = true, message = msg or 'OK' }
    if extra then for k, v in pairs(extra) do r[k] = v end end
    return r
end

local function fail(msg)
    return { success = false, message = msg or 'Error' }
end

lib.callback.register('zyra_banking:server:CreateInvoice', function(source, data)
    local fromCid = Internal.GetCitizenId(source)
    if not fromCid then return fail('Jugador no válido') end

    local job = Internal.GetJob(source)
    if Config.InvoiceRequireJob then
        if not job or not job.name or job.name == 'unemployed' then
            return fail('Necesitas un trabajo para facturar')
        end
    end

    local targetId = tonumber(data and data.targetId)
    local amount = tonumber(data and data.amount)
    local reason = tostring((data and data.reason) or 'Factura'):sub(1, 255)
    if not targetId or not amount then return fail('Datos inválidos') end
    amount = math.floor(amount + 0.5)
    if amount < (Config.InvoiceMinAmount or 1) then return fail('Importe demasiado bajo') end
    if amount > (Config.InvoiceMaxAmount or 250000) then return fail('Importe demasiado alto') end
    if targetId == source then return fail('No puedes facturarte a ti mismo') end

    local toCid = Internal.GetCitizenId(targetId)
    if not toCid then return fail('El jugador no está conectado') end

    local id = MySQL.insert.await(
        'INSERT INTO zyra_banking_invoices (from_cid, from_name, to_cid, to_name, amount, reason, status, job) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        {
            fromCid,
            Internal.GetPlayerName(source),
            toCid,
            Internal.GetPlayerName(targetId),
            amount,
            reason,
            'pending',
            job and job.name or nil,
        }
    )

    TriggerClientEvent('zyra_banking:client:InvoiceNotify', targetId, {
        id = id,
        amount = amount,
        from = Internal.GetPlayerName(source),
        reason = reason,
    })

    return ok(('Factura #%s enviada'):format(id), { id = id })
end)

lib.callback.register('zyra_banking:server:GetMyInvoices', function(source)
    local cid = Internal.GetCitizenId(source)
    if not cid then return { received = {}, sent = {} } end

    local received = MySQL.query.await(
        'SELECT * FROM zyra_banking_invoices WHERE to_cid = ? ORDER BY id DESC LIMIT 40',
        { cid }
    ) or {}
    local sent = MySQL.query.await(
        'SELECT * FROM zyra_banking_invoices WHERE from_cid = ? ORDER BY id DESC LIMIT 40',
        { cid }
    ) or {}
    return { received = received, sent = sent }
end)

lib.callback.register('zyra_banking:server:PayInvoice', function(source, invoiceId, payFrom)
    local cid = Internal.GetCitizenId(source)
    if not cid then return fail('Jugador no válido') end
    invoiceId = tonumber(invoiceId)
    if not invoiceId then return fail('Factura inválida') end

    local inv = MySQL.single.await('SELECT * FROM zyra_banking_invoices WHERE id = ?', { invoiceId })
    if not inv then return fail('Factura no encontrada') end
    if inv.to_cid ~= cid then return fail('Esta factura no es tuya') end
    if inv.status ~= 'pending' then return fail('La factura ya no está pendiente') end

    local amount = tonumber(inv.amount) or 0
    payFrom = payFrom or 'bank'

    if payFrom == 'cash' then
        if Internal.GetCash(source) < amount then return fail('No tienes suficiente efectivo') end
        if not Internal.RemoveCash(source, amount, 'zyra-invoice-pay') then
            return fail('No se pudo pagar')
        end
    else
        if Internal.GetBank(source) < amount then return fail('No tienes suficiente dinero en el banco') end
        if not Internal.RemoveBank(source, amount, 'zyra-invoice-pay') then
            return fail('No se pudo pagar')
        end
        -- sync default account balance
        MySQL.update.await(
            'UPDATE zyra_banking_accounts SET balance = ? WHERE owner = ? AND is_default = 1',
            { Internal.GetBank(source), cid }
        )
    end

    -- pay issuer: prefer bank if online, else store on their default account
    local issuerSrc = Internal.GetSourceByCitizenId(inv.from_cid)
    if issuerSrc then
        Internal.AddBank(issuerSrc, amount, 'zyra-invoice-receive')
        MySQL.update.await(
            'UPDATE zyra_banking_accounts SET balance = ? WHERE owner = ? AND is_default = 1',
            { Internal.GetBank(issuerSrc), inv.from_cid }
        )
        TriggerClientEvent('zyra_banking:client:InvoicePaid', issuerSrc, {
            id = inv.id,
            amount = amount,
            from = Internal.GetPlayerName(source),
        })
    else
        MySQL.update.await(
            'UPDATE zyra_banking_accounts SET balance = balance + ? WHERE owner = ? AND is_default = 1',
            { amount, inv.from_cid }
        )
    end

    MySQL.update.await('UPDATE zyra_banking_invoices SET status = ? WHERE id = ?', { 'paid', invoiceId })
    return ok(('Factura #%s pagada'):format(invoiceId))
end)

lib.callback.register('zyra_banking:server:CancelInvoice', function(source, invoiceId)
    local cid = Internal.GetCitizenId(source)
    invoiceId = tonumber(invoiceId)
    if not cid or not invoiceId then return fail('Datos inválidos') end
    local inv = MySQL.single.await('SELECT * FROM zyra_banking_invoices WHERE id = ?', { invoiceId })
    if not inv then return fail('No encontrada') end
    if inv.from_cid ~= cid then return fail('Solo el emisor puede cancelarla') end
    if inv.status ~= 'pending' then return fail('No está pendiente') end
    MySQL.update.await('UPDATE zyra_banking_invoices SET status = ? WHERE id = ?', { 'cancelled', invoiceId })
    return ok('Factura cancelada')
end)

print('[^2zyra_banking^0] Facturas OK')
