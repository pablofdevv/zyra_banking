Config.Debug = false

-- IBAN Configuration
Config.IBANPrefix = ''
Config.IBANLength = 16

Config.MaxAccounts = 5 -- Max accounts per player
Config.Framework = 'qbx_core'

-- La cuenta personal por defecto usa el dinero "bank" de Qbox
Config.SyncDefaultWithPlayerBank = true

-- Facturas (F7)
Config.InvoiceKey = 'F7' -- RegisterKeyMapping
Config.InvoiceRequireJob = false -- true = solo con trabajo (no unemployed)
Config.InvoiceMinAmount = 1
Config.InvoiceMaxAmount = 250000

-- Sociedad: solo isboss puede ver/manejar la cuenta del trabajo
Config.SocietyEnabled = true
Config.SocietyAccountPrefix = 'society_'

Config.Banks = {
    vector3(150.266, -1040.203, 29.374), -- Legion Square
    vector3(-1212.980, -330.841, 37.787), -- Del Perro
    vector3(-2962.582, 482.627, 15.703), -- Great Ocean
    vector3(314.187, -278.621, 54.170), -- Alta Street
    vector3(-112.202, 6469.295, 31.626), -- Paleto Bay
    vector3(246.727, 223.705, 106.286), -- Pacific / Vinewood vault area
    vector3(1830.41, 3850.33, 35.89), -- Sandy
    vector3(-351.94, -50.72, 49.04), -- Burton
    vector3(1175.64, 2707.71, 38.09), -- Sandy Fleeca
}

-- Todos los props de cajero habituales
Config.ATMModels = {
    'prop_atm_01',
    'prop_atm_02',
    'prop_atm_03',
    'prop_fleeca_atm',
}
Config.ATMDistance = 1.6
Config.ATMOpenFullBank = true -- mismo panel de banco

Config.Marker = {
    type = 20,
    color = {0, 0, 0, 200},
    size = vector3(0.3, 0.3, -0.3),
    coords = vector3(0.0, 0.0, 1.0),
    bobUpAndDown = false,
    faceCamera = false,
    rotate = true,
}


-- Temas de tarjeta (diseño visual NUI)
Config.DefaultCardTheme = 'magenta'
