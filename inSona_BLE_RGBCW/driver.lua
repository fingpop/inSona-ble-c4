ProxyHelper = {};
ProxyHelper.DriverVersion = "1.1";
g_SubnetID = Properties["Mac Addr"];
gC4CMDflag = false

g_LightLevel = tonumber(Properties["Light Level"]); ---当前亮度值
g_temp = tonumber(Properties["TEMP Level"]) -- 当前的
g_RGB = tonumber(Properties["RGB"])

temp_LightLevel = tonumber(Properties["LastStatus"]) -- 保存最后一次亮度值
-- temp_TemptLevel = tonumber(Properties['LastTemp'])	--保存上一次开启的色温

-- temp_RGBLevel = tonumber(Properties['LastRGB'])  --保存上次的RGB值
-- C4:SetPropertyAttribs("SceneData", 1)
DriverHelper = {};

function dbg(strDebugText)
    print(strDebugText)
end

function OnPropertyChanged(strProperty)
    local propVal = Properties[strProperty];
    dbg("strProperty = " .. strProperty .. " changed to: " .. propVal)

    if (strProperty == "Light Level") then
        g_LightLevel = propVal
        -- C4:SendToProxy(1, "BLE_COMMAND", {
        --     ["CmdType"] = "Dim",
        --     ["Command"] = Command,
        --     ["Level"] = propVal,
        --     ["MacAdd"] = g_MacAdd
        -- }, "NOTIFY");
        -- C4:SendToProxy(5101, "LIGHT_LEVEL", g_LightLevel);
    elseif (strProperty == "TEMP Level") then
        g_temp = propVal
        -- C4:SendToProxy(1, "BLE_COMMAND", {
        --     ["CmdType"] = "Temp",
        --     ["Command"] = Command,
        --     ["Level"] = g_LightLevel,
        --     ["Temp"] = propVal,
        --     ["MacAdd"] = g_MacAdd
        -- }, "NOTIFY");
        -- C4:SendToProxy(5102, "LIGHT_LEVEL", g_temp);
    elseif (strProperty == "Mac Addr") then
        g_MacAdd = propVal
    elseif (strProperty == "SceneData1") then
        gSceneInfo1 = loadstring("return " .. propVal)()
        if (gSceneInfo1 == nil) then
            gSceneInfo1 = {}
        end
    elseif (strProperty == "SceneData2") then
        gSceneInfo2 = loadstring("return " .. propVal)()
        if (gSceneInfo2 == nil) then
            gSceneInfo2 = {}
        end
    elseif (strProperty == "SceneData3") then
        gSceneInfo3 = loadstring("return " .. propVal)()
        if (gSceneInfo3 == nil) then
            gSceneInfo3 = {}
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

    if (strCommand == "BLE_STATE") then
        -- print(111111)
        if (tParams["ID"] == string.upper(g_MacAdd)) then
            local level = tonumber(tParams["LEVEL"])
            local temp = tonumber(tParams["TEMP"])
            local rgb = tonumber(tParams['RGB'])
            if (level == 101) then
                level = temp_LightLevel
                C4:SendToProxy(5102, "LIGHT_LEVEL", g_temp);
                C4:SendToProxy(5103, "LIGHT_LEVEL", g_RGB);

                -- print(level)
            elseif (level > 0 and level <= 100) then
                temp_LightLevel = level
                C4:UpdateProperty("LastStatus", temp_LightLevel);

                if (temp == 101) then
                    temp = g_temp
                end

                if (temp ~= nil) then
                    g_temp = temp
                end
                if (rgb ~= nil) then
                    if (rgb < 400) then
                        g_RGB = math.floor(rgb / 3.6)
                    end
                end
                C4:UpdateProperty("TEMP Level", g_temp);
                C4:UpdateProperty("RGB", g_RGB);
                C4:SendToProxy(5102, "LIGHT_LEVEL", g_temp);
                C4:SendToProxy(5103, "LIGHT_LEVEL", g_RGB);

            elseif (level == 0) then
                C4:SendToProxy(5102, "LIGHT_LEVEL", 0);
                C4:SendToProxy(5103, "LIGHT_LEVEL", 0);

            end
            g_LightLevel = level

            -- OnLightLevelChanged(tonumber(tParams["Level"]));
            C4:UpdateProperty("Light Level", g_LightLevel);

            C4:SendToProxy(5101, "LIGHT_LEVEL", g_LightLevel);

        end
    elseif (strCommand == "SetID") then

        if (tonumber(tParams['deviceID']) == DeviceID) then
            print(tParams['ID'])
            C4:UpdateProperty("Mac Addr", tParams['ID'])
            g_MacAdd = tParams['ID']

            -- local level = tonumber(tParams["LEVEL"])
            -- local temp = tonumber(tParams["TEMP"])
            -- if (level == 101) then
            --     level = g_LightLevel
            --     -- print(level)
            --     --  elseif(level >0 and level <=100) then
            --     -- 	temp_LightLevel = level
            --     -- 	C4:UpdateProperty("LastStatus", temp_LightLevel);
            -- end

            -- if (temp == 101) then
            --     temp = g_temp
            -- end
            -- g_LightLevel = level
            -- g_temp = temp
            -- -- OnLightLevelChanged(tonumber(tParams["Level"]));
            -- C4:UpdateProperty("Light Level", g_LightLevel);
            -- C4:UpdateProperty("TEMP Level", g_temp);
            -- C4:SendToProxy(5101, "LIGHT_LEVEL", level);
            -- C4:SendToProxy(5102, "LIGHT_LEVEL", temp);
        end

    elseif (idBinding == 5101) then -- light proxy  
        OnLightConnectionCommand(idBinding, strCommand, tParams);
    elseif (idBinding == 5102) then
        OnLightTempCommand(idBinding, strCommand, tParams)
    elseif (idBinding == 5103) then
        SetRGBCommand(idBinding, strCommand, tParams)
    elseif (idBinding >= 301 and idBinding < 305) then -- button link proxy  
        OnLinkButtonConnectionCommand(idBinding, strCommand, tParams);
    elseif (idBinding >= 311 and idBinding < 315) then -- button link proxy  
        OnTempLinkButtonConnectionCommand(idBinding, strCommand, tParams);
    elseif (idBinding >= 321 and idBinding < 325) then
        OnRGBLinkButtonConnectionCommand(idBinding, strCommand, tParams);
    end
