Accounts = {}

local function ensureTables()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `zyra_banking_accounts` (
          `id` VARCHAR(64) NOT NULL,
          `owner` VARCHAR(64) NOT NULL,
          `name` VARCHAR(64) NOT NULL,
          `balance` DOUBLE NOT NULL DEFAULT 0,
          `type` VARCHAR(32) NOT NULL DEFAULT 'personal',
          `shared` TINYINT(1) NOT NULL DEFAULT 0,
          `is_default` TINYINT(1) NOT NULL DEFAULT 0,
          `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
          PRIMARY KEY (`id`),
          KEY `owner_idx` (`owner`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `zyra_banking_members` (
          `account_id` VARCHAR(64) NOT NULL,
          `citizenid` VARCHAR(64) NOT NULL,
          `name` VARCHAR(64) NOT NULL,
          `role` VARCHAR(32) NOT NULL DEFAULT 'contributor',
          PRIMARY KEY (`account_id`, `citizenid`),
          KEY `citizenid_idx` (`citizenid`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `zyra_banking_transactions` (
          `id` INT NOT NULL AUTO_INCREMENT,
          `account_id` VARCHAR(64) NOT NULL,
          `type` VARCHAR(32) NOT NULL,
          `amount` DOUBLE NOT NULL,
          `account_name` VARCHAR(64) DEFAULT NULL,
          `reason` VARCHAR(255) DEFAULT NULL,
          `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
          PRIMARY KEY (`id`),
          KEY `account_idx` (`account_id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `zyra_banking_invoices` (
          `id` INT NOT NULL AUTO_INCREMENT,
          `from_cid` VARCHAR(64) NOT NULL,
          `from_name` VARCHAR(64) NOT NULL,
          `to_cid` VARCHAR(64) NOT NULL,
          `to_name` VARCHAR(64) NOT NULL,
          `amount` DOUBLE NOT NULL,
          `reason` VARCHAR(255) NOT NULL DEFAULT '',
          `status` VARCHAR(16) NOT NULL DEFAULT 'pending',
          `job` VARCHAR(64) DEFAULT NULL,
          `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
          PRIMARY KEY (`id`),
          KEY `to_idx` (`to_cid`),
          KEY `from_idx` (`from_cid`),
          KEY `status_idx` (`status`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
end

CreateThread(function()
    Wait(500)
    local ok, err = pcall(ensureTables)
    if not ok then
        print(('[^1zyra_banking^0] No se pudieron crear tablas: %s'):format(err))
    else
        pcall(function()
            MySQL.query.await('ALTER TABLE zyra_banking_members CHANGE identifier citizenid VARCHAR(64) NOT NULL')
        end)
        MySQL.query.await([[
        ALTER TABLE `zyra_banking_accounts`
        ADD COLUMN IF NOT EXISTS `theme` VARCHAR(32) NOT NULL DEFAULT 'magenta'
    ]])
    print('[^2zyra_banking^0] Tablas OK')
    end
end)

function Accounts.AddTransaction(accountId, txType, amount, reason, accountName)
    local name = accountName
    if not name then
        local row = MySQL.single.await('SELECT name FROM zyra_banking_accounts WHERE id = ?', { accountId })
        name = row and row.name or accountId
    end
    MySQL.insert.await(
        'INSERT INTO zyra_banking_transactions (account_id, type, amount, account_name, reason) VALUES (?, ?, ?, ?, ?)',
        { accountId, txType, amount, name, reason or '' }
    )
end

function Accounts.GetTransactions(accountId, limit)
    limit = limit or 50
    local rows = MySQL.query.await(
        'SELECT type, amount, account_name, reason, created_at FROM zyra_banking_transactions WHERE account_id = ? ORDER BY id DESC LIMIT ?',
        { accountId, limit }
    ) or {}
    local list = {}
    for _, row in ipairs(rows) do
        list[#list + 1] = {
            type = row.type,
            amount = row.amount,
            accountName = row.account_name,
            reason = row.reason,
            timestamp = tostring(row.created_at),
        }
    end
    return list
end

function Accounts.GetMembers(accountId)
    local rows = MySQL.query.await(
        'SELECT citizenid, name, role FROM zyra_banking_members WHERE account_id = ?',
        { accountId }
    ) or {}
    local members = {}
    for _, row in ipairs(rows) do
        members[row.citizenid] = {
            citizenid = row.citizenid,
            name = row.name,
            role = row.role,
        }
    end
    return members
end

function Accounts.EnsureDefault(citizenid, src)
    local existing = MySQL.single.await(
        'SELECT id FROM zyra_banking_accounts WHERE owner = ? AND is_default = 1 LIMIT 1',
        { citizenid }
    )
    if existing then
        if Config.SyncDefaultWithPlayerBank and src then
            local bank = Internal.GetBank(src)
            MySQL.update.await('UPDATE zyra_banking_accounts SET balance = ? WHERE id = ?', { bank, existing.id })
        end
        return existing.id
    end

    local id = Account.GenerateId()
    for _ = 1, 5 do
        local clash = MySQL.single.await('SELECT id FROM zyra_banking_accounts WHERE id = ?', { id })
        if not clash then break end
        id = Account.GenerateId()
    end

    local startBal = 0
    if Config.SyncDefaultWithPlayerBank and src then
        startBal = Internal.GetBank(src) or 0
    end

    MySQL.insert.await(
        'INSERT INTO zyra_banking_accounts (id, owner, name, balance, type, shared, is_default) VALUES (?, ?, ?, ?, ?, 0, 1)',
        { id, citizenid, 'Cuenta principal', startBal, 'personal' }
    )
    return id
end

function Accounts.EnsureSociety(jobName, jobLabel)
    if not jobName or jobName == '' or jobName == 'unemployed' then return nil end
    local id = (Config.SocietyAccountPrefix or 'society_') .. jobName
    local row = MySQL.single.await('SELECT id FROM zyra_banking_accounts WHERE id = ?', { id })
    if row then return id end
    MySQL.insert.await(
        'INSERT INTO zyra_banking_accounts (id, owner, name, balance, type, shared, is_default) VALUES (?, ?, ?, 0, ?, 1, 0)',
        { id, 'society:' .. jobName, jobLabel or ('Sociedad ' .. jobName), 'society' }
    )
    return id
end

function Accounts.IsSocietyAccount(accountId)
    local prefix = Config.SocietyAccountPrefix or 'society_'
    return type(accountId) == 'string' and accountId:sub(1, #prefix) == prefix
end

function Accounts.GetAccessible(citizenid, src)
    local owned = MySQL.query.await(
        'SELECT * FROM zyra_banking_accounts WHERE owner = ?',
        { citizenid }
    ) or {}
    local shared = MySQL.query.await([[
        SELECT a.* FROM zyra_banking_accounts a
        INNER JOIN zyra_banking_members m ON m.account_id = a.id
        WHERE m.citizenid = ?
    ]], { citizenid }) or {}

    local map = {}
    for _, row in ipairs(owned) do map[row.id] = row end
    for _, row in ipairs(shared) do map[row.id] = row end

    if Config.SocietyEnabled and src and Internal.IsBoss(src) then
        local job = Internal.GetJob(src)
        if job and job.name and job.name ~= 'unemployed' then
            local sid = Accounts.EnsureSociety(job.name, job.label)
            if sid then
                local srow = MySQL.single.await('SELECT * FROM zyra_banking_accounts WHERE id = ?', { sid })
                if srow then map[sid] = srow end
            end
        end
    end

    return map
end

function Accounts.FormatForNui(citizenid, src, activeAccountId)
    Accounts.EnsureDefault(citizenid, src)
    local map = Accounts.GetAccessible(citizenid, src)
    local accounts = {}
    local active = activeAccountId

    for id, row in pairs(map) do
        if not active and row.is_default == 1 then active = id end
        local balance = tonumber(row.balance) or 0
        if Config.SyncDefaultWithPlayerBank and row.is_default == 1 and src then
            balance = Internal.GetBank(src) or balance
            if balance ~= (tonumber(row.balance) or 0) then
                MySQL.update.await('UPDATE zyra_banking_accounts SET balance = ? WHERE id = ?', { balance, id })
            end
        end
        accounts[id] = {
            id = row.id,
            name = row.name,
            default = row.is_default == 1,
            shared = row.shared == 1 or row.type == 'society',
            balance = balance,
            type = row.type or 'personal',
            owner = row.owner,
            members = Accounts.GetMembers(row.id),
            theme = row.theme or 'magenta',
            color = row.theme or 'magenta',
        }
        if active == id then
            accounts[id].transactions = Accounts.GetTransactions(id)
        end
    end

    if not active or not accounts[active] then
        for id in pairs(accounts) do
            active = id
            accounts[id].transactions = Accounts.GetTransactions(id)
            break
        end
    end

    return {
        accounts = accounts,
        activeAccount = active,
        cid = citizenid,
    }
end

function Accounts.PlayerCanAccess(citizenid, accountId, roles, src)
    local row = MySQL.single.await('SELECT * FROM zyra_banking_accounts WHERE id = ?', { accountId })
    if not row then return false, nil end

    if Accounts.IsSocietyAccount(accountId) then
        if not src or not Internal.IsBoss(src) then return false, row end
        local job = Internal.GetJob(src)
        local expected = (Config.SocietyAccountPrefix or 'society_') .. (job and job.name or '')
        if accountId ~= expected then return false, row end
        return true, row
    end

    if row.owner == citizenid then return true, row end
    local member = MySQL.single.await(
        'SELECT role FROM zyra_banking_members WHERE account_id = ? AND citizenid = ?',
        { accountId, citizenid }
    )
    if not member then return false, row end
    if not roles then return true, row end
    for _, role in ipairs(roles) do
        if member.role == role then return true, row end
    end
    return false, row
end

function Accounts.IsDefaultPersonal(row)
    return row and row.is_default == 1 and row.type == 'personal'
end


local VALID_THEMES = {
    magenta = true, blue = true, emerald = true, gold = true, violet = true,
    cyan = true, slate = true, crimson = true, rose = true, lime = true,
}

function Accounts.IsValidTheme(theme)
    return theme and VALID_THEMES[theme] == true
end

function Accounts.CreatePersonal(citizenid, name, theme)
    local count = Accounts.CountOwned(citizenid)
    local maxAcc = Config.MaxAccounts or 3
    if count >= maxAcc then
        return nil, ('Máximo de %s cuentas'):format(maxAcc)
    end
    name = tostring(name or 'Nueva cuenta'):sub(1, 64)
    theme = theme or 'blue'
    if not Accounts.IsValidTheme(theme) then theme = 'blue' end

    local id = Account.GenerateId()
    for _ = 1, 5 do
        local clash = MySQL.single.await('SELECT id FROM zyra_banking_accounts WHERE id = ?', { id })
        if not clash then break end
        id = Account.GenerateId()
    end

    MySQL.insert.await(
        'INSERT INTO zyra_banking_accounts (id, owner, name, balance, type, shared, is_default, theme) VALUES (?, ?, ?, 0, ?, 0, 0, ?)',
        { id, citizenid, name, 'personal', theme }
    )
    return id, nil
end

function Accounts.SetTheme(accountId, theme)
    if not Accounts.IsValidTheme(theme) then return false end
    local affected = MySQL.update.await(
        'UPDATE zyra_banking_accounts SET theme = ? WHERE id = ?',
        { theme, accountId }
    )
    return affected and affected > 0
end

function Accounts.CountOwned(citizenid)
    local row = MySQL.single.await(
        'SELECT COUNT(*) AS c FROM zyra_banking_accounts WHERE owner = ? AND type != ?',
        { citizenid, 'society' }
    )
    return row and tonumber(row.c) or 0
end
