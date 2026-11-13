-- Zyra Banking debug helpers (compat layer)
function BankingDebug(...)
    if Config.Debug then
        print('[^6zyra_banking^0]', ...)
    end
end