end

function SendCommand(cmdType, cmdName, tParams)
    local Command = "Action";
    local level = 0;
    local time
    local cmdType = cmdType

    if (cmdType == "Dim") then

        if (cmdName == "ON") then
            level = 100;
        elseif (cmdName == "TOGGLE") then
            if (g_LightLevel == 0) then
                level = 100;
            end
        elseif (cmdName == "RAMP_TO_LEVEL") then
            if (tParams["LEVEL"] ~= nil) then
                level = tonumber(tParams["LEVEL"])
            end
            if (tParams["TIME"] ~= nil) then
                time = tParams["TIME"] / 1000
            end
        end

        if (level > 0 and level <= 100) then
            temp_LightLevel = level
            C4:UpdateProperty("LastStatus", temp_LightLevel);
            C4:SendToProxy(5102, "LIGHT_LEVEL", g_temp);
            C4:SendToProxy(5103, "LIGHT_LEVEL", g_RGB);

        elseif (level == 0) then
            C4:SendToProxy(5102, "LIGHT_LEVEL", 0);
            C4:SendToProxy(5103, "LIGHT_LEVEL", 0);

        end
        g_LightLevel = level;
        C4:UpdateProperty("Light Level", g_LightLevel);
        C4:SendToProxy(5101, "LIGHT_LEVEL", level);
        C4:SendToProxy(1, "BLE_COMMAND", {
            ["CmdType"] = cmdType,
            ["Command"] = "Command",
            ["Level"] = level,
            ["MacAdd"] = g_MacAdd
        }, "NOTIFY");
    elseif (cmdType == "Temp") then -- 色温接口
        -- body

        if (cmdName == "ON") then
            level = 100;
        elseif (cmdName == "TOGGLE") then
            if (g_temp == 0) then
                level = 100;
            end
        elseif (cmdName == "RAMP_TO_LEVEL") then
            if (tParams["LEVEL"] ~= nil) then
                level = tonumber(tParams["LEVEL"])
            end
            if (tParams["TIME"] ~= nil) then
                time = tParams["TIME"] / 1000
            end
        end

        -- if(level >0 and level <= 100) then
        -- 	temp_TemptLevel = level
        -- 	C4:UpdateProperty("LastStatus", temp_TemptLevel);
        --   end
        g_temp = level;
        C4:UpdateProperty("TEMP Level", g_temp);
        C4:SendToProxy(5102, "LIGHT_LEVEL", level);
        C4:SendToProxy(1, "BLE_COMMAND", {
            ["CmdType"] = cmdType,
            ["Command"] = Command,
            ["Level"] = g_LightLevel,
            ["Temp"] = g_temp,
            ["MacAdd"] = g_MacAdd
        }, "NOTIFY");

    else -- RGB命令接口
        if (cmdName == "ON") then
            level = 100;
        elseif (cmdName == "TOGGLE") then
            if (g_RGB == 0) then
                level = 100;
            end
        elseif (cmdName == "RAMP_TO_LEVEL") then
            if (tParams["LEVEL"] ~= nil) then
                level = tonumber(tParams["LEVEL"])
            end
            if (tParams["TIME"] ~= nil) then
                time = tParams["TIME"] / 1000
            end
        end
        g_RGB = math.floor(3.6 * level)
        C4:UpdateProperty("RGB", g_RGB);
        C4:SendToProxy(5103, "LIGHT_LEVEL", level);
        C4:SendToProxy(1, "BLE_COMMAND", {
            ["CmdType"] = cmdType,
            ["Command"] = Command,
            ["Level"] = g_LightLevel,
            ["Temp"] = g_RGB,
            ["MacAdd"] = g_MacAdd
        }, "NOTIFY");
    end

