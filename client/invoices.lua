--[[
  Facturas: org-menu (listas) + menu_default OpenInput (formularios Zyra).
  Sin ox_lib inputDialog/context.
]]

local function hasOrgMenu()
    return GetResourceState('org-menu') == 'started'
end

local function hasMenuDefault()
    return GetResourceState('menu_default') == 'started'
end

local function openOrg(data)
    if hasOrgMenu() then
        exports['org-menu']:openMenu(data)
        return true
    end
    return false
end

local function closeOrg()
    if hasOrgMenu() then
        exports['org-menu']:closeMenu()
    end
end

local function notify(title, description, ntype)
    lib.notify({
        title = title or 'Facturas',
        description = description,
        type = ntype or 'inform',
        position = 'top-right',
        duration = 5000,
    })
end

--- Input estilo Zyra (menu_default). Devuelve valor o nil si cancela.
local function askNumber(title, minVal, maxVal, defaultVal)
    if not hasMenuDefault() then
        notify('Facturas', 'Falta el recurso menu_default', 'error')
        return nil
    end
    local value = exports['menu_default']:OpenInput({
        title = title,
        type = 'number',
        min = minVal or 1,
        max = maxVal,
        default = defaultVal or minVal or 1,
        placeholder = tostring(defaultVal or minVal or 1),
        errorMessage = 'Número inválido',
    })
    if value == false or value == nil then return nil end
    return tonumber(value)
end

local function askText(title)
    if not hasMenuDefault() then
        notify('Facturas', 'Falta el recurso menu_default', 'error')
        return nil
    end
    local value = exports['menu_default']:OpenInput({
        title = title,
        type = 'text',
        placeholder = '',
        errorMessage = 'Debes escribir un valor',
    })
    if value == false or value == nil or value == '' then return nil end
    return tostring(value)
end

local function openCreateInvoice()
    closeOrg()
    Wait(120)

    local targetId = askNumber('ID del jugador', 1, 1024, 1)
    if not targetId then
        OpenInvoiceMenu()
        return
    end

    local amount = askNumber(
        'Importe ($)',
        Config.InvoiceMinAmount or 1,
        Config.InvoiceMaxAmount or 250000,
        100
    )
    if not amount then
        OpenInvoiceMenu()
        return
    end

    local reason = askText('Concepto de la factura')
    if not reason then
        OpenInvoiceMenu()
        return
    end

    local result = lib.callback.await('zyra_banking:server:CreateInvoice', false, {
        targetId = targetId,
        amount = amount,
        reason = reason,
    })
    notify('Facturas', result and result.message or 'Error', result and result.success and 'success' or 'error')
end

local function doPay(invoiceId, payFrom)
    local result = lib.callback.await('zyra_banking:server:PayInvoice', false, invoiceId, payFrom)
    notify('Facturas', result and result.message or 'Error', result and result.success and 'success' or 'error')
end

local function openPayMethodMenu(invoiceId)
    local id = invoiceId
    openOrg({
        {
            header = 'Pagar factura',
            isMenuHeader = true,
            icon = 'fa-solid fa-credit-card',
            txt = ('Factura #%s'):format(id),
        },
        {
            header = 'Pagar con banco',
            txt = 'Se descuenta de tu cuenta bancaria',
            icon = 'fa-solid fa-building-columns',
            params = {
                isAction = true,
                event = function()
                    doPay(id, 'bank')
                end,
            },
        },
        {
            header = 'Pagar con efectivo',
            txt = 'Se descuenta del dinero en mano',
            icon = 'fa-solid fa-money-bill-wave',
            params = {
                isAction = true,
                event = function()
                    doPay(id, 'cash')
                end,
            },
        },
        {
            header = 'Volver',
            txt = 'Lista de facturas',
            icon = 'fa-solid fa-arrow-left',
            params = {
                event = 'zyra_banking:client:ListInvoices',
            },
        },
    })
end

local function cancelInvoice(id)
    local result = lib.callback.await('zyra_banking:server:CancelInvoice', false, id)
    notify('Facturas', result and result.message or 'Error', result and result.success and 'success' or 'error')
    Wait(150)
    OpenInvoiceList()
end

