--[[
  Varias cuentas + diseño de tarjeta (colores) con org-menu / menu_default
]]

local THEME_LABELS = {
    { id = 'magenta', label = 'Blanco/Negro (Fleeca)' },
    { id = 'blue', label = 'Azul' },
    { id = 'emerald', label = 'Esmeralda' },
    { id = 'gold', label = 'Dorado' },
    { id = 'violet', label = 'Violeta' },
    { id = 'cyan', label = 'Cian' },
    { id = 'slate', label = 'Pizarra' },
    { id = 'crimson', label = 'Carmesí' },
    { id = 'rose', label = 'Gris (Rosa)' },
    { id = 'lime', label = 'Lima' },
}

local function hasOrgMenu()
    return GetResourceState('org-menu') == 'started'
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

local function notify(msg, ntype)
    lib.notify({
        title = 'Tarjetas',
        description = msg,
        type = ntype or 'inform',
        position = 'top-right',
        duration = 4500,
    })
end

local function askText(title)
    if GetResourceState('menu_default') ~= 'started' then
        notify('Falta menu_default', 'error')
        return nil
    end
    local value = exports['menu_default']:OpenInput({
        title = title,
        type = 'text',
        placeholder = '',
        errorMessage = 'Escribe un nombre',
    })
    if value == false or value == nil or value == '' then return nil end
    return tostring(value)
end

function createAccountFlow()
    closeOrg()
    Wait(100)
    local name = askText('Nombre de la nueva cuenta')
    if not name then
        OpenCardsMenu()
        return
    end

    -- pick theme
    local options = {
        {
            header = 'Color de la tarjeta',
            isMenuHeader = true,
            icon = 'fa-solid fa-palette',
            txt = name,
        },
    }
    for _, th in ipairs(THEME_LABELS) do
        local themeId = th.id
        options[#options + 1] = {
            header = th.label,
            txt = 'Usar este color',
            icon = 'fa-solid fa-swatchbook',
            params = {
                isAction = true,
                event = function()
                    local result = lib.callback.await('zyra_banking:server:CreateAccount', false, {
                        name = name,
                        theme = themeId,
                    })
                    notify(result and result.message or 'Error', result and result.success and 'success' or 'error')
                end,
            },
        }
    end
    options[#options + 1] = {
        header = 'Cancelar',
        icon = 'fa-solid fa-xmark',
        params = { event = 'zyra_banking:client:OpenCardsMenu' },
    }
    openOrg(options)
end

local function designAccount(accountId, accountName)
    local options = {
        {
            header = 'Diseñar tarjeta',
            isMenuHeader = true,
            icon = 'fa-solid fa-paintbrush',
            txt = accountName or accountId,
        },
    }
    for _, th in ipairs(THEME_LABELS) do
        local themeId = th.id
        options[#options + 1] = {
            header = th.label,
            txt = 'Aplicar a esta cuenta',
            icon = 'fa-solid fa-fill-drip',
            params = {
                isAction = true,
                event = function()
                    local result = lib.callback.await('zyra_banking:server:SetAccountTheme', false, {
                        accountId = accountId,
                        theme = themeId,
                    })
                    notify(result and result.message or 'Error', result and result.success and 'success' or 'error')
                end,
            },
        }
    end
    options[#options + 1] = {
        header = 'Volver',
        icon = 'fa-solid fa-arrow-left',
        params = { event = 'zyra_banking:client:OpenCardsMenu' },
    }
    openOrg(options)
end

function OpenCardsMenu()
    local data = lib.callback.await('zyra_banking:cb:getManagementData', false) or {}
    local menu = {
        {
            header = 'Mis tarjetas',
            isMenuHeader = true,
            icon = 'fa-solid fa-credit-card',
            txt = ('Hasta %s cuentas · tilt 3D en el banco'):format(Config.MaxAccounts or 5),
        },
        {
            header = 'Crear nueva cuenta',
            txt = 'Nueva tarjeta con color a elegir',
            icon = 'fa-solid fa-plus',
            params = {
                isAction = true,
                event = function()
                    createAccountFlow()
                end,
            },
        },
    }

    for _, acc in pairs(data.accounts or {}) do
        if acc and acc.id and acc.type ~= 'society' then
            local id, name, theme = acc.id, acc.name, acc.theme or 'magenta'
            menu[#menu + 1] = {
                header = name or id,
                txt = ('Diseñar color · tema: %s'):format(theme),
                icon = 'fa-solid fa-palette',
                params = {
                    isAction = true,
                    event = function()
                        designAccount(id, name)
                    end,
                },
            }
        elseif acc and acc.type == 'society' then
            local id, name, theme = acc.id, acc.name, acc.theme or 'crimson'
            menu[#menu + 1] = {
                header = (name or 'Sociedad') .. ' (jefe)',
                txt = ('Diseñar color sociedad · %s'):format(theme),
                icon = 'fa-solid fa-building',
                params = {
                    isAction = true,
                    event = function()
                        designAccount(id, name)
                    end,
                },
            }
        end
    end

    if not openOrg(menu) then
        notify('org-menu no está iniciado', 'error')
    end
end

RegisterNetEvent('zyra_banking:client:OpenCardsMenu', function()
    OpenCardsMenu()
end)

RegisterCommand('zyra_cards', function()
    OpenCardsMenu()
end, false)

RegisterKeyMapping('zyra_cards', 'Diseñar tarjetas del banco', 'keyboard', 'F6')


exports('OpenCardsMenu', OpenCardsMenu)


RegisterNetEvent('zyra_banking:client:CreateCardFlow', function()
    -- Reusa el flujo de crear cuenta del menú
    if createAccountFlow then
        createAccountFlow()
    else
        OpenCardsMenu()
    end
end)