end

function OnLightLevelChanged(level)
    dbg("OnLightLevelChanged:" .. level);
    DriverHelper.StateConfirmTimer = DriverHelper.KillTimer(DriverHelper.StateConfirmTimer)
    if (g_LightLevel ~= level) then
        dbg("g_LightLevel ~= level")
        if (HdlHelper.ResendCmdCnt < 5 and gC4CMDflag) then
            DriverHelper.ResendCmdTimer = DriverHelper.AddTimer(DriverHelper.ResendCmdTimer, HdlHelper.ResendCmdTimer,
                                              "MILLISECONDS", true)
            return
        else
            DriverHelper.ResendCmdTimer = DriverHelper.KillTimer(DriverHelper.ResendCmdTimer)
            g_LightLevel = level;
        end
    else
        DriverHelper.ResendCmdTimer = DriverHelper.KillTimer(DriverHelper.ResendCmdTimer)
        dbg("g_LightLevel == level")
        g_LightLevel = level;
        HdlHelper.ResendCmdCnt = 0;
        gC4CMDflag = false
    end

    local led_state = "True"
    if g_LightLevel == 0 then
        led_state = "False"
    end
    C4:UpdateProperty("Light Level", g_LightLevel);
    C4:FireEvent("Level Change")
    C4:SendToProxy(5101, "LIGHT_LEVEL", g_LightLevel);
    C4:SendToProxy(301, "MATCH_LED_STATE", {
        ["STATE"] = led_state
    })
    C4:SendToProxy(311, "MATCH_LED_STATE", {
        ["STATE"] = led_state
    })
    C4:SendToProxy(321, "MATCH_LED_STATE", {
        ["STATE"] = led_state
    })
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

-- ==========================亮度调节接口=====================================

