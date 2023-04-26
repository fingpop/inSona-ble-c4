DriverHelper = {}
DriverHelper.DebugMode = true
DriverHelper.DebugTime = 45
currentLevel = 0
PROTOCAL_BINDING = 1
PROXY_BINDING = 5001
gDriverVersion = 1.05
level_target = tonumber(Properties["Blind Level"])

gDbgPrint = false

function dbg(strDebugText) ---打印日志方法
    if (gDbgPrint) then
        print(strDebugText)
    end
end

function OnPropertyChanged(strProperty) ---驱动属性设置修改
    local propVal = Properties[strProperty]
    dbg("strProperty = " .. strProperty .. "Changed to : " .. propVal)
    if (strProperty == "Debug Mode") then
        if (DriverHelper.DebugMode) then
            gDbgPrint = true
            DriverHelper.DebugTime = DriverHelper.AddTimer(DriverHelper.DebugTime, DriverHelper.DebugTime, "MINUTES",
                false)
        else
            gDbgPrint = false
            DriverHelper.DebugTime = DriverHelper.KillTimer(DriverHelper.DebugTime)
        end
        C4:AllowExecute(DriverHelper.DebugMode)
    elseif (strProperty == "Device ID") then
        gAddr = propVal

    elseif (strProperty == "UP DOWN Invert") then
        gUpDown = propVal

        -- MySendToProxy(PROTOCAL_BINDING,"Command",{Content = "SetUpDwon",LEVEL = gUpDown,ADDRESS = gAddr})
    end

end

function OnBindingChanged(idBinding, strClass, bIsBound)
    dbg("OnBindingChanged idBinding:" .. idBinding .. ", strClass:" .. strClass .. ", bIsBound:" .. tostring(bIsBound));
    -- if (strClass == "Dooya_485_Service" and bIsBound) then
    -- 	MySendToProxy(PROTOCAL_BINDING, "Set_Address", {ADDRESS = gAddr});
    -- end
end

function ReceivedFromProxy(idBinding, strCommand, tParams)
    print("ReceivedFromProxy strCommand: " .. strCommand .. ", idBinding: " .. idBinding)
    if (nil ~= tParams) then
        for k, v in pairs(tParams) do
            dbg(k .. ": " .. v)
        end
    end
    if (idBinding == 5001) then
        local level = 0
        if (tParams ~= nil) then
            level = tonumber(tParams.LEVEL_TARGET)
        end
        if (strCommand == "SET_LEVEL_TARGET") then

            SetLevel(tonumber(tParams.LEVEL_TARGET))

            level_target = tParams.LEVEL_TARGET
        elseif (strCommand == "UP") then
            SetLevel(100)
            -- gBlindCMDFlag = true
        elseif (strCommand == "DOWN") then
            SetLevel(0)
            -- gBlindCMDFlag = true
        elseif (strCommand == "TOGGLE") then
            -- gBlindCMDFlag = true

            SetLevel(level)
        elseif (strCommand == "STOP") then
            MySendToProxy(PROTOCAL_BINDING, "BLE_COMMAND", {
                ["CmdType"] = "Blind",
                ["Command"] = "Command",
                ["Level"] = 101,
                ["MacAdd"] = gAddr
            }, "NOTIFY")
        end
        C4:UpdateProperty("Blind Level", level_target)
        MySendToProxy(PROXY_BINDING, "STOPPED", {
            LEVEL = level_target
        }, "NOTIFY")
    elseif (strCommand == "BLE_STATE") then
        if (tParams["ID"] == string.upper(gAddr)) then
            local level = tonumber(tParams.LEVEL)
            if (level < 5) then
                level = 0
            end
            level_target = level

            -- MySendToProxy(PROXY_BINDING,"MOVING",{LEVEL = level, LEVEL_TARGET = level_target, RAMP_RATE = -1},"NOTIFY")	
            C4:UpdateProperty("Blind Level", level)

            MySendToProxy(PROXY_BINDING, "STOPPED", {
                LEVEL = level
            }, "NOTIFY")
        end
    elseif (strCommand == "SetID") then
        local id = tParams.ID
        local name = tParams.NAME
        local displayname = C4:GetDeviceDisplayName(C4:GetDeviceID())

        if (id == displayname) then
            C4:UpdateProperty("Device ID", tParams.ID)
            OnPropertyChanged("Device ID")
            C4:RenameDevice(C4:GetProxyDevices(), name)
        end

        -- C4:UpdateProperty("Blind ID Status", tParams.Content)
    end
end

function SetLevel(level)
    -- print(level)
    local tmp = level

    MySendToProxy(PROTOCAL_BINDING, "BLE_COMMAND", {
        ["CmdType"] = "Blind",
        ["Command"] = "Command",
        ["Level"] = tmp,
        ["MacAdd"] = gAddr
    }, "NOTIFY")

end

function ExecuteCommand(strCommand, tParams)
    dbg("ExecuteCommand function called with : " .. strCommand)
    if (strCommand == "LUA_ACTION" and tParams ~= nil) then
        for cmd, cmdv in pairs(tParams) do
            if cmd == "ACTION" then
                if (cmdv == "SetAddress") then
                    MySendToProxy(PROTOCAL_BINDING, "Command", {
                        Content = "Set_Address",
                        ADDRESS = gAddr
                    })
                elseif (cmdv == "DeleteMotorLevel") then
                    MySendToProxy(PROTOCAL_BINDING, "Command", {
                        Content = "DELETE_LEVEL",
                        ADDRESS = gAddr
                    })
                elseif (cmdv == "SetUpLevel") then
                    MySendToProxy(PROTOCAL_BINDING, "Command", {
                        Content = "SET_UP_LEVEL",
                        ADDRESS = gAddr
                    })
                elseif (cmdv == "SetDownLevel") then
                    MySendToProxy(PROTOCAL_BINDING, "Command", {
                        Content = "SET_DOWN_LEVEL",
                        ADDRESS = gAddr
                    })
                elseif (cmdv == "RestoreToFactory") then
                    MySendToProxy(PROTOCAL_BINDING, "Command", {
                        Content = "RestoreToFactory",
                        ADDRESS = gAddr
                    })
                end
            else
                dbg("From ExecuteCommand Function - Undefined Command, Key: " .. cmd .. "  Value: " .. cmdv)
            end
        end
    end
end

function MySendToProxy(idBinding, strCommand, tParams)
    C4:SendToProxy(idBinding, strCommand, tParams)
end

function DriverHelper.AddTimer(timer, count, units, recur) -- 添加计时器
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

function DriverHelper.KillAllTimers() -- 杀掉所有计时器
    for k, v in pairs(DriverHelper or {}) do
        if (type(v) == 'number') then
            DriverHelper[k] = DriverHelper.KillTimer(DriverHelper[k])
        end
    end
end

function DriverHelper.KillTimer(timer) -- 杀掉计时器
    if (timer and type(timer) == 'number') then
        return (C4:KillTimer(timer))
    else
        return (0)
    end
end

function UpdateDeviceInfo()

    local displayname = C4:GetDeviceDisplayName(C4:GetDeviceID())
    C4:SendToProxy(1, "GET_ID", {
        name = displayname
    })
end

function OnDriverLateInit()
    UpdateDeviceInfo()

end

C4:UpdateProperty("Driver Version", gDriverVersion)
for k, v in pairs(Properties) do
    OnPropertyChanged(k)
end

