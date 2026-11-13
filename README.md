# Zyra Banking

Sistema bancario para servidores FiveM (GTA V roleplay). Permite crear cuentas personales y compartidas, gestionar saldos mediante ingresos, retiradas y transferencias, usar cajeros y sucursales, emitir facturas entre jugadores y personalizar tarjetas bancarias desde una interfaz NUI.

- **Nombre del recurso:** `zyra_banking`
- **Versión:** 1.1.0 (según `fxmanifest.lua`)
- **Autor (manifiesto):** Zyra Store

## Funcionalidades

- Cuentas personales y compartidas, con un máximo de cuentas por jugador configurable (`Config.MaxAccounts`).
- Gestión de miembros de cuentas compartidas con roles (`zyra_banking_members`).
- Ingresos, retiradas y transferencias entre cuentas, con registro de transacciones.
- Renombrado de cuentas y conversión de cuenta personal a compartida.
- Cuenta de sociedad asociada al trabajo, visible solo para el rol de jefe (`Config.SocietyEnabled`, `Config.SocietyAccountPrefix`).
- Acceso a sucursales (`Config.Banks`) y cajeros de los modelos definidos en `Config.ATMModels`.
- Sistema de facturas entre jugadores, con listado de facturas pendientes y pagadas, cobro y cancelación.
- Personalización del diseño de tarjetas bancarias con temas (`Config.DefaultCardTheme`).
- Exports de servidor para consultar y modificar saldos desde otros recursos.

## Tecnologías y dependencias

Tecnologías del propio recurso:

- Lua 5.4 (`lua54 'yes'`), manifiesto `cerulean`, juego `gta5`.
- Interfaz NUI en `ui/` (HTML, CSS y JavaScript compilado; el código fuente de la interfaz no está incluido en esta carpeta).

Dependencias detectadas en el código:

| Recurso | Tipo | Uso |
| --- | --- | --- |
| `ox_lib` | Requerido | `@ox_lib/init.lua` en el manifiesto; callbacks, notificaciones, `lib.points` y textos de ayuda. |
| `oxmysql` | Requerido | `@oxmysql/lib/MySQL.lua`; creación de tablas y consultas. |
| `qbx_core` o `qb-core` | Requerido (framework) | Lectura de jugadores, dinero, trabajo y `citizenid`. |
| `org-menu` | Opcional | Menús visuales de tarjetas y facturas (se comprueba con `GetResourceState`). |
| `menu_default` | Opcional | Formularios de entrada de texto y número para tarjetas y facturas. |

Consulte la sección "Estado" sobre el soporte de ESX.

## Requisitos previos

- Servidor FiveM con `cerulean` y artefacto compatible con `ox_lib` y `oxmysql`.
- Base de datos MySQL o MariaDB compatible con `oxmysql`.
- Framework `qbx_core` o `qb-core` iniciado.
- `ox_lib` y `oxmysql` iniciados antes que `zyra_banking`.
- Opcional: `org-menu` y `menu_default` para los menús visuales de tarjetas y facturas.

## Instalación

1. Copie la carpeta `zyra_banking` dentro de la carpeta `resources` del servidor. Debe mantener ese nombre para que coincida con la línea `ensure` de `server.cfg`.
2. Asegúrese de que las dependencias se inicien antes en `server.cfg`, por ejemplo:

   ```cfg
   ensure ox_lib
   ensure oxmysql
   ensure qbx_core
   ensure org-menu        # opcional
   ensure menu_default    # opcional
   ensure zyra_banking
   ```

3. Inicie el servidor. Las tablas se crean automáticamente al arrancar el recurso (`server/accounts.lua`, función `ensureTables`). No es necesario importar ningún archivo SQL.

Las tablas que se crean son:

- `zyra_banking_accounts`: cuentas bancarias, con la columna `theme` añadida mediante `ALTER TABLE`.
- `zyra_banking_members`: miembros de cuentas compartidas (columna `citizenid`).
- `zyra_banking_transactions`: registro de movimientos.
- `zyra_banking_invoices`: facturas pendientes, pagadas y canceladas.

## Configuración

La configuración principal está en `config/main.lua`. Incluye, entre otras opciones:

- `Config.Debug`: activa mensajes de depuración (desactivado por defecto).
- `Config.Framework`: framework del servidor (actualmente `qbx_core`).
- `Config.MaxAccounts`, `Config.IBANPrefix`, `Config.IBANLength`: límites y formato de cuentas.
- `Config.SyncDefaultWithPlayerBank`: sincroniza la cuenta personal por defecto con el dinero bancario del jugador.
- `Config.InvoiceKey`, `Config.InvoiceRequireJob`, `Config.InvoiceMinAmount`, `Config.InvoiceMaxAmount`: facturas.
- `Config.SocietyEnabled`, `Config.SocietyAccountPrefix`: cuentas de sociedad.
- `Config.Banks`, `Config.ATMModels`, `Config.ATMDistance`, `Config.ATMOpenFullBank`, `Config.Marker`: ubicaciones y comportamiento de sucursales y cajeros.
- `Config.DefaultCardTheme`: tema de tarjeta por defecto.

Las adaptaciones al framework y a las notificaciones están en `custom/`:

- `custom/server/framework.lua` y `custom/client/framework.lua`: acceso a jugadores, dinero, trabajo e identificadores.
- `custom/client/notify.lua` y `custom/shared/notify.lua`: notificaciones y textos de ayuda.

## Uso

### Comandos y teclas