function OnLightConnectionCommand(idBinding, strCommand, tParams)
    if (strCommand == "GET_CONNECTED_STATE") then
        C4:SendToProxy(idBinding, "ONLINE_CHANGED", {
            STATE = "True"
        })
        C4:SendToProxy(idBinding, "ONLINE_CHANGED", "True", "NOTIFY")
    elseif (strCommand == "GET_LIGHT_LEVEL") or (strCommand == "GET_LEVEL") then
        C4:SendToProxy(5101, "LIGHT_LEVEL", Properties["Light Level"])
    elseif (strCommand == "SET_LEVEL" or strCommand == "SYNC_LINKS" or strCommand == "GROUP_SET_LEVEL") then -- add "SYNC_LINKS" to support the old light scene for Light(V2)			
        SendCommand("Dim", "RAMP_TO_LEVEL", tParams);
    elseif (strCommand == "BUTTON_ACTION") then
        local cmd = nil
        if (tParams["ACTION"] == "2" or tParams["ACTION"] == "0") then
            if (tParams["BUTTON_ID"] == "0") then -- top button
                cmd = "ON"
            elseif (tParams["BUTTON_ID"] == "1") then -- bottom button
                cmd = "OFF"
            elseif (tParams["BUTTON_ID"] == "2") then -- toggle button
                cmd = "TOGGLE"
            end
        end
        if (cmd ~= nil) then
            SendCommand("Dim", cmd)
        end
    elseif (strCommand == "TOGGLE") or (strCommand == "TOGGLE_PRESET") or (strCommand == "CLICK_TOGGLE_BUTTON") or
        (strCommand == "RELEASE_TOGGLE_BUTTON") then
        SendCommand("Dim", "TOGGLE")
    elseif (strCommand == "PUSH_SCENE") then -- support advance light scene
        gSceneInfo1[tonumber(tParams["SCENE_ID"])] = ParseXml(tParams["ELEMENTS"])
    elseif (strCommand == "ACTIVATE_SCENE") then
        gActiveSID1 = tonumber(tParams["SCENE_ID"])
        local info = gSceneInfo1[gActiveSID1]
        if (info.element.delay ~= nil) then
            info["TimerID"] = C4:AddTimer(info.element.delay, "MILLISECONDS", false)
        else
            info["TimerIndex"] = 1;
            info["TimerID"] = C4:AddTimer(info.element[1].delay, "MILLISECONDS", false)
        end
    elseif (strCommand == "REMOVE_SCENE") then
        local sid = tonumber(tParams["SCENE_ID"])
        gSceneInfo1[sid] = nil;
    elseif (strCommand == "ADD_TO_SCENE" or strCommand == "MODIFY_SCENE") then -- support normal light scene
        local sid = tonumber(tParams["SCENE_ID"])
        gSceneInfo1[sid] = {
            ["level"] = tonumber(tParams["LEVEL"]),
            ["time"] = tonumber(tParams["TIME"])
        }
        dbg(strCommand .. " ,id :" .. sid .. " ,level: " .. gSceneInfo1[sid].level .. ",time: " .. gSceneInfo1[sid].time)
    elseif (strCommand == "EXECUTE_SCENE") then
        local sid = tonumber(tParams["SCENE_ID"])
        local para = {
            ["LEVEL"] = gSceneInfo1[sid].level,
            ["TIME"] = gSceneInfo1[sid].time
        }
        SendCommand("Dim", "RAMP_TO_LEVEL", para);
    elseif (strCommand == "EXECUTE_OFF_SCENE") then
        SendCommand("Dim", "OFF")
    elseif (strCommand == "DELETE_FROM_SCENE") then
        local sid = tonumber(tParams["SCENE_ID"])
        gSceneInfo1[sid] = nil;
        dbg(strCommand .. ", id " .. sid)
    elseif (strCommand == "ON" or strCommand == "OFF") then
        SendCommand("Dim", strCommand);
    elseif (strCommand == "RAMP_TO_LEVEL" or strCommand == "GROUP_RAMP_TO_LEVEL") then
        SendCommand("Dim", "RAMP_TO_LEVEL", tParams);
    end

    if (strCommand == "DELETE_FROM_SCENE" or strCommand == "ADD_TO_SCENE" or strCommand == "MODIFY_SCENE" or strCommand ==
        "REMOVE_SCENE" or strCommand == "PUSH_SCENE") then
        local info = table2string(gSceneInfo1)
        C4:UpdateProperty("SceneData1", info)
        dbg("Restore Scene data right now")
        return
    end
end

