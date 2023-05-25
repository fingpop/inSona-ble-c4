ProxyHelper = {};
ProxyHelper.DriverVersion = "1.06";
ProxyHelper.CommandList = {};
-- g_ServerIPAddress = Properties["IP Address"]
-- g_Port = tonumber(Properties["Port"])
ProxyHelper.SerialData = ""
ProxyHelper.CommandList = {}
ProxyHelper.BindList = {}

DriverHelper = {};
DriverHelper.DebugMode = true;
DriverHelper.DebugTime = 45;
ProxyHelper.TCPReceiveBuf = ""

devcesTable = {}
rooms = {}

inSonaHelper = {}

gSendCommandInterval = 100

-- 封装打印日志
gDbgPrint = false

inSonaLicHelper = inSonaLicHelper or {};
inSonaLicHelper.LicenseFileName = "12AC008CAECA485CCDDBFFC0CEFF63DE"
inSonaLicHelper.DeviceTypeName = "INSBLE";
inSonaLicHelper.DeviceName = "BLE Service";
inSonaLicHelper.LicenseWebService = "http://licsvr.insona.cc/C4DevLicService/";
inSonaLicHelper.RequestKeyTicketId = -1;
inSonaLicHelper.ActionTicketId = -1;
inSonaLicHelper.TrialLicenseTimerCount = 0;
inSonaLicHelper.ReceivedCommunicateRawKey = "";
inSonaLicHelper.ReceivedCommunicateKey = "";
inSonaLicHelper.LicenseAction = "";
inSonaLicHelper.CommunicateLicenseKey = "4334494e545649544164617869616e67";
inSonaLicHelper.BindLicenseKey = "202020202065736e6563694c646e6942";
inSonaLicHelper.unBindLicenseKey = "20202065736e6563694c646e69426e75";
inSonaLicHelper.HasLicense = inSonaLicHelper.HasLicense or false;
inSonaLicHelper.Actions = {
    ["Active license"] = "ActiveV2",
    ["Remove license"] = "RemoveRequest",
    ["Trial license"] = "ActiveV2",
    ["TrialOverTime"] = "TrialOverTime",
    ["Active license V2"] = "ActiveV2",
    ["RecheckV2"] = "RecheckV2"
}

json = require("json")

function dbg(strDebugText)
    if (gDbgPrint) then
        print(strDebugText)
    end
end

-- 属性接口配置
function OnPropertyChanged(strProperty)
    local propVal = Properties[strProperty];
    dbg("strProperty = " .. strProperty .. " changed to: " .. propVal)
    if (strProperty == "License") then
        propVal = string.gsub(propVal, "\r", "");
        propVal = string.gsub(propVal, "\n", "");
        propVal = string.gsub(propVal, "\t", "");
        propVal = string.gsub(propVal, " ", "");
        if (propVal ~= Properties[strProperty]) then
            C4:UpdateProperty(strProperty, propVal);
        end
        inSonaLicHelper.RequstCommunicateKey("Active license V2");
    elseif (strProperty == "Debug Mode") then
        DriverHelper.DebugMode = (propVal == "true");
        if (DriverHelper.DebugMode) then
            DriverHelper.DebugTimer = DriverHelper.AddTimer(DriverHelper.DebugTimer, DriverHelper.DebugTime, "MINUTES",
                false)
            gDbgPrint = true
        else
            DriverHelper.DebugTimer = DriverHelper.KillTimer(DriverHelper.DebugTimer)
            gDbgPrint = false
        end
        C4:AllowExecute(DriverHelper.DebugMode)

    elseif (strProperty == "SendTimer") then

        gSendCommandInterval = tonumber(propVal)
        DriverHelper.UDPSendTimer = DriverHelper.KillTimer(DriverHelper.UDPSendTimer)

        DriverHelper.UDPSendTimer = DriverHelper.AddTimer(DriverHelper.UDPSendTimer, gSendCommandInterval,
            "MILLISECONDS", true);
    elseif (strProperty == "SceneData") then
        gSceneInfo = loadstring("return " .. propVal)()
        if (gSceneInfo == nil) then
            gSceneInfo = {}
        end
    end

end

-- TCP链接

