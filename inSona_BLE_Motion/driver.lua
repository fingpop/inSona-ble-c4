--
-- Untitled.lua
ProxyHelper = {};
ProxyHelper.DriverVersion = "1.1";
g_SubnetID = Properties["Mac Addr"];
gC4CMDflag = false
G_FIRST_GET = Properties["getid"];

-- temp_LightLevel = tonumber(Properties["LastStatus"])

-- C4:SetPropertyAttribs("SceneData", 1)
DriverHelper = {};

function dbg(strDebugText)
    print(strDebugText)
end

function OnPropertyChanged(strProperty)
    local propVal = Properties[strProperty];
    dbg("strProperty = " .. strProperty .. " changed to: " .. propVal)

    if (strProperty == "Mac Addr") then
        g_MacAdd = propVal
    elseif (strProperty == "Debug Mode") then
        DriverHelper.DebugMode = (propVal == "true");
        if (DriverHelper.DebugMode) then
            C4:AllowExecute(DriverHelper.DebugMode)
        else

            gDbgPrint = false
        end

    end
end

function ExecuteCommand(strCommand, tParams)
    dbg("ExecuteCommand function called with : " .. strCommand)
    if (tParams == nil) then
        dbg("From ExecuteCommand Function - Unutilized command: " .. strCommand)
    end
    if (strCommand == "LUA_ACTION" and tParams ~= nil) then
        for cmd, cmdv in pairs(tParams) do
            dbg(cmd .. ":" .. cmdv)
            if cmd == "ACTION" then
                if (cmdv == "ON" or cmdv == "OFF" or cmdv == "QueryState") then
                    SendCommand(cmdv);
                end
            else
                dbg("From ExecuteCommand Function - Undefined Command, Key: " .. cmd .. "  Value: " .. cmdv)
            end
        end
    end
end

function ReceivedFromProxy(idBinding, strCommand, tParams)
    dbg("ReceivedFromProxy strCommand: " .. strCommand .. ", idBinding: " .. idBinding)
    if (nil ~= tParams) then
        for k, v in pairs(tParams) do
            dbg(k .. ": " .. v)
        end

    end

    if (strCommand == "SENSOR_STATUS") then
        -- print(111111)
        if (tParams["DeviceID"] == string.upper(g_MacAdd)) then
            C4:SendToProxy(5001, "CLOSED", {}, "NOTIFY")
            -- DriverHelper.SensorTimer = DriverHelper.KillTimer(DriverHelper.SensorTimer)

            DriverHelper.SensorTimer = DriverHelper.AddTimer(DriverHelper.SensorTimer, 35, "SECONDS", false);

        end

    elseif (strCommand == "SetID") then

        if (tonumber(tParams['deviceID']) == DeviceID) then
            print(tParams['ID'])
            C4:UpdateProperty("Mac Addr", tParams['ID'])
            g_MacAdd = tParams['ID']

        end
    end
end

function ParseXml(xml)
    local xml, s = string.gsub(xml, '<?.-?>', '');
    xml = string.gsub(xml, "\n", "");
    xml = string.gsub(xml, "\r", "");
    xml = string.gsub(xml, "\t", "");
    xml = string.gsub(xml, "\"", "\\\"");

    local startIndex, _, tag = string.find(xml, '<(.-)>');
    while startIndex do
        local tagLen = string.len(tag) + 2;
        local endIndex = string.find(xml, "</" .. tag .. ">", startIndex + tagLen);
        if endIndex then
            if (string.sub(xml, endIndex + tagLen + 1, endIndex + tagLen + tagLen) == "<" .. tag .. ">") then
                repeat
                    endIndex = string.find(xml, "</" .. tag .. ">", endIndex + tagLen + 1);
                until (string.sub(xml, endIndex + tagLen + 1, endIndex + tagLen + tagLen) ~= "<" .. tag .. ">")
                local content = string.sub(xml, startIndex + tagLen, endIndex - 1);
                content = string.gsub(content, "</" .. tag .. "><" .. tag .. ">", "},{") .. "},}";
                xml = string.sub(xml, 1, startIndex - 1) .. tag .. "={{" .. content ..
                          string.sub(xml, endIndex + tagLen + 1);
            else
                local content = string.sub(xml, startIndex + tagLen, endIndex - 1);
                if (string.find(content, "<")) then
                    if (string.find(content, "^<!%[%w-%[.-%]%]>$") ~= nil) then
                        content = "\"" .. content .. "\"";
                    else
                        content = "{" .. content .. "}";
                    end
                else
                    local _, _, num = string.find(content, "^([+-]?%d-%.?%d-)$");
                    if (num == nil or content == "") then
                        content = "\"" .. content .. "\"";
                    end
                end
                xml = string.sub(xml, 1, startIndex - 1) .. tag .. "=" .. content .. "," ..
                          string.sub(xml, endIndex + tagLen + 1);
            end
        end

        startIndex, _, tag = string.find(xml, '<(.-)>', startIndex + tagLen);
    end

    xml = 'local t={' .. xml .. '}\r\nreturn t'
    -- dbg(xml)
    return loadstring(xml)()
end

function ExecuteCommand(strCommand, tParams)
    dbg("ExecuteCommand function called with : " .. strCommand)
    if (strCommand == "LUA_ACTION" and tParams ~= nil) then
        for cmd, cmdv in pairs(tParams) do
            if cmd == "ACTION" then
                if (cmdv == "SyncID") then -- 手动获取工程

                    GetDeviceID()

                end
            else
                dbg("From ExecuteCommand Function - Undefined Command, Key: " .. cmd .. "  Value: " .. cmdv)
            end
        end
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

function OnTimerExpired(idTimer)
    if (idTimer == DriverHelper.SensorTimer) then
        C4:SendToProxy(5001, "OPENED", {}, "NOTIFY")

    end

end

function GetDeviceID()

    C4:SendToProxy(1, "GET_ID", {
        ["deviceID"] = DeviceID,
        ["name"] = DeviceName
    }, "NOTIFY");
    G_FIRST_GET = false
    C4:UpdateProperty("getid", "false")

end

function OnDriverLateInit()
    -- G_FIRST_GET = true
    DeviceID = C4:GetDeviceID()
    tFilter = {
        DeviceIds = DeviceID
    }
    local c = C4:GetDevices(tFilter)
    for k, v in pairs(c) do
        DeviceName = v.deviceName
    end
    if (G_FIRST_GET) then
        GetDeviceID()
    end

end

-- SendCommand("QueryState");	
C4:UpdateProperty("Driver Version", ProxyHelper.DriverVersion)

for k, v in pairs(Properties) do
    OnPropertyChanged(k)
end