-- ================================ 色温调节接口 ===================================
function OnLightTempCommand(idBinding, strCommand, tParams)
    if (strCommand == "GET_CONNECTED_STATE") then
        C4:SendToProxy(idBinding, "ONLINE_CHANGED", {
            STATE = "True"
        })
        C4:SendToProxy(idBinding, "ONLINE_CHANGED", "True", "NOTIFY")
    elseif (strCommand == "GET_LIGHT_LEVEL") or (strCommand == "GET_LEVEL") then
        C4:SendToProxy(5102, "LIGHT_LEVEL", Properties["Light Level"])
    elseif (strCommand == "SET_LEVEL" or strCommand == "SYNC_LINKS" or strCommand == "GROUP_SET_LEVEL") then -- add "SYNC_LINKS" to support the old light scene for Light(V2)			
        SendCommand("Temp", "RAMP_TO_LEVEL", tParams);
    elseif (strCommand == "BUTTON_ACTION") then
        local cmd = nil
        if (tParams["ACTION"] == "2" or tParams["ACTION"] == "0") then
            if (tParams["BUTTON_ID"] == "0") then -- top button
                cmd = "ON"
            elseif (tParams["BUTTON_ID"] == "1") then -- bottom button
                cmd = "OFF"
            elseif (tParams["BUTTON_ID"] == "2") then -- toggle button
                cmd = "TOGGLE"
            end
        end
        if (cmd ~= nil) then
            SendCommand("Temp", cmd)
        end
    elseif (strCommand == "TOGGLE") or (strCommand == "TOGGLE_PRESET") or (strCommand == "CLICK_TOGGLE_BUTTON") or
        (strCommand == "RELEASE_TOGGLE_BUTTON") then
        SendCommand("Temp", "TOGGLE")
    elseif (strCommand == "PUSH_SCENE") then -- support advance light scene
        gSceneInfo2[tonumber(tParams["SCENE_ID"])] = ParseXml(tParams["ELEMENTS"])
    elseif (strCommand == "ACTIVATE_SCENE") then
        gActiveSID2 = tonumber(tParams["SCENE_ID"])
        local info = gSceneInfo2[gActiveSID2]
        if (info.element.delay ~= nil) then
            info["TimerID2"] = C4:AddTimer(info.element.delay, "MILLISECONDS", false)
        else
            info["TimerIndex"] = 1;
            info["TimerID2"] = C4:AddTimer(info.element[1].delay, "MILLISECONDS", false)
        end
    elseif (strCommand == "REMOVE_SCENE") then
        local sid = tonumber(tParams["SCENE_ID"])
        gSceneInfo2[sid] = nil;
    elseif (strCommand == "ADD_TO_SCENE" or strCommand == "MODIFY_SCENE") then -- support normal light scene
        local sid = tonumber(tParams["SCENE_ID"])
        gSceneInfo2[sid] = {
            ["level"] = tonumber(tParams["LEVEL"]),
            ["time"] = tonumber(tParams["TIME"])
        }
        dbg(strCommand .. " ,id :" .. sid .. " ,level: " .. gSceneInfo2[sid].level .. ",time: " .. gSceneInfo2[sid].time)
    elseif (strCommand == "EXECUTE_SCENE") then
        local sid = tonumber(tParams["SCENE_ID"])
        local para = {
            ["LEVEL"] = gSceneInfo2[sid].level,
            ["TIME"] = gSceneInfo2[sid].time
        }
        SendCommand("Temp", "RAMP_TO_LEVEL", para);
    elseif (strCommand == "EXECUTE_OFF_SCENE") then
        SendCommand("Temp", "OFF")
    elseif (strCommand == "DELETE_FROM_SCENE") then
        local sid = tonumber(tParams["SCENE_ID"])
        gSceneInfo2[sid] = nil;
        dbg(strCommand .. ", id " .. sid)
    elseif (strCommand == "ON" or strCommand == "OFF") then
        SendCommand("Temp", strCommand);
    elseif (strCommand == "RAMP_TO_LEVEL" or strCommand == "GROUP_RAMP_TO_LEVEL") then
        SendCommand("Temp", "RAMP_TO_LEVEL", tParams);
    end

    if (strCommand == "DELETE_FROM_SCENE" or strCommand == "ADD_TO_SCENE" or strCommand == "MODIFY_SCENE" or strCommand ==
        "REMOVE_SCENE" or strCommand == "PUSH_SCENE") then
        local info = table2string(gSceneInfo2)
        C4:UpdateProperty("SceneData2", info)
        dbg("Restore Scene data right now")
        return
    end