| Acción | Comando | Tecla por defecto | Fuente |
| --- | --- | --- | --- |
| Diseñar tarjetas del banco | `zyra_cards` | F6 | `client/cards.lua` |
| Abrir facturas (org-menu) | `zyra_invoices` | F7 (`Config.InvoiceKey`) | `client/invoices.lua` |
| Acceder al banco (en sucursal) | — | E | `client/classes/bank.lua` |
| Usar cajero (junto a un cajero) | — | E | `client/atms.lua` |

Las teclas de comandos se registran con `RegisterKeyMapping` y pueden cambiarse desde la configuración de teclas de FiveM.

### Exports del servidor

Definidos en `server/hooks.lua`:

- `GetAccountBalance(accountId)`
- `AddAccountMoney(accountId, amount, reason)`
- `RemoveAccountMoney(accountId, amount, reason)`

### Exports del cliente

Definidos en `client/cards.lua` y `client/invoices.lua`:

- `OpenCardsMenu`
- `OpenInvoices`
- `OpenCreateInvoice`
- `OpenInvoiceList`

### Eventos y callbacks

Eventos de cliente (`RegisterNetEvent`): `zyra_banking:client:OpenCardsMenu`, `zyra_banking:client:OpenInvoices`, `zyra_banking:client:CreateInvoice`, `zyra_banking:client:ListInvoices`, `zyra_banking:client:CreateCardFlow`, `zyra_banking:client:InvoiceNotify`, `zyra_banking:client:InvoicePaid`.

Callbacks de `ox_lib` (`lib.callback`) para cliente-servidor, prefijo `zyra_banking:server:` y `zyra_banking:cb:`: creación, renombrado, tema y miembros de cuentas; depósitos, retiradas y transferencias; creación, cobro y cancelación de facturas; y datos de gestión.

## Estructura de carpetas

```
zyra_banking/
├── fxmanifest.lua        Manifiesto del recurso
├── init.lua              Detección de framework e inventario
├── config/main.lua       Configuración principal
├── custom/               Adaptadores de framework y notificaciones
├── client/               Lógica de cliente (banco, cajeros, tarjetas, facturas, NUI)
├── server/               Lógica de servidor (cuentas, sucursales, facturas, exports)
├── ui/                   Interfaz NUI (index.html y assets compilados)
├── install.sql           Esquema SQL de referencia (no se utiliza, ver Estado)
└── README.md
```

## Estado

- **Instalación no probada:** este documento se ha elaborado a partir del análisis del código. No se ha ejecutado en un servidor FiveM; el arranque, la creación de tablas y los flujos de usuario están pendientes de prueba.
- **Soporte de framework:** `qbx_core` y `qb-core` tienen implementación en `custom/server/framework.lua`. ESX solo aparece en el cliente (`custom/client/framework.lua`); en servidor no existe rama para `esx`, por lo que las funciones devuelven `nil` con ESX.
- **Detección de framework contradictoria:** `init.lua` determina `Config.Framework` con nombres de recurso (`qbx_core`, `qb-core`, `es_extended`), pero `config/main.lua` se carga después y fija `Config.Framework = 'qbx_core'`. Además, la rama de ESX compara con `'esx'`, valor que nunca produce la detección por nombre de recurso (`es_extended`).
- **Llamada temprana al framework:** `init.lua` ejecuta `GetFrameworkObject()` al cargar. Para `qbx_core` llama a `exports["qb-core"]:GetCoreObject()`, lo que puede fallar si `qb-core` no está iniciado. Pendiente de verificar en servidor.
- **Migración de SQL:** `server/accounts.lua` usa `ALTER TABLE ... ADD COLUMN IF NOT EXISTS`. Esta sintaxis es de MariaDB; MySQL 8 no la admite. Pendiente de verificar según el motor usado.
- **install.sql sin uso:** el archivo no se referencia desde ningún script y difiere del esquema real: usa `identifier` en lugar de `citizenid`, no define `zyra_banking_invoices` ni la columna `theme`. No debe importarse; pendiente decidir si se elimina.
- **Archivos de depuración:** `server/debug.lua` define `BankingDebug`, que solo imprime si `Config.Debug` es verdadero. `server/testing.lua` registra el comando `zyrabank_reload` solo si `Config.Debug` es verdadero. Con la configuración actual (`Config.Debug = false`) ninguno de los dos tiene efecto. Antes de producción se recomienda eliminar `server/testing.lua` y unificar las funciones de depuración, ya que `init.lua` define también `debugger(...)`.
- **Inventario sin uso:** `init.lua` detecta `zyra_inventory`, `qb-inventory` u `ox_inventory` y guarda el resultado en `Config.Inventory`, pero ningún otro archivo lo utiliza.
- **Dependencias no declaradas:** el manifiesto no declara `dependencies`. `org-menu` y `menu_default` se usan sin declararse.
- **Interfaz sin código fuente:** la carpeta `ui/` contiene solo el HTML y los assets compilados. Los cambios visuales requieren el proyecto original de la interfaz.

## Pendiente

- Probar instalación completa en un servidor con `qbx_core`, `ox_lib` y `oxmysql`.
- Confirmar el motor de base de datos y la sintaxis de la migración de `theme`.
- Confirmar el soporte de ESX o retirar la mención en la documentación.
- Decidir si se elimina `install.sql` y `server/testing.lua`.
- Documentar el proceso de compilación de la interfaz si el código fuente se publica.
- Definir la licencia del proyecto. Las capturas, los textos de la interfaz y el uso de terceros deben revisarse antes de publicar.

## Licencia

La licencia de este proyecto no está definida por el propietario. Hasta que se publique una licencia, no se concede permiso de uso, copia ni redistribución.