-- 代理接口处理方法
function ReceivedFromProxy(idBinding, strCommand, tParams)
    dbg("ReceivedFromProxy strCommand: " .. strCommand .. ", idBinding: " .. idBinding)
    if (nil ~= tParams) then
        for k, v in pairs(tParams) do
            print(k .. ": " .. v)
        end
    end
    if (idBinding == 1) then
        if (strCommand == "BLE_COMMAND") then
            CommandInterpreter(tParams.CmdType, tParams.Command, tParams.Level, tParams.MacAdd, tParams.time,
                tParams.Temp, tParams.Baohe)
        elseif (strCommand == "GET_ID") then -- 设置设备ID同步

            for k, v in pairs(devcesTable) do
                if (tParams.name == v.did) then
                    C4:SendToProxy(1, "SetID", {
                        ["ID"] = v.did,
                        ['NAME'] = v.name
                    });
                    table.remove(devcesTable, k)
                    return
                end

            end
        end
    end

end

---命令接口处理
function CommandInterpreter(cmdType, command, level, id, time, temp, v)
    local macid = id
    local action = ''
    local set_level = level
    local set_temp = 0
    local transition = 0
    if (time ~= nil) then
        transition = tonumber(time)
    end

    if (transition < 0) then
        transition = 0
    end

    if (cmdType == "Dim") then

        -- if (tonumber(level) == 0) then
        --     action = 'onoff'
        -- elseif (tonumber(level) == 100) then
        --     -- value = 0
        --     action = 'onoff'
        --     set_level = 1
        -- else
        --     action = "level"
        -- end
        action = "level"

        buf = '{"version": 1,"uuid": 1,"method": "c.control","did":"' .. id .. '",' .. '"action": "' .. action ..
                  '","value":[' .. set_level .. '],"transition":' .. transition .. '}'

    elseif (cmdType == "Temp") then
        action = "ctl"
        set_temp = temp
        buf = '{"version": 1,"uuid": 1,"method": "c.control","did":"' .. id .. '",' .. '"action": "' .. action ..
                  '","value":[' .. set_level .. ',' .. set_temp .. '],"transition":' .. transition .. '}'

    elseif (cmdType == "Switch") then
        action = 'onoff'
        buf = '{"version": 1,"uuid": 1,"method": "c.control","did":"' .. id .. '",' .. '"action": "' .. action ..
                  '","value":[' .. set_level .. '],"transition":' .. 0 .. '}'
    elseif (cmdType == 'RGB') then
        action = 'hsl'
        set_temp = temp

        buf = '{"version": 1,"uuid": 1,"method": "c.control","did":"' .. id .. '",' .. '"action": "' .. action ..
                  '","value":[' .. set_level .. ',' .. set_temp .. ',' .. v .. '],"transition":' .. transition .. '}'

    elseif (cmdType == "Blind") then
        if (tonumber(level) == 101) then
            action = 'curtainstop'
            buf = '{"version": 1,"uuid": 1,"method": "c.control","did":"' .. id .. '",' .. '"action": "' .. action ..
                      '","value":[]}'

        else
            action = 'level'
            buf = '{"version": 1,"uuid": 1,"method": "c.control","did":"' .. id .. '",' .. '"action": "' .. action ..
                      '","value":[' .. set_level .. ']}'

        end

    end
    -- hexdump(cmdstr)

    ProxyHelper.AddCommandList(buf)

end

function ProxyHelper.BuildCommand(data)
    return data .. "\r\n"
end

function ProxyHelper.SendCommand(cmd)
    if (inSonaLicHelper.HasActivedLicense() ~= true) then
        return;
    end

    print(cmd)
    C4:SendToNetwork(6001, 8091, ProxyHelper.BuildCommand(cmd))
end

