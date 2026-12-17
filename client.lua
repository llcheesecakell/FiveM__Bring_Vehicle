local lastVehicle = nil
local currentDriver = nil
local isBeingDriven = false
local blip = nil

-- Track when player exits a vehicle
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(1000)
        local ped = PlayerPedId()
        
        if IsPedInAnyVehicle(ped, false) then
            lastVehicle = GetVehiclePedIsIn(ped, false)
        end
    end
end)

-- Function to send SMS-like notification
function SendNotification(message)
    SetNotificationTextEntry("STRING")
    AddTextComponentString(message)
    DrawNotification(false, true)
end

-- Function to check if position is on a road
function IsPositionOnRoad(x, y, z)
    local streetName1, streetName2 = GetStreetNameAtCoord(x, y, z)
    return streetName1 ~= 0 or streetName2 ~= 0
end

-- Register the /bring command
RegisterCommand('bring', function(source, args, rawCommand)
    if isBeingDriven then
        SendNotification("~y~A vehicle is already on its way!")
        return
    end
    
    if lastVehicle and DoesEntityExist(lastVehicle) then
        if IsVehicleDriveable(lastVehicle, false) then
            BringVehicleToPlayer()
        else
            SendNotification("~r~Your vehicle is not driveable!")
        end
    else
        SendNotification("~r~No vehicle found to bring!")
    end
end, false)

-- Add help text
TriggerEvent('chat:addSuggestion', '/bring', 'Have your car driven to your location', {})

