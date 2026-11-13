-- Public hooks / exports for other resources
exports('GetAccountBalance', function(accountId)
    local row = MySQL.single.await('SELECT balance FROM zyra_banking_accounts WHERE id = ?', { accountId })
    return row and row.balance or 0
end)

exports('AddAccountMoney', function(accountId, amount, reason)
    amount = tonumber(amount) or 0
    if amount <= 0 then return false end
    local affected = MySQL.update.await('UPDATE zyra_banking_accounts SET balance = balance + ? WHERE id = ?', { amount, accountId })
    if affected and affected > 0 then
        Accounts.AddTransaction(accountId, 'deposit', amount, reason or 'Export deposit')
        return true
    end
    return false
end)

exports('RemoveAccountMoney', function(accountId, amount, reason)
    amount = tonumber(amount) or 0
    if amount <= 0 then return false end
    local row = MySQL.single.await('SELECT balance FROM zyra_banking_accounts WHERE id = ?', { accountId })
    if not row or row.balance < amount then return false end
    MySQL.update.await('UPDATE zyra_banking_accounts SET balance = balance - ? WHERE id = ?', { amount, accountId })
    Accounts.AddTransaction(accountId, 'withdrawal', amount, reason or 'Export withdraw')
    return true
end)
