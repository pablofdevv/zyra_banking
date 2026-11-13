IsInside = false

local function drawBankMarker(coords)
    DrawMarker(
        Config.Marker.type,
        coords.x, coords.y, coords.z,
        0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
        Config.Marker.size.x, Config.Marker.size.y, Config.Marker.size.z,
        Config.Marker.color[1], Config.Marker.color[2], Config.Marker.color[3], Config.Marker.color[4],
        Config.Marker.bobUpAndDown, Config.Marker.faceCamera, 1, Config.Marker.rotate, nil, nil, false
    )
end

for _, bankLocation in ipairs(Config.Banks) do
    local bankPoint = lib.points.new({
        coords = bankLocation,
        distance = 2.0,
    })

    local blip = AddBlipForCoord(bankLocation.x, bankLocation.y, bankLocation.z)
    SetBlipSprite(blip, 108)
    SetBlipScale(blip, 0.8)
    SetBlipColour(blip, 4)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString('Banco')
    EndTextCommandSetBlipName(blip)

    function bankPoint:nearby()
        if not IsInside then
            drawBankMarker(self.coords)
            if self.currentDistance < 1.5 and IsControlJustReleased(0, 38) then
                OpenZyraBank()
            end
        end
    end

    function bankPoint:onEnter()
        lib.showTextUI('[E] - Acceder al banco')
    end

    function bankPoint:onExit()
        lib.hideTextUI()
    end
end

CreateThread(function()
    SetNuiFocus(false, false)
    IsInside = false
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    SetNuiFocus(false, false)
    IsInside = false
    lib.hideTextUI()
end)