function BringVehicleToPlayer()
    local playerPed = PlayerPedId()
    local playerCoords = GetEntityCoords(playerPed)
    local vehicleCoords = GetEntityCoords(lastVehicle)
    local distance = #(playerCoords - vehicleCoords)
    
    -- Create blip on minimap
    if blip then
        RemoveBlip(blip)
    end
    
    blip = AddBlipForEntity(lastVehicle)
    SetBlipSprite(blip, 1)
    SetBlipColour(blip, 3)
    SetBlipRoute(blip, true)
    SetBlipRouteColour(blip, 3)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString("Your Car Coming")
    EndTextCommandSetBlipName(blip)
    
    -- Remove existing driver if any
    if currentDriver and DoesEntityExist(currentDriver) then
        DeleteEntity(currentDriver)
        currentDriver = nil
    end
    
    -- Create NPC driver
    local driverModelHash = GetHashKey("s_m_m_autoshop_01")
    RequestModel(driverModelHash)
    while not HasModelLoaded(driverModelHash) do
        Citizen.Wait(10)
    end
    
    -- Make sure the vehicle exists before creating driver
    if not DoesEntityExist(lastVehicle) then
        SendNotification("~r~Vehicle no longer exists!")
        return
    end
    
    -- Create driver ped inside the vehicle
    currentDriver = CreatePedInsideVehicle(lastVehicle, 26, driverModelHash, -1, true, false)
    
    -- Check if driver was created successfully
    if currentDriver == 0 or not DoesEntityExist(currentDriver) then
        SendNotification("~r~Failed to create driver!")
        currentDriver = nil
        return
    end
    
    SetPedIntoVehicle(currentDriver, lastVehicle, -1)
    SetEntityAsMissionEntity(currentDriver, true, true)
    SetBlockingOfNonTemporaryEvents(currentDriver, true)
    
    -- Make driver look like a chauffeur
    SetPedRandomComponentVariation(currentDriver, true)
    SetPedArmour(currentDriver, 100)
    SetPedCanRagdoll(currentDriver, false)
    
    -- Set driver attributes for smooth driving
    SetDriverAbility(currentDriver, 1.0)
    SetDriverAggressiveness(currentDriver, 0.0)
    
    -- Make the driver ignore traffic lights and drive more aggressively for long distances
    SetDriverAggressiveness(currentDriver, 1.0)
    
    -- Clear vehicle tasks and send to player with initial navigation
    ClearPedTasksImmediately(currentDriver)
    TaskVehicleDriveToCoord(currentDriver, lastVehicle, playerCoords.x, playerCoords.y, playerCoords.z, 15.0, 0, GetEntityModel(lastVehicle), 447, 1.0, true)
    
    isBeingDriven = true
    
    -- Show initial distance
    local initialDistance = math.floor(#(GetEntityCoords(PlayerPedId()) - GetEntityCoords(lastVehicle)))
    SendNotification("~g~Your car is on its way! Distance: " .. initialDistance .. "m")
    
    -- Monitor the vehicle's arrival
    Citizen.CreateThread(function()
        local arrived = false
        local stoppingDistance = 15.0
        local lastUpdateTime = 0
        local lastDistanceCheck = 0
        
        while isBeingDriven do
            Citizen.Wait(1000)
            
            -- Check if vehicle still exists
            if not DoesEntityExist(lastVehicle) then
                Cleanup()
                break
            end
            
            if not IsVehicleDriveable(lastVehicle, false) then
                Cleanup()
                break
            end
            
            -- Check if driver still exists and is in vehicle
            if currentDriver and DoesEntityExist(currentDriver) then
                if not IsPedInVehicle(currentDriver, lastVehicle, false) then
                    -- Driver fell out or something, try to put them back
                    TaskWarpPedIntoVehicle(currentDriver, lastVehicle, -1)
                    Citizen.Wait(500)
                end
            else
                -- Driver vanished, clean up
                Cleanup()
                break
            end
            
            -- Get FRESH coordinates every time for accurate distance
            local freshPlayerCoords = GetEntityCoords(PlayerPedId())
            local freshVehicleCoords = GetEntityCoords(lastVehicle)
            local distanceToPlayer = #(freshPlayerCoords - freshVehicleCoords)
            
            -- Update navigation periodically based on distance
            local currentTime = GetGameTimer()
            local updateInterval = 5000
            
            if distanceToPlayer < 100.0 then
                updateInterval = 3000
            end
            if distanceToPlayer < 50.0 then
                updateInterval = 1500
            end
            
            -- Update navigation
            if currentDriver and DoesEntityExist(currentDriver) and not arrived then
                if currentTime - lastUpdateTime > updateInterval then
                    if distanceToPlayer > stoppingDistance then
                        local drivingStyle = 447
                        if distanceToPlayer > 200.0 then
                            drivingStyle = 786603
                        end
                        
                        TaskVehicleDriveToCoord(currentDriver, lastVehicle, freshPlayerCoords.x, freshPlayerCoords.y, freshPlayerCoords.z, 15.0, 0, GetEntityModel(lastVehicle), drivingStyle, 1.0, true)
                        lastUpdateTime = currentTime
                    end
                end
            end
            
            -- Check if vehicle is stuck
            if distanceToPlayer > 50.0 and currentTime - lastDistanceCheck > 10000 then
                local oldPos = freshVehicleCoords
                Citizen.Wait(5000)
                local newPos = GetEntityCoords(lastVehicle)
                local movedDistance = #(oldPos - newPos)
                
                if movedDistance < 2.0 and currentDriver and DoesEntityExist(currentDriver) then
                    ClearPedTasks(currentDriver)
                    Citizen.Wait(500)
                    TaskVehicleDriveToCoord(currentDriver, lastVehicle, freshPlayerCoords.x, freshPlayerCoords.y, freshPlayerCoords.z, 15.0, 0, GetEntityModel(lastVehicle), 447, 1.0, true)
                end
                
                lastDistanceCheck = currentTime
            end
            
            -- Show accurate distance notification occasionally
            if distanceToPlayer > 50.0 and math.random(8) == 1 then
                SendNotification("~y~Your car is " .. math.floor(distanceToPlayer) .. "m away...")
            end
            
            -- When getting close, let the NPC naturally slow down and stop
            if distanceToPlayer < stoppingDistance and not arrived then
                arrived = true
                
                -- Don't force stop, let the NPC naturally brake
                if currentDriver and DoesEntityExist(currentDriver) then
                    TaskVehicleDriveToCoord(currentDriver, lastVehicle, freshPlayerCoords.x, freshPlayerCoords.y, freshPlayerCoords.z, 0.0, 0, GetEntityModel(lastVehicle), 447, 1.0, true)
                end
                
                -- Wait for the car to naturally come to a stop
                local vehicleSpeed = GetEntitySpeed(lastVehicle) * 3.6
                local waitedForStop = 0
                
                repeat
                    Citizen.Wait(200)
                    
                    -- Check if entities still exist
                    if not DoesEntityExist(lastVehicle) or not DoesEntityExist(currentDriver) then
                        Cleanup()
                        return
                    end
                    
                    vehicleSpeed = GetEntitySpeed(lastVehicle) * 3.6
                    waitedForStop = waitedForStop + 200
                    
                    -- If it's been too long, gently help stop
                    if waitedForStop > 5000 and vehicleSpeed > 5 then
                        if currentDriver and DoesEntityExist(currentDriver) then
                            TaskVehicleTempAction(currentDriver, lastVehicle, 1, 2000)
                        end
                    end
                until vehicleSpeed < 2.0 or waitedForStop > 10000
                
                -- Small pause for natural feel
                Citizen.Wait(1000)
                
                -- Check again before exit
                if not DoesEntityExist(lastVehicle) or not DoesEntityExist(currentDriver) then
                    Cleanup()
                    return
                end
                
                -- Now handle the driver exit
                HandleDriverExit()
                break
            end
        end
    end)
end

function HandleDriverExit()
    -- Check if entities still exist
    if not currentDriver or not DoesEntityExist(currentDriver) then
        Cleanup()
        return
    end
    
    if not lastVehicle or not DoesEntityExist(lastVehicle) then
        Cleanup()
        return
    end
    
    -- Let the NPC idle in the car for a moment
    Citizen.Wait(1500)
    
    -- Check again
    if not DoesEntityExist(currentDriver) or not DoesEntityExist(lastVehicle) then
        Cleanup()
        return
    end
    
    -- Get the car position and heading BEFORE exiting
    local carPos = GetEntityCoords(lastVehicle)
    local carHeading = GetEntityHeading(lastVehicle)
    
    -- Task the driver to leave the vehicle with proper animation
    TaskLeaveVehicle(currentDriver, lastVehicle, 64)
    
    -- Wait for the exit animation to complete
    Citizen.Wait(2500)
    
    -- Check again
    if not DoesEntityExist(currentDriver) then
        Cleanup()
        return
    end
    
    -- STEP 1: Walk back 10 steps (approximately 5 meters behind the car)
    local behindCarX = carPos.x + (-math.sin(math.rad(carHeading)) * -5.0)
    local behindCarY = carPos.y + (math.cos(math.rad(carHeading)) * -5.0)
    
    -- Get ground Z for behind position
    local groundFound, groundZ = GetGroundZFor_3dCoord(behindCarX, behindCarY, carPos.z + 10.0, 0)
    if not groundFound then
        groundZ = carPos.z
    end
    
    -- Walk back behind the car first
    TaskGoStraightToCoord(currentDriver, behindCarX, behindCarY, groundZ, 1.0, 5000, 0.0, 0.0)
    
    -- After reaching behind the car, choose left or right randomly
    Citizen.SetTimeout(6000, function()
        if currentDriver and DoesEntityExist(currentDriver) then
            -- Get current position after walking back
            local currentPos = GetEntityCoords(currentDriver)
            
            -- Randomly choose left or right
            local direction = 1
            if math.random(2) == 1 then
                direction = -1
            end
            
            -- Calculate position to the left or right
            local walkDistance = 10.0
            local sideX = currentPos.x + (-math.sin(math.rad(carHeading - (90 * direction))) * walkDistance)
            local sideY = currentPos.y + (math.cos(math.rad(carHeading - (90 * direction))) * walkDistance)
            
            -- Get ground Z for side position
            local sideGroundFound, sideGroundZ = GetGroundZFor_3dCoord(sideX, sideY, currentPos.z + 10.0, 0)
            if not sideGroundFound then
                sideGroundZ = currentPos.z
            end
            
            -- Check if the side position is on road
            local isRoad = IsPositionOnRoad(sideX, sideY, sideGroundZ)
            
            -- If the chosen side is on road, try the other side
            if isRoad then
                direction = direction * -1
                sideX = currentPos.x + (-math.sin(math.rad(carHeading - (90 * direction))) * walkDistance)
                sideY = currentPos.y + (math.cos(math.rad(carHeading - (90 * direction))) * walkDistance)
                
                sideGroundFound, sideGroundZ = GetGroundZFor_3dCoord(sideX, sideY, currentPos.z + 10.0, 0)
                if not sideGroundFound then
                    sideGroundZ = currentPos.z
                end
            end
            
            -- Walk to the side
            TaskGoStraightToCoord(currentDriver, sideX, sideY, sideGroundZ, 1.0, 10000, 0.0, 0.0)
            
            -- Continue walking
            Citizen.SetTimeout(11000, function()
                if currentDriver and DoesEntityExist(currentDriver) then
                    local finalPos = GetEntityCoords(currentDriver)
                    
                    local continueX = finalPos.x + (-math.sin(math.rad(carHeading - (90 * direction))) * 15.0)
                    local continueY = finalPos.y + (math.cos(math.rad(carHeading - (90 * direction))) * 15.0)
                    
                    local continueGroundFound, continueGroundZ = GetGroundZFor_3dCoord(continueX, continueY, finalPos.z + 10.0, 0)
                    if not continueGroundFound then
                        continueGroundZ = finalPos.z
                    end
                    
                    TaskGoStraightToCoord(currentDriver, continueX, continueY, continueGroundZ, 1.0, 15000, 0.0, 0.0)
                    
                    -- Finally stop and stand
                    Citizen.SetTimeout(16000, function()
                        if currentDriver and DoesEntityExist(currentDriver) then
                            ClearPedTasks(currentDriver)
                            TaskStandStill(currentDriver, -1)
                        end
                    end)
                end
            end)
        end
    end)
    
    -- Let the NPC live for 1 minute after arriving before deleting
    Citizen.SetTimeout(60000, function()
        if currentDriver and DoesEntityExist(currentDriver) then
            DeleteEntity(currentDriver)
            currentDriver = nil
        end
    end)
    
    -- Remove blip
    if blip then
        RemoveBlip(blip)
        blip = nil
    end
    
    isBeingDriven = false
end

function Cleanup()
    isBeingDriven = false
    
    if currentDriver and DoesEntityExist(currentDriver) then
        ClearPedTasksImmediately(currentDriver)
        DeleteEntity(currentDriver)
        currentDriver = nil
    end
    
    if blip then
        RemoveBlip(blip)
        blip = nil
    end
end

-- Cleanup if player enters the vehicle while it's being driven
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(1000)
        local ped = PlayerPedId()
        
        if isBeingDriven and lastVehicle and DoesEntityExist(lastVehicle) then
            if IsPedInVehicle(ped, lastVehicle, false) then
                Cleanup()
            end
        end
    end
end)

-- Cleanup on resource stop
AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        Cleanup()
    end
end)