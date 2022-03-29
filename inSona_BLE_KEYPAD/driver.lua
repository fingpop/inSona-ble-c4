g_DeviceID = Properties["ID"]
DriverHelper = {}
DriverHelper.DebugMode = false
DriverHelper.DriverVersion = "1.02"
DriverHelper.DebugTime = 45;

gLedStatus = {}
function OnPropertyChanged(strProperty)
    local prop = Properties[strProperty]
    -- print(strProperty)

    if (strProperty == "ID") then
        g_DeviceID = prop
    elseif (strProperty == "Black Led") then
        if (prop == "true") then
            C4:SendToProxy(1, "Command", {
                Content = "BlackLedOn",
                DeviceID = g_DeviceID
            })
        else
            C4:SendToProxy(1, "Command", {
                Content = "BlackLedOff",
                DeviceID = g_DeviceID
            })
        end
    elseif (strProperty == "Debug Mode") then
        DriverHelper.DebugMode = (prop == "true");
        if (DriverHelper.DebugMode) then
            DriverHelper.DebugTimer = DriverHelper.AddTimer(DriverHelper.DebugTimer, DriverHelper.DebugTime, "MINUTES",
                false)
        else
            DriverHelper.DebugTimer = DriverHelper.KillTimer(DriverHelper.DebugTimer)
        end
        C4:AllowExecute(DriverHelper.DebugMode)
    elseif (strProperty == "Driver Version") then
        DriverHelper.DriverVersion = prop
    end

end

function ExecuteCommand(strCommand, tParams)
    print("ExecuteCommand function call with : " .. strCommand)
    if (strCommand == "SetBlackLed") then
        if (tParams.BlackLed == "true") then
            C4:SendToProxy(1, "Command", {
                Content = "BlackLedOn",
                DeviceID = g_DeviceID
            })
        else
            C4:SendToProxy(1, "Command", {
                Content = "BlackLedOff",
                DeviceID = g_DeviceID
            })
        end
    elseif (strCommand == "StatusLedOff") then
        C4:SendToProxy(1, "Command", {
            Content = "StatusLedOff",
            DeviceID = g_DeviceID
        })
    elseif (strCommand == "Button 1 LED") then
        if (tParams.Ledset == "on") then
            C4:SendToProxy(1, "Command", {
                Content = "SetLedOn",
                DeviceID = g_DeviceID,
                BUTTON_ID = 17
            })
        else
            C4:SendToProxy(1, "Command", {
                Content = "SetLedOff",
                DeviceID = g_DeviceID,
                BUTTON_ID = 17
            })
        end
    elseif (strCommand == "Button 2 LED") then
        if (tParams.Ledset == "on") then
            C4:SendToProxy(1, "Command", {
                Content = "SetLedOn",
                DeviceID = g_DeviceID,
                BUTTON_ID = 18
            })
        else
            C4:SendToProxy(1, "Command", {
                Content = "SetLedOff",
                DeviceID = g_DeviceID,
                BUTTON_ID = 18
            })
        end
    elseif (strCommand == "Button 3 LED") then
        if (tParams.Ledset == "on") then
            C4:SendToProxy(1, "Command", {
                Content = "SetLedOn",
                DeviceID = g_DeviceID,
                BUTTON_ID = 19
            })
        else
            C4:SendToProxy(1, "Command", {
                Content = "SetLedOff",
                DeviceID = g_DeviceID,
                BUTTON_ID = 19
            })
        end
    elseif (strCommand == "Button 4 LED") then
        if (tParams.Ledset == "on") then
            C4:SendToProxy(1, "Command", {
                Content = "SetLedOn",
                DeviceID = g_DeviceID,
                BUTTON_ID = 20
            })
        else
            C4:SendToProxy(1, "Command", {
                Content = "SetLedOff",
                DeviceID = g_DeviceID,
                BUTTON_ID = 20
            })
        end
    elseif (strCommand == "Button 5 LED") then
        if (tParams.Ledset == "on") then
            C4:SendToProxy(1, "Command", {
                Content = "SetLedOn",
                DeviceID = g_DeviceID,
                BUTTON_ID = 21
            })
        else
            C4:SendToProxy(1, "Command", {
                Content = "SetLedOff",
                DeviceID = g_DeviceID,
                BUTTON_ID = 21
            })
        end
    elseif (strCommand == "Button 6 LED") then
        if (tParams.Ledset == "on") then
            C4:SendToProxy(1, "Command", {
                Content = "SetLedOn",
                DeviceID = g_DeviceID,
                BUTTON_ID = 22
            })
        else
            C4:SendToProxy(1, "Command", {
                Content = "SetLedOff",
                DeviceID = g_DeviceID,
                BUTTON_ID = 22
            })
        end
    else
        print("UnSupport Command")
    end
end