function OpenInvoiceList()
    local data = lib.callback.await('zyra_banking:server:GetMyInvoices', false) or {}
    local menu = {
        {
            header = 'Mis facturas',
            isMenuHeader = true,
            icon = 'fa-solid fa-file-invoice-dollar',
            txt = 'Pendientes, enviadas y pagos',
        },
        {
            header = 'Volver',
            txt = 'Menú principal de facturas',
            icon = 'fa-solid fa-arrow-left',
            params = {
                event = 'zyra_banking:client:OpenInvoices',
            },
        },
    }

    local hasAny = false
    for _, inv in ipairs(data.received or {}) do
        if inv.status == 'pending' then
            hasAny = true
            local invId = inv.id
            menu[#menu + 1] = {
                header = ('Recibida #%s · $%s'):format(inv.id, inv.amount),
                txt = ('De %s — %s'):format(inv.from_name or '?', inv.reason or ''),
                icon = 'fa-solid fa-file-import',
                params = {
                    isAction = true,
                    event = function()
                        openPayMethodMenu(invId)
                    end,
                },
            }
        end
    end

    for _, inv in ipairs(data.sent or {}) do
        hasAny = true
        local invId = inv.id
        local status = inv.status or '?'
        menu[#menu + 1] = {
            header = ('Enviada #%s · $%s'):format(inv.id, inv.amount),
            txt = ('A %s — %s · %s'):format(inv.to_name or '?', inv.reason or '', status),
            icon = status == 'pending' and 'fa-solid fa-paper-plane' or 'fa-solid fa-check',
            params = status == 'pending' and {
                isAction = true,
                event = function()
                    cancelInvoice(invId)
                end,
            } or {
                isAction = true,
                event = function()
                    notify('Facturas', 'Esta factura ya no está pendiente', 'inform')
                end,
            },
        }
    end

    if not hasAny then
        menu[#menu + 1] = {
            header = 'Sin facturas',
            txt = 'No tienes facturas pendientes ni enviadas',
            icon = 'fa-solid fa-inbox',
            disabled = true,
        }
    end

    if not openOrg(menu) then
        notify('Facturas', 'org-menu no está iniciado', 'error')
    end
end

function OpenInvoiceMenu()
    local menu = {
        {
            header = 'Facturas',
            isMenuHeader = true,
            icon = 'fa-solid fa-file-invoice-dollar',
            txt = 'Sistema de facturación',
        },
        {
            header = 'Crear factura',
            txt = 'Enviar factura a un jugador por ID',
            icon = 'fa-solid fa-plus',
            params = {
                isAction = true,
                event = function()
                    openCreateInvoice()
                end,
            },
        },
        {
            header = 'Mis facturas',
            txt = 'Ver, pagar o cancelar',
            icon = 'fa-solid fa-list',
            params = {
                isAction = true,
                event = function()
                    OpenInvoiceList()
                end,
            },
        },
    }

    if not openOrg(menu) then
        notify('Facturas', 'Inicia org-menu para el menú visual', 'error')
    end
end

RegisterNetEvent('zyra_banking:client:OpenInvoices', function()
    OpenInvoiceMenu()
end)

RegisterNetEvent('zyra_banking:client:CreateInvoice', function()
    openCreateInvoice()
end)

RegisterNetEvent('zyra_banking:client:ListInvoices', function()
    OpenInvoiceList()
end)

RegisterCommand('zyra_invoices', function()
    OpenInvoiceMenu()
end, false)

RegisterKeyMapping('zyra_invoices', 'Abrir facturas (org-menu)', 'keyboard', Config.InvoiceKey or 'F7')

RegisterNetEvent('zyra_banking:client:InvoiceNotify', function(data)
    notify('Nueva factura', ('#%s · $%s de %s — F7 para pagar'):format(data.id, data.amount, data.from), 'inform')
end)

RegisterNetEvent('zyra_banking:client:InvoicePaid', function(data)
    notify('Factura pagada', ('#%s · $%s pagada por %s'):format(data.id, data.amount, data.from), 'success')
end)

exports('OpenInvoices', OpenInvoiceMenu)
exports('OpenCreateInvoice', openCreateInvoice)
exports('OpenInvoiceList', OpenInvoiceList)
