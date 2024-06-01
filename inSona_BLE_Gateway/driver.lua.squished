ProxyHelper = {};
ProxyHelper.DriverVersion = "1.08";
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
ip_address = C4:GetBindingAddress(6001)

-- 封装打印日志
gDbgPrint = false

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
    if (strProperty == "Debug Mode") then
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
	elseif (strProperty == "ADVSceneData") then
	    gAdvancedSceneLIST = loadstring("return " .. propVal)()
	    if (gAdvancedSceneLIST == nil) then
	        gAdvancedSceneLIST = {}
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
                -- print(r_response.value[2])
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

    GetScenes()
    GetAdvancedScenesInfo()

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

function SendAdvancedScene(name, control)
    for k, v in pairs(gAdvancedSceneInfo) do
        if (v.name == name) then
            -- local buf = "{id:" .. v.id .. ",control:" .. control .."}"
            local buf = '{"id":' .. v.id .. ',"control":"' .. control .. '"}'
            print(buf)
            local url = "http://" .. ip_address .. ':9090/scene/control'
            print(url)

            local t = C4:url():OnDone(function(transfer, responses, errCode, errMsg)
                if (errCode == 0) then
                    local lresp = responses[#responses]
                    print(
                        "OnDone: transfer succeeded (" .. #responses .. " responses received), last response code: " ..
                            lresp.code)
                    for hdr, val in pairs(lresp.headers) do
                        print("OnDone: " .. hdr .. " = " .. val)
                    end
                    print("OnDone: body of last response: " .. tostring(lresp.body))
                else
                    if (errCode == -1) then
                        print("OnDone: transfer was aborted")
                    else
                        print(
                            "OnDone: transfer failed with error " .. errCode .. ": " .. errMsg .. " (" .. #responses ..
                                " responses completed)")
                    end
                end
            end):Post(url, buf, {
                ["Expect"] = "100-continue"
            })

        end
    end

end

function ExecuteCommand(strCommand, tParams)
    dbg("ExecuteCommand function called with : " .. strCommand)
    if (nil ~= tParams) then
        for k, v in pairs(tParams) do
            print(k .. ": " .. v)
        end
    end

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
    elseif (strCommand == "Active Advanced Scenes") then
        SendAdvancedScene(tParams.name, tParams.control)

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

-- 新增获取动态场景的 http协议 ---------------------------------------------------------------------
function GetAdvancedScenesInfo()

    local t = C4:url()
    t:OnDone(function(transfer, responses, errCode, errMsg)
        local temp = {}

        if (errCode == 0) then
            local lresp = responses[#responses]
            -- print("OnDone: transfer succeeded (" .. #responses .. " responses received), last response code: " .. lresp.code)
            for hdr, val in pairs(lresp.headers) do
                -- print("OnDone: " .. hdr .. " = " .. val)
            end
            -- print("OnDone: body of last response: " .. tostring(lresp.body))
            local response = json:decode(lresp.body)
            gAdvancedSceneInfo = response.result.advancedScene
			local info = table2string(gAdvancedSceneInfo)
			C4:UpdateProperty("ADVSceneData", info)
            gAdvancedSceneLIST = {}

            for i = 1, #gAdvancedSceneInfo do
                if (tonumber(gAdvancedSceneInfo[i].id) > 9999) then
                    if (gAdvancedSceneInfo[i].name ~= nil) then
                        print(gAdvancedSceneInfo[i].name)
                        table.insert(gAdvancedSceneLIST, gAdvancedSceneInfo[i].name)
						
                    end
                end
            end
        else
            if (errCode == -1) then
                print("OnDone: transfer was aborted")
            else
                print("OnDone: transfer failed with error " .. errCode .. ": " .. errMsg .. " (" .. #responses ..
                          " responses completed)")
            end
        end
    end)
    t:SetOptions({
        ["fail_on_error"] = false,
        ["timeout"] = 30,
        ["connect_timeout"] = 10
    })

    url = "http://" .. ip_address .. ':9090/scene/config'

    t:Get(url, {
        ["Expect"] = "100-continue"
    })
end

function GetAdvancedScenes()
    return gAdvancedSceneLIST
end

-- http  end ---------------------------------------------------------------------

function OnTimerExpired(idTimer)
    if (idTimer == DriverHelper.ResetSendBufTimer) then
        --  ResendBuf()
        -- ProxyHelper.ConnectServer()

    elseif (idTimer == DriverHelper.UDPSendTimer) then
        SendCommandList()
    end
end

function OnDriverLateInit()
    for k, v in pairs(Properties) do
        OnPropertyChanged(k)
    end
    SyncProject()
    GetAdvancedScenesInfo()
end

C4:UpdateProperty("Driver Version", ProxyHelper.DriverVersion)
