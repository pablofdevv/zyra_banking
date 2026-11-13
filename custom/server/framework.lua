Internal = Internal or {}

local function getQBPlayer(src)
    if Config.Framework == 'qbx_core' then
        return exports.qbx_core:GetPlayer(src)
    elseif Config.Framework == 'qb-core' then
        return Framework and Framework.Functions.GetPlayer(src)
    end
    return nil
end

Internal.GetPlayer = getQBPlayer

Internal.GetCitizenId = function(src)
    local player = getQBPlayer(src)
    if not player then return nil end
    return player.PlayerData and player.PlayerData.citizenid
end

Internal.GetPlayerName = function(src)
    local player = getQBPlayer(src)
    if not player then return ('ID %s'):format(src) end
    local char = player.PlayerData and player.PlayerData.charinfo
    if char and char.firstname then
        return ('%s %s'):format(char.firstname, char.lastname or '')
    end
    return player.PlayerData.citizenid or ('ID %s'):format(src)
end

Internal.GetCash = function(src)
    local player = getQBPlayer(src)
    if not player then return 0 end
    return player.PlayerData.money and player.PlayerData.money.cash or 0
end

Internal.GetBank = function(src)
    local player = getQBPlayer(src)
    if not player then return 0 end
    return player.PlayerData.money and player.PlayerData.money.bank or 0
end

Internal.RemoveCash = function(src, amount, reason)
    local player = getQBPlayer(src)
    if not player then return false end
    return player.Functions.RemoveMoney('cash', amount, reason or 'zyra-banking')
end

Internal.AddCash = function(src, amount, reason)
    local player = getQBPlayer(src)
    if not player then return false end
    return player.Functions.AddMoney('cash', amount, reason or 'zyra-banking')
end

Internal.RemoveBank = function(src, amount, reason)
    local player = getQBPlayer(src)
    if not player then return false end
    return player.Functions.RemoveMoney('bank', amount, reason or 'zyra-banking')
end

Internal.AddBank = function(src, amount, reason)
    local player = getQBPlayer(src)
    if not player then return false end
    return player.Functions.AddMoney('bank', amount, reason or 'zyra-banking')
end

Internal.GetJob = function(src)
    local player = getQBPlayer(src)
    if not player or not player.PlayerData then return nil end
    return player.PlayerData.job
end

Internal.IsBoss = function(src)
    local job = Internal.GetJob(src)
    if not job then return false end
    return job.isboss == true
end

Internal.GetSourceByCitizenId = function(citizenid)
    if Config.Framework == 'qbx_core' then
        local player = exports.qbx_core:GetPlayerByCitizenId(citizenid)
        return player and player.PlayerData.source or nil
    elseif Config.Framework == 'qb-core' then
        local player = Framework.Functions.GetPlayerByCitizenId(citizenid)
        return player and player.PlayerData.source or nil
    end
    return nil
end
