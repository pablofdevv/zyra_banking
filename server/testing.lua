-- Optional debug command (only when Config.Debug)
if Config.Debug then
    RegisterCommand('zyrabank_reload', function(src)
        if src == 0 then
            print('[zyra_banking] reload requested from console')
        end
    end, true)
end