function SendCommandList()
    if (#ProxyHelper.CommandList > 0) then
        ProxyHelper.SendCommand(ProxyHelper.CommandList[1])
        table.remove(ProxyHelper.CommandList, 1)
    end
    -- body
end

function ProxyHelper.AddCommandList(cmd, pos)
    if (pos ~= nil) then
        table.insert(ProxyHelper.CommandList, pos, cmd)
    else
        table.insert(ProxyHelper.CommandList, cmd)
    end
    -- body
end

function table2string(obj) -- table转换为string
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

-- 网络接口
function ReceivedFromNetwork(idBinding, nPort, strData)
    -- print(strData)

    if (strData == nil) then
        return
    end
    ProxyHelper.TCPReceiveBuf = ProxyHelper.TCPReceiveBuf .. strData
    -- print(ProxyHelper.TCPReceiveBuf)

    if (string.sub(ProxyHelper.TCPReceiveBuf, -2) ~= "\r\n") then
        -- print("Incomplete message received ...")
        return
    else
        -- print("Begin to process message received...")
        --
        ProxyHelper.TCPReceiveBuf = string.gsub(ProxyHelper.TCPReceiveBuf, "\r\n", "")
        -- print(ProxyHelper.TCPReceiveBuf)
        -- local tmp = json:decode(ProxyHelper.TCPReceiveBuf)
        -- 拆包

        ProcessReply(ProxyHelper.TCPReceiveBuf)

    end

end

-- 添加驱动程序  C4:AddDevice ()

function OnDeviceAdded(deviceId, tDeviceInfo)
    dbg("Device Added")
    dbg(deviceId)
    dbg(tDeviceInfo)

end

-- 网络数据解析

function ProcessReply(strData)
    print(strData)
    local response = json:decode(strData)
    -- PrintTable(response)

    ProxyHelper.TCPReceiveBuf = ""

    if (response.method == "s.query") then -- 处理同步数据
        rooms = response.rooms
        devcesTable = response.devices
        for k, v in pairs(response.devices) do
            if (v.alive == 1) then
                if (v.type == 1984) then
                    print(
                        "=======灯光========：  " .. "设备ID： " .. v.did .. "      设备名称： " .. v.name ..
                            "========在线=======")
                elseif (v.type == 1218 or v.type == 0) then
                    print(
                        "=======面板========：  " .. "设备ID： " .. v.did .. "      设备名称： " .. v.name ..
                            "========在线=======")
                elseif (v.type == 1860) then
                    print(
                        "=======窗帘========：  " .. "设备ID： " .. v.did .. "      设备名称： " .. v.name ..
                            "========在线=======")

                elseif (v.type == 1344) then
                    print("=======传感器=======：  " .. "设备ID： " .. v.did .. "      设备名称： " ..
                              v.name .. "========在线=======")

                end
            else
                if (v.type == 1984) then
                    print(
                        "=======灯光========：  " .. "设备ID： " .. v.did .. "      设备名称： " .. v.name ..
                            "========不在线=======")
                elseif (v.type == 1218 or v.type == 0) then
                    print(
                        "=======面板========：  " .. "设备ID： " .. v.did .. "      设备名称： " .. v.name ..
                            "========不在线=======")
                elseif (v.type == 1860) then
                    print(
                        "=======窗帘========：  " .. "设备ID： " .. v.did .. "      设备名称： " .. v.name ..
                            "========不在线=======")

                elseif (v.type == 1344) then
                    print("=======传感器=======：  " .. "设备ID： " .. v.did .. "      设备名称： " ..
                              v.name .. "========不在线=======")

                end

            end
        end

    elseif (response.method == "s.event") then
        if (response.evt == "status") then

            for str in string.gmatch(strData, "{.-}") do
                local r_response = json:decode(str)
                local r_temp = 101
                local r_level = 101
                local r_rgb = 400
                local r_baohe = 101
                local func = r_response.func
                local id = r_response.did

                if (r_response.func == 2) then
                    print(r_response.status)

                    if (r_response.status == nil) then
                        if (r_response.value[1] == 1) then
                            r_level = 100
                        else
                            r_level = 0
                        end
                    else

                        r_level = r_response.status[2]

                    end
                    -- print("111111111" .. response.did)
                elseif (r_response.func == 3) then
                    r_level = tonumber(r_response.value[1])
                elseif (r_response.func == 4) then

                    r_level = tonumber(r_response.value[1])
                    r_temp = tonumber(r_response.value[2])
                elseif (r_response.func == 5) then
                    r_level = tonumber(r_response.value[1])
                    r_rgb = tonumber(r_response.value[2])
                    r_baohe = tonumber(r_response.value[3])

                end

                -- print(id)
                C4:SendToProxy(1, "BLE_STATE", {
                    ["ID"] = id,
                    ["LEVEL"] = r_level,
                    ["TEMP"] = r_temp,
                    ["RGB"] = r_rgb,
                    ["baohe"] = r_baohe,
                    ["func"] = func
                }, "NOTIFY");

            end
        elseif (response.evt == "switch.key") then
            for str in string.gmatch(strData, "{.-}") do
                local r_response = json:decode(str)
                print(r_response.value[2] .. "type : " .. type(r_response.value[2]))
                if (r_response.value[2] == 0 or r_response.value[2] == 2) then
                    C4:SendToProxy(1, "KEYPAD_BUTTON_ACTION", {
                        ["DeviceID"] = r_response.did,
                        BUTTON_ID = r_response.value[1],
                        ACTION = 0
                    })
                else
                    C4:SendToProxy(1, "KEYPAD_BUTTON_ACTION", {
                        ["DeviceID"] = r_response.did,
                        BUTTON_ID = r_response.value[1],
                        ACTION = 1
                    })

                end
            end
        elseif (response.evt == "sensor") then
            print(strData)
            for str in string.gmatch(strData, "{.-}") do
                local r_response = json:decode(str)
                -- print(r_response.value[1] .. "type : " .. type(r_response.value[1]))
                -- if (r_response.value[1] == 1) then
                C4:SendToProxy(1, "SENSOR_STATUS", {
                    ["DeviceID"] = r_response.did,
                    ACTION = 1
                })

            end
            -- end
        end

    elseif (response.method == "s.query.scene") then
        gSceneInfo = response.scenes
        local info = table2string(gSceneInfo)
        C4:UpdateProperty("SceneData", info)
        dbg("Restore Scene data right now")
        return

    end

    -- ProxyHelper.SerialData = ""
end

function SyncStatus()
    SyncProject()

    local t = C4:SetTimer(2000, function(timer)
        -- timer is the same as what C4:SetTimer() returned
        for k, v in pairs(devcesTable) do
            -- if (tParams.name == v.name) then

            local r_temp = 0
            local r_level = 0
            local id = v.did
            -- PrintTable(response.value)

            --  print(response.value[1])
            if (v.func == 2) then
                if (v.value[1] == 1) then
                    r_level = 100
                    -- r_temp = 101
                else
                    r_level = 0
                    --  r_temp = 101
                end

            elseif (v.func == 3) then
                -- r_level = tonumber(v.value[1])
                local r_onoff = tonumber(v.value[1])
                if (r_onoff == 1) then
                    r_level = tonumber(v.value[2])

                else
                    r_level = 0

                end

                -- r_temp = 101

            elseif (v.func == 4) then
                local r_onoff = tonumber(v.value[1])
                if (r_onoff == 1) then
                    r_level = tonumber(v.value[2])
                    r_temp = tonumber(v.value[3])
                else
                    r_level = 0
                    r_temp = tonumber(v.value[3])
                end

            end

            C4:SendToProxy(1, "BLE_STATE", {
                ["ID"] = id,
                ["LEVEL"] = r_level,
                ["TEMP"] = r_temp,
                ["RGB"] = r_rgb
            }, "NOTIFY");

            -- end
        end

    end)

end

function PrintTable(tValue, sIndent)
    sIndent = sIndent or "   "
    for k, v in pairs(tValue) do
        print(sIndent .. tostring(k) .. ":  " .. tostring(v))
        if (type(v) == "table") then
            PrintTable(v, sIndent .. "   ")
        end
    end
end

function str2hex(str)
    -- 判断输入类型	
    if (type(str) ~= "string") then
        return nil, "str2hex invalid input type"
    end
    -- 滤掉分隔符
    str = str:gsub("[%s%p]", ""):upper()
    -- 检查内容是否合法
    if (str:find("[^0-9A-Fa-f]") ~= nil) then
        return nil, "str2hex invalid input content"
    end
    -- 检查字符串长度
    if (str:len() % 2 ~= 0) then
        return nil, "str2hex invalid input lenth"
    end
    -- 拼接字符串
    local index = 1
    local ret = ""
    for index = 1, str:len(), 2 do
        ret = ret .. string.char(tonumber(str:sub(index, index + 1), 16))
    end

    return ret
end

function hex2str(hex)
    -- 判断输入类型
    if (type(hex) ~= "string") then
        return nil, "hex2str invalid input type"
    end
    -- 拼接字符串
    local index = 1
    local ret = ""
    for index = 1, hex:len() do
        ret = ret .. string.format("%02X", hex:sub(index):byte())
    end

    return ret
end

-- CRC校验（异或和）

-- 计时器处理方法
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

-- 字符转换为表格‘string2table

-- 网络状态
function OnConnectionStatusChanged(idBinding, nPort, strStatus)
    C4:UpdateProperty("Connected Status", strStatus)
    if (idBinding == 6001) then
        if (strStatus == "ONLINE") then
            print("Connect was successful.  Send URL packet.")
            -- ResendBuf()  --设备上线初始化灯光状态
        else
            -- if(g_ServerIPAddress ~= nil) then
            print("send connect to moudel")
            --   ProxyHelper.ConnectServer()
            -- end
        end
    end
end

-------获取设备信息同步----------

function SyncProject()
    roomID = C4:RoomGetId()
    local sync = {
        version = 1,
        uuid = 1234,
        method = "c.query"
    }

    local cmd = json:encode(sync)

    ProxyHelper.SendCommand(cmd)

end

function GetScenes()
    roomID = C4:RoomGetId()
    local sync = {
        version = 1,
        uuid = 1234,
        method = "c.query.scene"
    }

    local cmd = json:encode(sync)

    ProxyHelper.SendCommand(cmd)

    local list = {}
    for i = 1, #gSceneInfo do
        table.insert(list, gSceneInfo[i].name)
    end
    return list

end

function SendScensCommand(name)
    for k, v in pairs(gSceneInfo) do
        if (v.name == name) then

            buf = '{"version": 1,"uuid": 1,"method": "c.control","action": "scene","value":[' .. v.sceneId ..
                      '],"transition":' .. 0 .. '}'

            ProxyHelper.SendCommand(buf)

        end
    end

end

function ExecuteCommand(strCommand, tParams)
    dbg("ExecuteCommand function called with : " .. strCommand)
    if (strCommand == "LUA_ACTION" and tParams ~= nil) then
        for cmd, cmdv in pairs(tParams) do
            if cmd == "ACTION" then
                if (cmdv == "SyncProject") then -- 手动获取工程
                    SyncProject()

                elseif (cmdv == "SyncDeviceID") then

                    for k, v in pairs(devcesTable) do
                        -- print("设备ID： " .. v.did .. "      设备名称： " .. v.name)

                        -- if (v.type == 1984 and v.func == 4) then

                        --     C4:AddDevice("inSona_BLE_Dimmer.c4z", roomID, v.name, OnDeviceAdded)

                        -- elseif (v.type == 1984 and v.func == 2) then

                        --     --	C4:SendToProxy(1, "SetID", {["ID"] = v.did,['name'] = v.name});
                        --     C4:AddDevice("inSona_BLE_Switch.c4z", roomID, v.name, OnDeviceAdded)

                        -- elseif (v.type == 1984 and v.func == 3) then
                        --     C4:AddDevice("inSona_BLE_Single_Dimmer.c4z", roomID, v.name, OnDeviceAdded)
                        -- elseif (v.type == 1984 and v.func == 5) then
                        --     C4:AddDevice("inSona_BLE_RGBCW.c4z", roomID, v.name, OnDeviceAdded)

                        -- end

                        if (v.type == 1984) then
                            if (v.funcs[#v.funcs] == 15 and v.funcs[#v.funcs - 1] == 11) then
                                if (#v.funcs == 3) then
                                    C4:AddDevice("inSona_BLE_Switch.c4z", roomID, v.did, OnDeviceAdded)
                                elseif (#v.funcs == 4) then
                                    C4:AddDevice("inSona_BLE_Dimmer_Light.c4z", roomID, v.did, OnDeviceAdded)
                                elseif (#v.funcs == 5) then
                                    if (v.funcs[3] == 4) then
                                        C4:AddDevice("inSona_BLE_CCT.c4z", roomID, v.did, OnDeviceAdded)
                                    else
                                        C4:AddDevice("inSona_BLE_RGB.c4z", roomID, v.did, OnDeviceAdded)
                                    end
                                elseif (#v.funcs == 6) then
                                    -- print("rgbsdasdasdasda")
                                    C4:AddDevice("inSona_BLE_RGBCW.c4z", roomID, v.did, OnDeviceAdded)
                                end

                            elseif (v.funcs[#v.funcs] == 11) then
                                if (#v.funcs == 2) then
                                    C4:AddDevice("inSona_BLE_Switch.c4z", roomID, v.did, OnDeviceAdded)
                                elseif (#v.funcs == 3) then
                                    C4:AddDevice("inSona_BLE_Dimmer_Light.c4z", roomID, v.did, OnDeviceAdded)
                                elseif (#v.funcs == 4) then
                                    if (v.funcs[3] == 4) then
                                        C4:AddDevice("inSona_BLE_CCT.c4z", roomID, v.did, OnDeviceAdded)
                                    else
                                        C4:AddDevice("inSona_BLE_RGB.c4z", roomID, v.did, OnDeviceAdded)
                                    end
                                elseif (#v.funcs == 5) then
                                    -- print("rgbsdasdasdasda")
                                    C4:AddDevice("inSona_BLE_RGBCW.c4z", roomID, v.did, OnDeviceAdded)
                                end

                            end

                            -- if (#v.funcs == 2) then
                            --     C4:AddDevice("inSona_BLE_Switch.c4z", roomID, v.name, OnDeviceAdded)
                            -- elseif (#v.funcs == 3) then
                            --     C4:AddDevice("inSona_BLE_Single_Dimmer.c4z", roomID, v.name, OnDeviceAdded)
                            -- elseif (#v.funcs == 4) then
                            --     if (v.funcs[3] == 4) then
                            --         C4:AddDevice("inSona_BLE_Dimmer.c4z", roomID, v.name, OnDeviceAdded)
                            --     else
                            --         -- C4:AddDevice("inSona_BLE_RGB.c4z", roomID, v.name, OnDeviceAdded)

                            --     end
                            -- elseif (#v.funcs == 5) then
                            --     -- print("rgbsdasdasdasda")
                            --     C4:AddDevice("inSona_BLE_RGBCW.c4z", roomID, v.name, OnDeviceAdded)
                            -- end
                            -- C4:AddDevice("inSona_BLE_CCT.c4z", roomID, v.name, OnDeviceAdded)

                        elseif (v.type == 1860) then
                            C4:AddDevice("inSona_BLE_BlindV2.c4z", roomID, v.did, OnDeviceAdded)
                        elseif (v.type == 1218) then
                            C4:AddDevice("inSona_BLE_KEYPAD.c4z", roomID, v.did, OnDeviceAdded)
                        elseif (v.type == 1344) then
                            C4:AddDevice("inSona_BLE_Motion.c4z", roomID, v.did, OnDeviceAdded)
                        end

                    end
                elseif (cmdv == "SyncStatus") then
                    SyncStatus()
                end
            else
                dbg("From ExecuteCommand Function - Undefined Command, Key: " .. cmd .. "  Value: " .. cmdv)
            end
        end
    elseif (strCommand == "Active Scenes") then
        SendScensCommand(tParams.Scenes)
    end
end

function OnBindingChanged(idBinding, strClass, bIsBound)
    print("OnBindingChanged idBinding:" .. idBinding .. ", strClass:" .. strClass .. ", bIsBound:" .. tostring(bIsBound));
    if (strClass == "inSona_485_Service" and bIsBound == true) then
        -- ProxyHelper.ResetSendBuf()
        -- dbg("Restore Bind List right now")	
        -- ResendBuf()
    end
end

function OnTimerExpired(idTimer)
    if (idTimer == DriverHelper.ResetSendBufTimer) then
        --  ResendBuf()
        -- ProxyHelper.ConnectServer()

    elseif (idTimer == DriverHelper.UDPSendTimer) then
        SendCommandList()
    elseif idTimer == DriverHelper.TrialLicenseTimerId then
        inSonaLicHelper.TrialLicenseTimerCount = inSonaLicHelper.TrialLicenseTimerCount + 1;
        if (inSonaLicHelper.TrialLicenseTimerCount > 720) then
            DriverHelper.TrialLicenseTimerId = DriverHelper.KillTimer(DriverHelper.TrialLicenseTimerId);
            C4:UpdateProperty("Active Status", "Removed");
            inSonaLicHelper.HasLicense = false;
            inSonaLicHelper.RequstCommunicateKey("TrialOverTime");
        end
    elseif (idTimer == DriverHelper.RecheckLicenseTimerId) then
        inSonaLicHelper.CheckLocalLicense();
    elseif (idTimer == DriverHelper.ReactiveLicenseTimerId) then
        inSonaLicHelper.RequstCommunicateKey("Active license");
    end
end

function ReceivedAsync(ticketId, strData)
    if (strData == "Error") then
        return
    end

    if (ticketId == inSonaLicHelper.RequestKeyTicketId) then
        inSonaLicHelper.RequestKeyTicketId = -1;
        inSonaLicHelper.ReceivedRequestCommunicateKey(strData);
    elseif (ticketId == inSonaLicHelper.ActionTicketId) then
        inSonaLicHelper.ActionTicketId = -1;
        if (string.find(strData, inSonaLicHelper.LicenseWebService) ~= nil) then
            DriverHelper.dbg(strData)
        elseif (inSonaLicHelper.LicenseAction == "RemoveRequest") then
            inSonaLicHelper.RemoveLicense(strData);
        elseif (inSonaLicHelper.LicenseAction == "ActiveV2") then
            inSonaLicHelper.AcitveLicenseV2(strData);
        elseif (inSonaLicHelper.LicenseAction == "RecheckV2") then
            inSonaLicHelper.RecheckLicenseV2(strData);
        end
    end
end

function inSonaLicHelper.RequstCommunicateKey(cmdAction)
    if (Properties["License"] == "") then
        return
    end

    inSonaLicHelper.LicenseAction = inSonaLicHelper.Actions[cmdAction];

    inSonaLicHelper.ActionTicketId = -1;
    inSonaLicHelper.ReceivedCommunicateKey = "";
    inSonaLicHelper.ReceivedCommunicateRawKey = "";
    inSonaLicHelper.RequestKeyTicketId = C4:urlGet(inSonaLicHelper.LicenseWebService .. "CommnunicateKey?p=C4inSona_*K");
end

function inSonaLicHelper.ReceivedRequestCommunicateKey(keyData)

    inSonaLicHelper.ReceivedCommunicateRawKey = keyData;
    keyData = string.gsub(keyData, "*", "+");
    keyData = string.gsub(keyData, "-", "/");
    keyData = string.gsub(keyData, "_", "=");
    teaData = C4:Base64Decode(keyData);
    inSonaLicHelper.ReceivedCommunicateKey = C4:TEADecrypt(teaData, inSonaLicHelper.CommunicateLicenseKey);

    inSonaLicHelper.StartLicenseRequest(inSonaLicHelper.LicenseAction);
    if inSonaLicHelper.LicenseAction == "RemoveRequest" then
        C4:UpdateProperty("Active Status", "Removed");
        inSonaLicHelper.HasLicense = false;
        C4:UpdateProperty("License", "");
    end
end

function inSonaLicHelper.StartLicenseRequest(requestAction)
    local para = "C4_1;" .. inSonaLicHelper.DeviceTypeName .. ";CiI" .. C4:GetUniqueMAC() .. "," ..
                     inSonaLicHelper.DeviceName .. "," .. Properties["License"];
    while (string.len(para) % 4 > 0) do
        para = para .. " "
    end
    key = inSonaLicHelper.ReceivedCommunicateKey ..
              string.sub(inSonaLicHelper.CommunicateLicenseKey, string.len(inSonaLicHelper.ReceivedCommunicateKey) + 1,
            32);

    e = C4:TEAEncrypt(para, key)
    base64Str = C4:Base64Encode(e);
    base64Str = string.gsub(base64Str, "+", "*");
    base64Str = string.gsub(base64Str, "/", "-");
    base64Str = string.gsub(base64Str, "=", "_");

    inSonaLicHelper.ActionTicketId = C4:urlGet(
        inSonaLicHelper.LicenseWebService .. requestAction .. "?p=" .. base64Str .. "&k=" ..
            inSonaLicHelper.ReceivedCommunicateRawKey);
end

function inSonaLicHelper.AcitveLicenseV2(licenseData)
    local lic, key1 = inSonaLicHelper.ParseURLBase64(licenseData, inSonaLicHelper.BindLicenseKey)

    if ("CiA" .. Properties["License"] == lic) then
        C4:FileDelete(inSonaLicHelper.LicenseFileName);
        fh = C4:FileOpen(inSonaLicHelper.LicenseFileName)
        if (fh == -1) then
            C4:UpdateProperty("Active Status", "Failed")
            inSonaLicHelper.HasLicense = false;
        else
            DriverHelper.TrialLicenseTimerId = DriverHelper.KillTimer(DriverHelper.TrialLicenseTimerId);
            DriverHelper.ReactiveLicenseTimerId = DriverHelper.KillTimer(DriverHelper.ReactiveLicenseTimerId);

            enLic = C4:TEAEncrypt("CiI" .. Properties["License"], key1);
            base64Lic = C4:Base64Encode(enLic);

            C4:FileWriteString(fh, Properties["License"]);
            C4:FileWriteString(fh, base64Lic);

            C4:FileClose(fh)

            C4:UpdateProperty("Active Status", "Actived");
            inSonaLicHelper.HasLicense = true;
        end
    elseif ("CiT" .. Properties["License"] == lic) then
        C4:FileDelete(inSonaLicHelper.LicenseFileName);
        C4:UpdateProperty("Active Status", "Trial")
        inSonaLicHelper.HasLicense = true;
        DriverHelper.TrialLicenseTimerId = DriverHelper.AddTimer(DriverHelper.TrialLicenseTimerId, 1, "HOURS", true);
    else
        C4:UpdateProperty("Active Status", "Failed")
        inSonaLicHelper.HasLicense = false;
    end
end

function inSonaLicHelper.RemoveLicense(licenseData)
    local lic = inSonaLicHelper.ParseURLBase64(licenseData, inSonaLicHelper.unBindLicenseKey);

    C4:UpdateProperty("Active Status", "Removed");
    inSonaLicHelper.HasLicense = false;
    if ("CiI" .. Properties["License"] == lic and C4:FileExists(inSonaLicHelper.LicenseFileName)) then
        C4:FileDelete(inSonaLicHelper.LicenseFileName);
        inSonaLicHelper.StartLicenseRequest("RemoveConfirm");
    end
end

function inSonaLicHelper.RecheckLicenseV2(licenseData)
    local lic = inSonaLicHelper.ParseURLBase64(licenseData, inSonaLicHelper.BindLicenseKey);
    lic = string.gsub(lic, " ", "");
    dbg(lic);
    if (lic == "SUCCEED") then
        DriverHelper.RecheckLicenseTimerId = DriverHelper.KillTimer(DriverHelper.RecheckLicenseTimerId);
    else
        C4:UpdateProperty("Active Status", "Failed");
        inSonaLicHelper.HasLicense = false;
        C4:FileDelete(inSonaLicHelper.LicenseFileName);
        DriverHelper.ReactiveLicenseTimerId = DriverHelper.AddTimer(DriverHelper.ReactiveLicenseTimerId, 1, "HOURS",
            true);
    end
end

function inSonaLicHelper.CheckLocalLicense()
    local bexist = C4:FileExists(inSonaLicHelper.LicenseFileName)
    if (bexist) then
        local fh = C4:FileOpen(inSonaLicHelper.LicenseFileName)
        if (fh == -1) then
            C4:UpdateProperty("Active Status", "Failed");
            inSonaLicHelper.HasLicense = false;
            C4:FileDelete(inSonaLicHelper.LicenseFileName);
        else
            local fileSize = C4:FileGetSize(fh);

            C4:FileSetPos(fh, 0);
            local localLic = C4:FileRead(fh, fileSize);
            C4:FileClose(fh);
            local rawLic = string.sub(localLic, 0, 29);

            local base64lic = string.sub(localLic, 30, string.len(localLic));

            local teaData = C4:Base64Decode(base64lic);

            local key = C4:GetUniqueMAC();
            key = key .. string.sub(inSonaLicHelper.BindLicenseKey, string.len(key) + 1, 32);
            local lic = C4:TEADecrypt(teaData, key);

            if ("CiI" .. rawLic == lic) then
                C4:UpdateProperty("License", rawLic);
                C4:UpdateProperty("Active Status", "Actived");
                inSonaLicHelper.HasLicense = true;
                inSonaLicHelper.RequstCommunicateKey("RecheckV2");

                DriverHelper.RecheckLicenseTimerId = DriverHelper.AddTimer(DriverHelper.RecheckLicenseTimerId, 1,
                    "HOURS", true);
            else
                C4:FileDelete(inSonaLicHelper.LicenseFileName);
                C4:UpdateProperty("Active Status", "Failed");
                inSonaLicHelper.HasLicense = false;
            end
        end
    else
        C4:UpdateProperty("Active Status", "Not Active");
        inSonaLicHelper.HasLicense = false;
        inSonaLicHelper.RequstCommunicateKey("Active license");
    end
end

function inSonaLicHelper.ParseURLBase64(urlCode, liceKey)
    urlCode = string.gsub(urlCode, "*", "+");
    urlCode = string.gsub(urlCode, "-", "/");
    urlCode = string.gsub(urlCode, "_", "=");

    local teaData = C4:Base64Decode(urlCode);
    local key1 = C4:GetUniqueMAC();
    key1 = key1 .. string.sub(liceKey, string.len(key1) + 1, 32);
    local key2 = inSonaLicHelper.ReceivedCommunicateKey ..
                     string.sub(inSonaLicHelper.CommunicateLicenseKey,
            string.len(inSonaLicHelper.ReceivedCommunicateKey) + 1, 32);
    if (teaData == nil) then
        return nil, nil;
    end
    if (teaData == "") then
        return nil, nil;
    end

    local lic = C4:TEADecrypt(teaData, key1);
    lic = C4:TEADecrypt(lic, key2);

    return lic, key1;
end

function inSonaLicHelper.HasActivedLicense()
    -- local status = Properties["Active Status"];
    -- return inSonaLicHelper.HasLicense and (status == "Actived" or status == "Trial");
    return true
end

inSonaLicHelper.CheckLocalLicense();

C4:UpdateProperty("Driver Version", ProxyHelper.DriverVersion)

for k, v in pairs(Properties) do
    OnPropertyChanged(k)
end

C4:SetPropertyAttribs("License", 1)
C4:SetPropertyAttribs("Active Status", 1)