end

-- ==========================RGB 控制接口 =========================================

function SetRGBCommand(idBinding, strCommand, tParams)
    if (strCommand == "GET_CONNECTED_STATE") then
        C4:SendToProxy(idBinding, "ONLINE_CHANGED", {
            STATE = "True"
        })
        C4:SendToProxy(idBinding, "ONLINE_CHANGED", "True", "NOTIFY")
    elseif (strCommand == "GET_LIGHT_LEVEL") or (strCommand == "GET_LEVEL") then
        C4:SendToProxy(5103, "LIGHT_LEVEL", Properties["Light Level"])
    elseif (strCommand == "SET_LEVEL" or strCommand == "SYNC_LINKS" or strCommand == "GROUP_SET_LEVEL") then -- add "SYNC_LINKS" to support the old light scene for Light(V2)			
        SendCommand("RGB", "RAMP_TO_LEVEL", tParams);
    elseif (strCommand == "BUTTON_ACTION") then
        local cmd = nil
        if (tParams["ACTION"] == "2" or tParams["ACTION"] == "0") then
            if (tParams["BUTTON_ID"] == "0") then -- top button
                cmd = "ON"
            elseif (tParams["BUTTON_ID"] == "1") then -- bottom button
                cmd = "OFF"
            elseif (tParams["BUTTON_ID"] == "2") then -- toggle button
                cmd = "TOGGLE"
            end
        end
        if (cmd ~= nil) then
            SendCommand("RGB", cmd)
        end
    elseif (strCommand == "TOGGLE") or (strCommand == "TOGGLE_PRESET") or (strCommand == "CLICK_TOGGLE_BUTTON") or
        (strCommand == "RELEASE_TOGGLE_BUTTON") then
        SendCommand("RGB", "TOGGLE")
    elseif (strCommand == "PUSH_SCENE") then -- support advance light scene
        gSceneInfo3[tonumber(tParams["SCENE_ID"])] = ParseXml(tParams["ELEMENTS"])
    elseif (strCommand == "ACTIVATE_SCENE") then
        gActiveSID3 = tonumber(tParams["SCENE_ID"])
        local info = gSceneInfo3[gActiveSID3]
        if (info.element.delay ~= nil) then
            info["TimerID3"] = C4:AddTimer(info.element.delay, "MILLISECONDS", false)
        else
            info["TimerIndex"] = 1;
            info["TimerID3"] = C4:AddTimer(info.element[1].delay, "MILLISECONDS", false)
        end
    elseif (strCommand == "REMOVE_SCENE") then
        local sid = tonumber(tParams["SCENE_ID"])
        gSceneInfo3[sid] = nil;
    elseif (strCommand == "ADD_TO_SCENE" or strCommand == "MODIFY_SCENE") then -- support normal light scene
        local sid = tonumber(tParams["SCENE_ID"])
        gSceneInfo3[sid] = {
            ["level"] = tonumber(tParams["LEVEL"]),
            ["time"] = tonumber(tParams["TIME"])
        }
        dbg(strCommand .. " ,id :" .. sid .. " ,level: " .. gSceneInfo3[sid].level .. ",time: " .. gSceneInfo3[sid].time)
    elseif (strCommand == "EXECUTE_SCENE") then
        local sid = tonumber(tParams["SCENE_ID"])
        local para = {
            ["LEVEL"] = gSceneInfo3[sid].level,
            ["TIME"] = gSceneInfo3[sid].time
        }
        SendCommand("RGB", "RAMP_TO_LEVEL", para);
    elseif (strCommand == "EXECUTE_OFF_SCENE") then
        SendCommand("RGB", "OFF")
    elseif (strCommand == "DELETE_FROM_SCENE") then
        local sid = tonumber(tParams["SCENE_ID"])
        gSceneInfo3[sid] = nil;
        dbg(strCommand .. ", id " .. sid)
    elseif (strCommand == "ON" or strCommand == "OFF") then
        SendCommand("RGB", strCommand);
    elseif (strCommand == "RAMP_TO_LEVEL" or strCommand == "GROUP_RAMP_TO_LEVEL") then
        SendCommand("RGB", "RAMP_TO_LEVEL", tParams);
    end

    if (strCommand == "DELETE_FROM_SCENE" or strCommand == "ADD_TO_SCENE" or strCommand == "MODIFY_SCENE" or strCommand ==
        "REMOVE_SCENE" or strCommand == "PUSH_SCENE") then
        local info = table2string(gSceneInfo3)
        C4:UpdateProperty("SceneData3", info)
        dbg("Restore Scene data right now")
        return
    end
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

