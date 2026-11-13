local atmHashes = {}
for _, model in ipairs(Config.ATMModels or {}) do
    atmHashes[#atmHashes + 1] = joaat(model)
end

local nearAtm = false
local atmDist = Config.ATMDistance or 1.6

local function getClosestAtm(maxDist)
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local closestDist, closestEnt

    for i = 1, #atmHashes do
        local obj = GetClosestObjectOfType(coords.x, coords.y, coords.z, maxDist + 1.0, atmHashes[i], false, false, false)
        if obj and obj ~= 0 then
            local oc = GetEntityCoords(obj)
            local dist = #(coords - oc)
            if dist <= maxDist and (not closestDist or dist < closestDist) then
                closestDist = dist
                closestEnt = obj
            end
        end
    end

    return closestEnt, closestDist
end

CreateThread(function()
    while true do
        local sleep = 750
        local ent, dist = getClosestAtm(atmDist + 0.8)
        if ent then
            sleep = 0
            if not IsInside then
                if not nearAtm then
                    nearAtm = true
                    lib.showTextUI('[E] - Usar cajero')
                end
                if dist and dist <= atmDist and IsControlJustReleased(0, 38) then
                    OpenZyraBank()
                end
            end
        else
            if nearAtm then
                nearAtm = false
                lib.hideTextUI()
            end
        end
        Wait(sleep)
    end
end)
