Account = Account or {}

function Account.GenerateId()
    local prefix = Config.IBANPrefix or ''
    local length = Config.IBANLength or 16
    local digits = ''
    for _ = 1, length do
        digits = digits .. tostring(math.random(0, 9))
    end
    return prefix .. digits
end