function OnLinkButtonConnectionCommand(idBinding, strCommand, tParams)
    local cmdName = "ON";
    local onColor = "000058";
    local offColor = "000000";

    if (idBinding == 302) then -- bottom button link proxy  
        cmdName = "OFF";
        onColor = "000000";
        offColor = "000058";
    elseif (idBinding == 303) then -- toggle button link proxy  
        cmdName = "TOGGLE";
    end

    if (strCommand == "DO_CLICK") or (strCommand == "DO_RELEASE") then
        SendCommand("Dim", cmdName);
    elseif (strCommand == "REQUEST_BUTTON_COLORS") then
        C4:SendToProxy(idBinding, "BUTTON_COLORS", {
            ["ON_COLOR"] = onColor,
            ["OFF_COLOR"] = offColor
        }, "NOTIFY");
    end
end

function OnTempLinkButtonConnectionCommand(idBinding, strCommand, tParams)
    local cmdName = "ON";
    local onColor = "000058";
    local offColor = "000000";

    if (idBinding == 312) then -- bottom button link proxy  
        cmdName = "OFF";
        onColor = "000000";
        offColor = "000058";
    elseif (idBinding == 313) then -- toggle button link proxy  
        cmdName = "TOGGLE";
    end

    if (strCommand == "DO_CLICK") or (strCommand == "DO_RELEASE") then
        SendCommand("Temp", cmdName);
    elseif (strCommand == "REQUEST_BUTTON_COLORS") then
        C4:SendToProxy(idBinding, "BUTTON_COLORS", {
            ["ON_COLOR"] = onColor,
            ["OFF_COLOR"] = offColor
        }, "NOTIFY");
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