function ReceivedFromProxy(idBinding, strCommand, tParams)
    print("ReceivedFromProxy strCommand: " .. strCommand .. ", idBinding: " .. idBinding)
    if (nil ~= tParams) then
        for k, v in pairs(tParams) do
            print(k .. ": " .. v)
        end
    end

    if (strCommand == "KEYPAD_BUTTON_ACTION") then
        local btn_id = tonumber(tParams['BUTTON_ID']) + 1
        local btn_act = tonumber(tParams['ACTION'])
        if (string.sub(tParams["DeviceID"], 1, 12) == string.sub(g_DeviceID, 1, 12)) then
            if (btn_act == 0) then
                local eventName = "Button" .. btn_id .. " Tap";
                print(eventName);
                C4:FireEvent(eventName);
            else
                local eventName = "Button" .. btn_id .. " Release";
                print(eventName);
                C4:FireEvent(eventName);
            end

        end
    elseif (strCommand == "SetID") then

        if (tonumber(tParams['deviceID']) == DeviceID) then
            print(tParams['ID'])
            C4:UpdateProperty("ID", tParams['ID'])
            g_DeviceID = tParams['ID']
        end

    end
end

function OnBindingChanged(idBinding, strClass, bIsBound)
    print("OnBindingChanged: Binding = " .. idBinding .. "; strClass = " .. strClass .. "; Bound = " ..
              tostring(bIsBound))
    if (strClass == "BUTTON_LINK") then
        if (bIsBound) then
            C4:SendToProxy(idBinding, "REQUEST_BUTTON_COLORS", {})
            -- C4:SendToProxy(idBinding, "BUTTON_COLORS", {})
            -- local k = tonumber(idBinding) -100
            -- gKeypadInfo[k].LED_BEHAVIOR = 0
            -- gKeypadInfo[k].OFF_COLOR = "000000"
            -- gKeypadInfo[k].ON_COLOR = "0000ff"
            -- C4:SendToProxy(5301, "KEYPAD_BUTTON_INFO", {BUTTON_ID = k,  LED_BEHAVIOR = 0, ON_COLOR = "0000ff", OFF_COLOR = "000000", LOCK_COLORS = true})
            -- C4:UpdateProperty("Keypad Info", table2string(gKeypadInfo))
        end
    else
        print("OnBindingChanged: Unknown Binding = " .. idBinding .. "; strClass = " .. strClass .. "; Bound = " ..
                  tostring(bIsBound))
    end
end

function table2string(obj)
    local lua = ""
    local t = type(obj)
    if t == "number" then
        lua = lua .. obj
    elseif t == "boolean" then
        lua = lua .. tostring(obj)
    elseif t == "string" then
        lua = lua .. string.format("%q", obj)
    elseif t == "table" then
        lua = lua .. "{"
        for k, v in pairs(obj) do
            lua = lua .. "[" .. table2string(k) .. "]=" .. table2string(v) .. ","
        end
        lua = lua .. "}"
    elseif t == "nil" then
        return nil
    else
        error("can not serialize a " .. t .. " type.")
    end
    -- lua = string.gsub(lua , ",}" , "}")
    return lua
end

function OnTimerExpired(idTimer)
    if (idTimer == "UpdateUserDefinedKey") then
        C4:UpdateProperty("Keypad Info", table2string(gKeypadInfo))
        print("Update User Defined Key ...")
    elseif (idTimer == UpdateKeypadInfo) then
        OnPropertyChanged("Keypad Info")
    elseif (idTimer == DriverHelper.DebugTimer) then
        DriverHelper.DebugMode = false;
        C4:UpdateProperty("Debug Mode", "false");
        C4:AllowExecute(DriverHelper.DebugMode)
    end
end

function DriverHelper.AddTimer(timer, count, units, recur)
    local newTimer
    if (recur == nil) then
        recur = false
    end
    if (timer and timer ~= 0) then
        DriverHelper.KillTimer(timer)
    end

    newTimer = C4:AddTimer(count, units, recur)
    return newTimer
end

function DriverHelper.KillAllTimers()
    for k, v in pairs(DriverHelper or {}) do
        if (type(v) == 'number') then
            DriverHelper[k] = DriverHelper.KillTimer(DriverHelper[k])
        end
    end
end

function DriverHelper.KillTimer(timer)
    if (timer and type(timer) == 'number') then
        return (C4:KillTimer(timer))
    else
        return (0)
    end
end

function GetDeviceID()

    C4:SendToProxy(1, "GET_ID", {
        ["deviceID"] = DeviceID,
        ["name"] = DeviceName
    }, "NOTIFY");

end

function OnDriverLateInit()
    DeviceID = C4:GetDeviceID()
    tFilter = {
        DeviceIds = DeviceID
    }
    local c = C4:GetDevices(tFilter)
    for k, v in pairs(c) do
        DeviceName = v.deviceName
    end

    GetDeviceID()

end

-- UpdateKeypadInfo = C4:AddTimer(math.random(1,3),"SECONDS", false) 
C4:UpdateProperty("Driver Version", DriverHelper.DriverVersion)
C4:UpdateProperty("Debug Mode", "false")

for k, v in pairs(Properties) do
    OnPropertyChanged(k)
end