function OnTimerExpired(idTimer)
    if (idTimer == DriverHelper.ResendCmdTimer) then
        DriverHelper.StateConfirmTimer = DriverHelper.AddTimer(DriverHelper.StateConfirmTimer,
                                             HdlHelper.StateConfirmTimer, "SECONDS", true)
        HdlHelper.ResendCmdCnt = HdlHelper.ResendCmdCnt + 1;
        C4:SendToProxy(1, "BLE_COMMAND", {
            ["Command"] = "Action",
            ["Level"] = g_LightLevel,
            ["Time"] = nil,
            ["SubnetID"] = g_SubnetID,
            ["DeviceID"] = g_DeviceID,
            ["ChannelID"] = g_ChannelID
        }, "NOTIFY");
    elseif (idTimer == DriverHelper.StateConfirmTimer) then
        if (HdlHelper.StateConfirmCnt < 3) then
            HdlHelper.StateConfirmCnt = HdlHelper.StateConfirmCnt + 1;
            C4:SendToProxy(1, "BLE_COMMAND", {
                ["Command"] = "Action",
                ["Level"] = g_LightLevel,
                ["Time"] = nil,
                ["SubnetID"] = g_SubnetID,
                ["DeviceID"] = g_DeviceID,
                ["ChannelID"] = g_ChannelID
            }, "NOTIFY");
            if (HdlHelper.StateConfirmCnt == 2) then
                C4:SendToProxy(5101, "LIGHT_LEVEL", Properties["Light Level"]);
            end
        else
            DriverHelper.StateConfirmTimer = DriverHelper.KillTimer(DriverHelper.StateConfirmTimer)
        end
    elseif (idTimer == DriverHelper.gC4CMDflagTimer) then
        gC4CMDflag = false
    else
        for k, v in pairs(gSceneInfo1) do
            if (idTimer == v.TimerID) then
                local time
                local para = {}
                if (v.element.delay ~= nil) then
                    para = {
                        ["LEVEL"] = v.element.level,
                        ["TIME"] = v.element.rate
                    }
                    dbg("Movetolevel output, level: " .. v.element.level .. ", time: " .. v.element.rate .. " ms")
                else
                    para = {
                        ["LEVEL"] = v.element[v.TimerIndex].level,
                        ["TIME"] = v.element[v.TimerIndex].rate
                    }
                    dbg("Movetolevel: output, level: " .. v.element[v.TimerIndex].level .. ", time: " ..
                            v.element[v.TimerIndex].rate .. "ms")
                    v.TimerIndex = v.TimerIndex + 1
                    if (v.TimerIndex <= #v.element) then
                        v.TimerID = C4:AddTimer(v.element[v.TimerIndex].delay, "MILLISECONDS", false)
                    else
                        v.TimerIndex = 1
                    end
                end
                SendCommand("Dim", "RAMP_TO_LEVEL", para);
            end
        end

        for k, v in pairs(gSceneInfo2) do
            if (idTimer == v.TimerID2) then
                local time
                local para = {}
                if (v.element.delay ~= nil) then
                    para = {
                        ["LEVEL"] = v.element.level,
                        ["TIME"] = v.element.rate
                    }
                    dbg("Movetolevel output, level: " .. v.element.level .. ", time: " .. v.element.rate .. " ms")
                else
                    para = {
                        ["LEVEL"] = v.element[v.TimerIndex].level,
                        ["TIME"] = v.element[v.TimerIndex].rate
                    }
                    dbg("Movetolevel: output, level: " .. v.element[v.TimerIndex].level .. ", time: " ..
                            v.element[v.TimerIndex].rate .. "ms")
                    v.TimerIndex = v.TimerIndex + 1
                    if (v.TimerIndex <= #v.element) then
                        v.TimerID2 = C4:AddTimer(v.element[v.TimerIndex].delay, "MILLISECONDS", false)
                    else
                        v.TimerIndex = 1
                    end
                end
                SendCommand("Temp", "RAMP_TO_LEVEL", para);
            end
        end
        for k, v in pairs(gSceneInfo3) do
            if (idTimer == v.TimerID3) then
                local time
                local para = {}
                if (v.element.delay ~= nil) then
                    para = {
                        ["LEVEL"] = v.element.level,
                        ["TIME"] = v.element.rate
                    }
                    dbg("Movetolevel output, level: " .. v.element.level .. ", time: " .. v.element.rate .. " ms")
                else
                    para = {
                        ["LEVEL"] = v.element[v.TimerIndex].level,
                        ["TIME"] = v.element[v.TimerIndex].rate
                    }
                    dbg("Movetolevel: output, level: " .. v.element[v.TimerIndex].level .. ", time: " ..
                            v.element[v.TimerIndex].rate .. "ms")
                    v.TimerIndex = v.TimerIndex + 1
                    if (v.TimerIndex <= #v.element) then
                        v.TimerID3 = C4:AddTimer(v.element[v.TimerIndex].delay, "MILLISECONDS", false)
                    else
                        v.TimerIndex = 1
                    end
                end
                SendCommand("RGB", "RAMP_TO_LEVEL", para);
            end
        end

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

    local proxyID = C4:GetProxyDevices(DeviceName) + 1
    local newname = DeviceName .. "色温"
    C4:RenameDevice(proxyID, newname)

    local proxyID = C4:GetProxyDevices(DeviceName) + 2
    local RGBnewname = DeviceName .. "RGB"
    C4:RenameDevice(proxyID, RGBnewname)

    GetDeviceID()

    C4:SendToProxy(5101, "ONLINE_CHANGED", {
        STATE = "True"
    })
    C4:SendToProxy(5101, "ONLINE_CHANGED", "True", "NOTIFY")
    C4:SendToProxy(5102, "ONLINE_CHANGED", {
        STATE = "True"
    })
    C4:SendToProxy(5102, "ONLINE_CHANGED", "True", "NOTIFY")
    C4:SendToProxy(5103, "ONLINE_CHANGED", {
        STATE = "True"
    })
    C4:SendToProxy(5103, "ONLINE_CHANGED", "True", "NOTIFY")

end

-- SendCommand("QueryState");	
C4:UpdateProperty("Driver Version", ProxyHelper.DriverVersion)

for k, v in pairs(Properties) do
    OnPropertyChanged(k)
end
