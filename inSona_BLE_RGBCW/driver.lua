-- Copyright 2022 Snap One, LLC. All rights reserved.
PROXY_ID = 5000

ON_DRIVER_EARLY_INIT = {}
ON_DRIVER_INIT = {}
ON_DRIVER_LATE_INIT = {}
ON_DRIVER_DESTROYED = {}
ON_PROPERTY_CHANGED = {}

PRX_CMD = {}
EX_CMD = {}
LUA_ACTION = {}
CONNECTION_CMD = {}
ADV_SCENES = {}

COLOR_MODE_FULL_COLOR = 0
COLOR_MODE_CCT = 1

DEFAULT_ON_COLOR_PRESET_ID = 1
DEFAULT_DIM_COLOR_PRESET_ID = 2

DRIVER_INSTALLED_PRESET_ID = -1

---------------------------------------------------------------------
-- Initialization/Destructor Code
---------------------------------------------------------------------
--[[
OnDriverInit
    Invoked by director when a driver is loaded. This API is provided for the driver developer to
    contain all of the driver objects that will require initialization.
--]]
function OnDriverInit()
    -- Call all ON_DRIVER_EARLY_INIT functions.
    for k, v in pairs(ON_DRIVER_EARLY_INIT) do
        if (ON_DRIVER_EARLY_INIT[k] ~= nil and type(ON_DRIVER_EARLY_INIT[k]) == "function") then
            print("ON_DRIVER_EARLY_INIT: " .. k)
            ON_DRIVER_EARLY_INIT[k]()
        end
    end

    -- Call all ON_DRIVER_INIT functions
    for k, v in pairs(ON_DRIVER_INIT) do
        if (ON_DRIVER_INIT[k] ~= nil and type(ON_DRIVER_INIT[k]) == "function") then
            print("ON_DRIVER_INIT: " .. k)
            ON_DRIVER_INIT[k]()
        end
    end

    -- Fire OnPropertyChanged to set the initial Headers and other Property global sets, they'll change if Property is changed.
    for k, v in pairs(Properties) do
        OnPropertyChanged(k)
    end
end

--[[
OnDriverLateInit
    Invoked by director after all drivers in the project have been loaded. This API is provided
    for the driver developer to contain all of the driver objects that will require initialization
    after all drivers in the project have been loaded.
--]]
function OnDriverLateInit()
    -- Call all ON_DRIVER_LATE_INIT functions
    for k, v in pairs(ON_DRIVER_LATE_INIT) do
        if (ON_DRIVER_LATE_INIT[k] ~= nil and type(ON_DRIVER_LATE_INIT[k]) == "function") then
            print("ON_DRIVER_LATE_INIT: " .. k)
            ON_DRIVER_LATE_INIT[k]()
        end
    end
end

--[[
OnDriverDestroyed
    Function called by Director when a driver is removed. Release things this driver has allocated such as timers.
--]]
function OnDriverDestroyed()
    -- Call all ON_DRIVER_DESTROYED functions
    for k, v in pairs(ON_DRIVER_DESTROYED) do
        if (ON_DRIVER_DESTROYED[k] ~= nil and type(ON_DRIVER_DESTROYED[k]) == "function") then
            ON_DRIVER_DESTROYED[k]()
        end
    end
end

-- Create a Table with Logging functions
Log = {}
function Log:Create()
    -- table for logging functions
    local lt = {}
    print("created log")
    lt._logLevel = 0
    lt._outputPrint = false
    lt._outputC4Log = false
    lt._logName = "Set Log Name to display"

    function lt:SetLogLevel(level)
        print("Log Level is now: " .. level)
        self._logLevel = level
    end

    function lt:OutputPrint(value)
        self._outputPrint = value
    end

    function lt:OutputC4Log(value)
        self._outputC4Log = value
    end

    function lt:SetLogName(name)
        self._logName = name
    end

    function lt:Enabled()
        return (self._outputPrint or self._outputC4Log)
    end

    function lt:PrintTable(tValue, sIndent)
        if (type(tValue) == "table") then
            if (self._outputPrint) then
                for k, v in pairs(tValue) do
                    print(sIndent .. tostring(k) .. ":  " .. tostring(v))
                    if (type(v) == "table") then
                        self:PrintTable(v, sIndent .. "   ")
                    end
                end
            end

            if (self._outputC4Log) then
                for k, v in pairs(tValue) do
                    C4:ErrorLog(self._logName .. ": " .. sIndent .. tostring(k) .. ":  " .. tostring(v))
                    if (type(v) == "table") then
                        self:PrintTable(v, sIndent .. "   ")
                    end
                end
            end

        else
            if (self._outputPrint) then
                print(sIndent .. tValue)
            end

            if (self._outputC4Log) then
                C4:ErrorLog(self._logName .. ": " .. sIndent .. tValue)
            end
        end
    end

    function lt:Print(logLevel, sLogText)
        if (self._logLevel >= logLevel) then
            if (type(sLogText) == "table") then
                self:PrintTable(sLogText, "   ")
                return
            end

            if (self._outputPrint) then
                print(sLogText)
            end

            if (self._outputC4Log) then
                C4:ErrorLog(self._logName .. ": " .. sLogText)
            end
        end
    end

    function lt:Fatal(strDebugText)
        self:Print(1, os.date("%c") .. " Fatal   ## " .. strDebugText)
    end

    function lt:Error(strDebugText)
        self:Print(2, os.date("%c") .. " Error   ##  " .. strDebugText)
    end

    function lt:Warn(strDebugText)
        self:Print(3, os.date("%c") .. " Warning ##   " .. strDebugText)
    end

    function lt:Info(strDebugText)
        self:Print(4, os.date("%c") .. " Info    ##    " .. strDebugText)
    end

    function lt:Debug(strDebugText)
        self:Print(5, os.date("%c") .. " Debug   ##     " .. strDebugText)
    end

    function lt:Trace(strDebugText)
        self:Print(6, os.date("%c") .. " Trace   ##     " .. strDebugText)
    end

    return lt
end

--[[
OnPropertyChanged
    Function called by Director when a property changes value.
Parameters
    sProperty
        Name of property that has changed.
Remarks
    The value of the property that has changed can be found with: Properties[sName]. Note
    that OnPropertyChanged is not called when the Property has been changed by the driver
    calling the UpdateProperty command, only when the Property is changed by the user from
    the Properties Page. This function is called by Director when a property changes value.
--]]
function OnPropertyChanged(sProperty)
    Dbg:Debug("OnPropertyChanged(" .. sProperty .. ") changed to: " .. Properties[sProperty])

    local propertyValue = Properties[sProperty]

    -- Remove any spaces (trim the property)
    local trimmedProperty = string.gsub(sProperty, " ", "")
    local trimmedProperty = string.gsub(trimmedProperty, "-", "")

    -- if function exists then execute (non-stripped)
    if (ON_PROPERTY_CHANGED[sProperty] ~= nil and type(ON_PROPERTY_CHANGED[sProperty]) == "function") then
        ON_PROPERTY_CHANGED[sProperty](propertyValue)
        return
        -- elseif trimmed function exists then execute
    elseif (ON_PROPERTY_CHANGED[trimmedProperty] ~= nil and type(ON_PROPERTY_CHANGED[trimmedProperty]) == "function") then
        ON_PROPERTY_CHANGED[trimmedProperty](propertyValue)
        return
    end
    Dbg:Error("Unhandled OnPropertyChanged(" .. sProperty .. ") changed to: " .. Properties[sProperty])
end

function ON_PROPERTY_CHANGED.Dimmable(propertyValue)
    if propertyValue == "Dimmer" then
        Dbg:Debug("Now Dimmable")
        gIsDimmable = true
    end
    if propertyValue == "Switch" then
        Dbg:Debug("Now not Dimmable")
        gIsDimmable = false
    end
    NotifyProxy('DYNAMIC_CAPABILITIES_CHANGED', {
        dimmer = gIsDimmable
    })
end

function StopDebugTimer()
    if gDebugTimer then
        gDebugTimer:Cancel()
        gDebugTimer = nil
    end
end

function StartDebugTimer()
    StopDebugTimer()
    local nMinutes = tonumber(Properties['Debug Duration Minutes'])
    gDebugTimer = C4:SetTimer(nMinutes * 60 * 1000, OnDebugTimerExpired)
end

function ON_PROPERTY_CHANGED.DebugMode(propertyValue)
    Dbg:Debug("New DebugMode: " .. propertyValue)
    StopDebugTimer()
    Dbg:OutputPrint(propertyValue:find("Print") ~= nil)
    Dbg:OutputC4Log(propertyValue:find("Log") ~= nil)
    if (propertyValue == "Off") then
        return
    end
    StartDebugTimer()
end

function ON_PROPERTY_CHANGED.SupportsColor(propertyValue)
    Dbg:Debug("New Supports Color value: " .. propertyValue)
    local supportsColor = propertyValue == "True"
    NotifyProxy('DYNAMIC_CAPABILITIES_CHANGED', {
        supports_color = supportsColor
    })
    C4:SetPropertyAttribs('Color Space', supportsColor and 0 or 1)

    -- WORKAROUND for LIGHT-928: Control-control Target color does not work if current color is
    -- XY = 0,0 (black). Therefore, set initial color to non-black
    -- This sets the inital color to Red RGB = 255,0,0
    local x, y = C4:ColorRGBtoXY(255, 0, 0)
    LightColorChanged(x, y, COLOR_MODE_FULL_COLOR)

    -- UpdateColorRates()
end

function ON_PROPERTY_CHANGED.SupportsCCT(propertyValue)
    Dbg:Debug("New Supports CCT value: " .. propertyValue)
    local supportsCCT = propertyValue == "True"
    NotifyProxy('DYNAMIC_CAPABILITIES_CHANGED', {
        supports_color_correlated_temperature = supportsCCT
    })

    C4:SetPropertyAttribs('CCT Min', supportsCCT and 0 or 1)
    C4:SetPropertyAttribs('CCT Max', supportsCCT and 0 or 1)

    if supportsCCT then
        ON_PROPERTY_CHANGED.CCTMin(Properties['CCT Min'])
        ON_PROPERTY_CHANGED.CCTMax(Properties['CCT Max'])
    end

    -- UpdateColorRates()
end

function SupportsColor()
    return Properties['Supports Color'] == 'True' or Properties['Supports CCT'] == 'True'
end

function ON_PROPERTY_CHANGED.CCTMin(propertyValue)
    Dbg:Debug("New CCT Min value: " .. propertyValue)
    NotifyProxy('DYNAMIC_CAPABILITIES_CHANGED', {
        color_correlated_temperature_min = propertyValue
    })
    gCCTMin = tonumber(propertyValue)
end
function ON_PROPERTY_CHANGED.CCTMax(propertyValue)
    Dbg:Debug("New CCT Max value: " .. propertyValue)
    NotifyProxy('DYNAMIC_CAPABILITIES_CHANGED', {
        color_correlated_temperature_max = propertyValue
    })
    gCCTMax = tonumber(propertyValue)

end

function ON_PROPERTY_CHANGED.ColorRate(propertyValue)
    Dbg:Debug("New color rate mode: " .. propertyValue)

    local newMode = 2;

    if propertyValue == "Cannot be changed" then
        newMode = 0
    end
    if propertyValue == "Single Rate for Color and Brightness" then
        newMode = 1
    end
    if propertyValue == "Color and Brightness each have their own rate" then
        newMode = 2
    end

    NotifyProxy('DYNAMIC_CAPABILITIES_CHANGED', {
        color_rate_behavior = newMode
    })
end

function ON_PROPERTY_CHANGED.DriverSpecificTestPresets(propertyValue)
    Dbg:Debug("Driver specific test presets enabled: " .. propertyValue)

    local proxyDevice = GetProxyId()
    Dbg:Debug("Proxy ID : " .. proxyDevice)

    if propertyValue == "True" then
        -- Install a driver specific preset.
        tParams = {
            PRESET_NAME = "Driver Specific Preset",
            PRESET_COLOR_X = 0.1500,
            PRESET_COLOR_Y = 0.0722,
            PRESET_COLOR_MODE = 1
        }
        Dbg:Debug("Adding driver specific preset...")

        local addResult = C4:SendUIRequest(proxyDevice, "ADD_DRIVER_COLOR_PRESET", tParams)
        Dbg:Debug("Add driver preset result : " .. addResult)
    else
        -- Remove the installed driver specific preset.
        local presetId = GetPresetIdFromName("Driver Specific Preset")
        Dbg:Debug("Will remove preset with ID = " .. presetId)

        tParams = {
            PRESET_ID = presetId
        }
        local deleteResult = C4:SendUIRequest(proxyDevice, "DELETE_DRIVER_COLOR_PRESET", tParams)
        Dbg:Debug("Remove driver preset result: " .. deleteResult)
    end
end

function GetProxyId()
    return C4:GetProxyDevicesById(C4:GetDeviceID())
end

function FindChildTable(srcTable, tagName)
    if type(srcTable) ~= 'table' then
        return nil
    end

    for k, v in pairs(srcTable) do
        if v["XML_TAG"] == tagName then
            return v;
        end
    end

    return nil
end

function GetPresetIdFromName(presetName)
    local setupResult = C4:SendUIRequest(GetProxyId(), "GET_SETUP", {})
    if setupResult == nil then
        Dbg:Error("Failed to get the proxy's current setup!")
        return 0
    end

    local setupTable = C4:ConvertXMLToTable(setupResult)
    if setupTable == nil then
        Dbg:Error("Failed to convert the GET_SETUP XML to a table!")
        return 0
    end

    local targetTable = FindChildTable(setupTable, "colors")
    if type(targetTable) ~= 'table' then
        Dbg:Error("Failed to locate the colors table.  Is this a color light?")
        return 0
    end

    for k, v in pairs(targetTable) do
        if v["name"] == presetName then
            return v["id"]
        end
    end

    Dbg:Error("Failed to locate the preset named '" .. presetName .. "'!")
    return 0
end

function ON_PROPERTY_CHANGED.ColorRateMin(propertyValue)
    Dbg:Debug("New minimum color rate: " .. propertyValue)
    NotifyProxy('DYNAMIC_CAPABILITIES_CHANGED', {
        color_rate_min = propertyValue
    })
end

function ON_PROPERTY_CHANGED.ColorRateMax(propertyValue)
    Dbg:Debug("New maximum color rate: " .. propertyValue)
    NotifyProxy('DYNAMIC_CAPABILITIES_CHANGED', {
        color_rate_max = propertyValue
    })
end

function UpdateColorRates()
    local enabled = Properties['Supports Color'] == 'True' or Properties['Supports CCT'] == 'True'
    local hiddenPropAttrib = enabled and 0 or 1

    if enabled then
        ON_PROPERTY_CHANGED.ColorRateMin(Properties['Color Rate Min'])
        ON_PROPERTY_CHANGED.ColorRateMax(Properties['Color Rate Max'])
    end

    C4:SetPropertyAttribs('Color Rate Min', hiddenPropAttrib)
    C4:SetPropertyAttribs('Color Rate Max', hiddenPropAttrib)
end

function ON_PROPERTY_CHANGED.Addr(propertyValue)
    g_MacAdd = propertyValue
end

function ON_PROPERTY_CHANGED.DebugLevel(propertyValue)
    Dbg:Debug("New SetLogLevel: " .. propertyValue)
    local logLevel = 0
    if propertyValue == "Off" then
        logLevel = 0
    end
    if propertyValue == "Fatal" then
        logLevel = 1
    end
    if propertyValue == "Error" then
        logLevel = 2
    end
    if propertyValue == "Warn" then
        logLevel = 3
    end
    if propertyValue == "Info" then
        logLevel = 4
    end
    if propertyValue == "Debug" then
        logLevel = 5
    end
    if propertyValue == "Trace" then
        logLevel = 6
    end
    Dbg:SetLogLevel(logLevel)
end

function ON_PROPERTY_CHANGED.DebugDurationMinutes(propertyValue)
    Dbg:Debug("New Debug Duration Minutes: " .. propertyValue)
    Dbg:Debug("Restarting Debugging Timer: " .. propertyValue)
    if gDebugTimer then
        StartDebugTimer()
    end
end

function OnDebugTimerExpired()
    Dbg:Debug("Turning Debug Mode Off (timer expired)")
    C4:UpdateProperty("Debug Mode", "Off")
    ON_PROPERTY_CHANGED.DebugMode("Off")
end

function ReceivedFromProxy(idBinding, strCommand, tParams)
    if (tParams == nil) then
        tParams = {}
    end
    Dbg:Info("==> ReceivedFromProxy(): " .. strCommand .. " on binding " .. idBinding .. "; Params: " ..
                 table.tostring(tParams))

    -- See if the command came via a binding (top/bottom/toggle BUTTON_LINK bindings) and not from the Proxy because ReceivedFromProxy is not accurate/poorly named.
    if (idBinding == 200 or idBInding == 201 or idBinding == 202) then
        if CONNECTION_CMD[strCommand] ~= nil then
            CONNECTION_CMD[strCommand](idBinding, tParams)
        else
            print("ReceivedFromProxy: Unhandled CONNECTION_CMD command " .. strCommand);
        end
        return
    end

    if (PRX_CMD[strCommand] ~= nil) then
        PRX_CMD[strCommand](tParams)
    else
        print("ReceivedFromProxy: Unhandled proxy command " .. strCommand);
    end
end

function PRX_CMD.BLE_STATE(tParams)
    if (tParams.ID == g_MacAdd) then
        local level = tParams.LEVEL
        gBrightness = tonumber(level)

        if (tParams.func == "4") then
            -- g_temp = math.floor(((cct - gCCTMin) / (gCCTMax - gCCTMin)) * 100)
            local temp = tParams.TEMP
            local k = math.floor(temp * (gCCTMax - gCCTMin) / 100 + gCCTMin)
            local x, y = C4:ColorCCTtoXY(k)

            LightColorChanged(x, y, 1)
        elseif (tParams.func == "5") then
            local h = tParams.RGB
            local s = tParams.baohe
            local v = level
            local x, y = C4:ColorHSVtoXY(h, s, v)
            LightColorChanged(x, y, 0)

        end
        NotifyLightBrightnessChanged()

    else
        print("ReceivedFromProxy: Unhandled ID ");

    end
end

function PRX_CMD.SetID(tParams)
    local id = tParams.ID
    local name = tParams.NAME
    local displayname = C4:GetDeviceDisplayName(C4:GetDeviceID())

    if (id == displayname) then
        C4:UpdateProperty("Addr", tParams.ID)
        OnPropertyChanged("Addr")
        C4:RenameDevice(C4:GetProxyDevices(), name)
    end

end

function PRX_CMD.SET_LEVEL(tParams)
    -- This is called turn turn the light on and off.
    Dbg:Debug("level = " .. gBrightness)
    -- NotifyProxy( 'LIGHT_LEVEL', gBrightness) -- no table of params. Just the raw value here.
    RampToBrightness(tonumber(tParams.LEVEL), 1)
end

function PRX_CMD.RAMP_TO_LEVEL(tParams)
    RampToBrightness(tParams.LEVEL, tonumber(tParams.TIME))
end

function PRX_CMD.SET_BRIGHTNESS_TARGET(tParams)
    RampToBrightness(tParams.LIGHT_BRIGHTNESS_TARGET, tonumber(tParams.RATE))
end

function PRX_CMD.SET_COLOR_TARGET(tParams)
    local X, Y = tParams.LIGHT_COLOR_TARGET_X, tParams.LIGHT_COLOR_TARGET_Y
    local colorMode = tonumber(tParams.LIGHT_COLOR_TARGET_MODE)

    RampToColor(X, Y, colorMode, tonumber(tParams.RATE))
end

function RampToBrightness(level, rate)
    Dbg:Debug("RampToBrightness starting - level: " .. (level ~= nil and level or "nil") .. ", rate: " ..
                  (rate ~= nil and rate or "nil"))
    if gRampTimer then
        Dbg:Debug("Was Ramping, killing timer and starting new ramp")
        gRampTimer:Cancel()
        gRampTimer = nil
    end
    if level ~= nil then
        level = tonumber(level)
        Dbg:Trace("RampToBrightness, level: " .. level)
    else
        Dbg:Trace("RampToBrightness, level: Invalid")
        return
    end
    if rate ~= nil then
        Dbg:Trace("RampToBrightness, rate: " .. rate)
        if rate < 0 then
            rate = 0
        end

    else
        rate = 0
        Dbg:Trace("RampToBrightness, rate: Invalid")
        -- return
    end

    if gIsDimmable == false and level > 0 then
        level = 100
    end

    -- Rate < 0 means it is up to the driver to select a rate. Use 0 as instant change.

    gBrightnessTarget = tonumber(level)
    gRampTimeLeft = tonumber(rate)
    C4:SendToProxy(1, "BLE_COMMAND", {
        ["CmdType"] = "Dim",
        ["Command"] = "Command",
        ["Level"] = level,
        ["MacAdd"] = g_MacAdd,
        ["time"] = rate
    }, "NOTIFY");

    UpdateLightColor(gBrightness, gBrightnessTarget)

    if gIsDimmable == false then
        Dbg:Trace("RampToBrightness, switch going to level: " .. gBrightnessTarget)
        gBrightness = gBrightnessTarget
        NotifyLightBrightnessChanged()
        return
    end

    if gRampTimeLeft == 0 then
        gBrightness = gBrightnessTarget
        NotifyLightBrightnessChanged()
        return
    end

    Dbg:Trace("RampToBrightness, Sending LIGHT_BRIGHTNESS_CHANGING to proxy, brightness: " .. gBrightness ..
                  ", gBrightnessTarget: " .. gBrightnessTarget .. ", rate: " .. rate)
    NotifyProxy('LIGHT_BRIGHTNESS_CHANGING', {
        LIGHT_BRIGHTNESS_TARGET = gBrightnessTarget,
        RATE = rate
    })
    gRampTime = os.time()
    gRampTimer = C4:SetTimer(rate, RampFinished, false)

end

function UpdateLightColor(brightness, brightnessTarget)
    -- Check if light supports color or CCT
    if not SupportsColor() then
        return
    end

    if brightness == 0 and brightnessTarget > 0 then
        LightColorChanged(gOnColor.X, gOnColor.Y, gOnColor.mode)
    elseif brightness > 0 and brightnessTarget == 0 then
        LightColorChanged(gOffColor.X, gOffColor.Y, gOffColor.mode)
    end
end

function RampFinished()
    gBrightness = gBrightnessTarget
    Dbg:Trace("RampToBrightness, Sending LIGHT_BRIGHTNESS_CHANGED to proxy, brightness: " .. gBrightness)
    NotifyLightBrightnessChanged()
end

function RampStopped()
    if gRampTimer then
        gRampTimer:Cancel()
        gRampTimer = nil
    end
    local timeSpent = (os.time() - gRampTime) * 1000
    local potentialMove = -1 * (gBrightness - gBrightnessTarget)
    local percentOfTime = timeSpent / gRampTimeLeft
    local amountMoved = potentialMove * percentOfTime
    Dbg:Trace(
        "RampStopped, gBrightness: " .. gBrightness .. ", gBrightnessTarget: " .. gBrightnessTarget .. ", Rate: " ..
            gRampTimeLeft .. ", timeSpent: " .. timeSpent .. ", percentOfTime: " .. percentOfTime .. ", potentialMove: " ..
            potentialMove .. ", amountMoved: " .. amountMoved)
    gBrightness = gBrightness + amountMoved
    Dbg:Trace("RampStopped, Sending LIGHT_BRIGHTNESS_CHANGED to proxy, brightness: " .. gBrightness)
    NotifyLightBrightnessChanged()
end

function RampToColor(X, Y, colorMode, rate)
    Dbg:Debug("RampToColor starting - X: " .. tostring(X) .. ", Y: " .. tostring(Y) .. "mode = " .. colorMode ..
                  ", rate: " .. tostring(rate))
    if gColorRampTimer then
        Dbg:Debug("RampToColor: Was Ramping, killing timer and starting new ramp")
        StopRampToColorTimer()
    end

    if X and Y then
        Dbg:Trace("RampToColor: Color: X: " .. X .. ", Y: " .. Y)
    else
        Dbg:Trace("RampToColor: Color: Invalid")
        return
    end

    if rate then
        if rate < 0 then
            rate = 0
        end

        Dbg:Trace("RampToColor, rate: " .. rate)
    else
        Dbg:Trace("RampToColor, Rate Invalid")
        rate = 0
    end

    Dbg:Trace("RampToColor, Sending LIGHT_COLOR_CHANGING to proxy")
    NotifyProxy('LIGHT_COLOR_CHANGING', {
        LIGHT_COLOR_TARGET_X = X,
        LIGHT_COLOR_TARGET_Y = Y,
        LIGHT_COLOR_TARGET_COLOR_MODE = colorMode,
        LIGHT_COLOR_CURRENT_X = gColor.X,
        LIGHT_COLOR_CURRENT_Y = gColor.Y,
        LIGHT_COLOR_CURRENT_COLOR_MODE = gColor.mode,
        RATE = rate
    })

    if rate > 0 then
        gColorRampTimer = C4:SetTimer(rate, function()
            StopRampToColorTimer()
            Dbg:Trace("RampToColor, Sending LIGHT_COLOR_CHANGED to proxy")
            local x, y = GetSimulatedColor(X, Y, colorMode)
            LightColorChanged(x, y, colorMode)
        end)
    else
        Dbg:Trace("RampToColor, Sending LIGHT_COLOR_CHANGED to proxy")
        local x, y = GetSimulatedColor(X, Y, colorMode)
        LightColorChanged(x, y, colorMode)
    end

    if (colorMode == 1) then
        local cct = C4:ColorXYtoCCT(tonumber(X), tonumber(Y))
        g_temp = math.floor(((cct - gCCTMin) / (gCCTMax - gCCTMin)) * 100)

        C4:SendToProxy(1, "BLE_COMMAND", {
            ["CmdType"] = "Temp",
            ["Command"] = Command,
            ["Level"] = gBrightnessTarget,
            ["Temp"] = g_temp,
            ["MacAdd"] = g_MacAdd,
            ["time"] = rate
        }, "NOTIFY");

    elseif (colorMode == 0) then
        local h, s, v = C4:ColorXYtoHSV(tonumber(X), tonumber(Y))
        Dbg:Trace(string.format("GetSimulatedColor, HSV: H = %d, S = %d, V = %d]", h, s, v))

        C4:SendToProxy(1, "BLE_COMMAND", {
            ["CmdType"] = "RGB",
            ["Command"] = Command,
            ["Level"] = gBrightnessTarget,
            ["Temp"] = h,
            ["MacAdd"] = g_MacAdd,
            ["Baohe"] = s,
            ["time"] = rate
        }, "NOTIFY");

    end

end

function StopRampToColorTimer()
    if gColorRampTimer then
        gColorRampTimer:Cancel()
    end
    gColorRampTimer = nil
end

function LightColorChanged(X, Y, colorMode)
    gColor = {
        X = X,
        Y = Y,
        mode = colorMode
    }
    NotifyProxy('LIGHT_COLOR_CHANGED', {
        LIGHT_COLOR_CURRENT_X = X,
        LIGHT_COLOR_CURRENT_Y = Y,
        LIGHT_COLOR_CURRENT_COLOR_MODE = colorMode
    })
end

function GetSimulatedColor(X, Y, colorMode)
    if colorMode == COLOR_MODE_CCT then
        return X, Y
    end

    local colorSpace = Properties['Color Space']

    -- Simulate a response from a device. A device should typically respond in RGB, xyY or HSV
    -- color space. Covert XY another color space and then convert it back to XY. This will
    -- test the color conversion Lua API.
    if colorSpace == 'RGB' then
        local r, g, b = C4:ColorXYtoRGB(X, Y)
        Dbg:Trace(string.format("GetSimulatedColor, RGB = [%d, %d, %d]", r, g, b))
        return C4:ColorRGBtoXY(r, g, b)
    elseif colorSpace == 'HSV' then
        local h, s, v = C4:ColorXYtoHSV(X, Y)
        Dbg:Trace(string.format("GetSimulatedColor, HSV: H = %d, S = %d, V = %d]", h, s, v))
        return C4:ColorHSVtoXY(h, s, v)
    elseif colorSpace == 'XY' then
        return X, Y
    else
        Dbg:Error('GetSimulatedColor: Unhandled color space ' .. colorSpace)
        return nil
    end
end

function PRX_CMD.BUTTON_ACTION(tParams)
    -- This is called from the UIs
    local buttonId = tonumber(tParams.BUTTON_ID) -- Top, Bottom, of Toggle button?
    local action = tonumber(tParams.ACTION) -- Press, Release, Click ?

    if buttonId == 0 and action == 2 then -- Top Button Click
        Dbg:Debug("Button Action Top Click Release")
        if gIsDimmable == true then -- Only do dimmer, as switch will toggle once already on the Press
            RampToBrightness(gPresetLevel, gClickRateUp)
        end
    elseif buttonId == 0 and action == 1 then -- Top Button Press
        Dbg:Debug("Button Action Top Press")
        RampToBrightness(gPresetLevel, gHoldRateUp)
    elseif buttonId == 0 and action == 0 then -- Top Button Release
        Dbg:Debug("Button Action Top Hold Release")
        RampStopped()
    elseif buttonId == 1 and action == 2 then -- Bottom Button Click
        Dbg:Debug("Button Action Bottom Click Release")
        if gIsDimmable == true then -- Only do dimmer, as switch will toggle once already on the Press
            RampToBrightness(0, gClickRateDown)
        end
    elseif buttonId == 1 and action == 1 then -- Bottom Button Press
        Dbg:Debug("Button Action Bottom Press")
        RampToBrightness(0, gHoldRateDown)
    elseif buttonId == 1 and action == 0 then -- Bottom Button Release
        Dbg:Debug("Button Action Bottom Hold Release")
        RampStopped()
    elseif buttonId == 2 and action == 2 then -- Bottom Button Click
        Dbg:Debug("Button Action Toggle Click Release")
        if gIsDimmable == true then -- Only do dimmer, as switch will toggle once already on the Press
            if gBrightness == 0 then
                RampToBrightness(gPresetLevel, gClickRateUp)
            else
                RampToBrightness(0, gClickRateDown)
            end
        end
    elseif buttonId == 2 and action == 1 then -- Bottom Button Press
        Dbg:Debug("Button Action Toggle Press")
        if gBrightness == 0 then
            RampToBrightness(gPresetLevel, gHoldRateUp)
        else
            RampToBrightness(0, gHoldRateDown)
        end
    elseif buttonId == 2 and action == 0 then -- Bottom Button Release
        Dbg:Debug("Button Action Toggle Hold Release")
        RampStopped()
    else
        Dbg:Debug("Button Action Not Found")
        return;
    end
    NotifyProxy('BUTTON_ACTION', {
        BUTTON_ID = buttonId,
        ACTION = action
    }) -- Tell the proxy that we processed its request
end

function PRX_CMD.ON(tParams)
    -- This is called turn turn the light on and off.
    gBrightness = gPresetLevel
    PRX_CMD.SET_LEVEL({
        LEVEL = gPresetLevel
    })
end

function PRX_CMD.OFF(tParams)
    -- This is called turn turn the light on and off.
    PRX_CMD.SET_LEVEL({
        LEVEL = 0
    })
end

function PRX_CMD.TOGGLE(tParams)
    if (gBrightness == 0) then
        PRX_CMD.SET_LEVEL({
            LEVEL = gPresetLevel
        })
    else
        PRX_CMD.SET_LEVEL({
            LEVEL = 0
        })
    end
end

function PRX_CMD.SET_PRESET_LEVEL(tParams)
    gPresetLevel = tonumber(tParams.LEVEL)
    NotifyProxy('PRESET_LEVEL', gPresetLevel) -- no table of params. Just the raw value here.
    Dbg:Debug("New Preset Level: " .. gPresetLevel)
end

function PRX_CMD.SET_CLICK_RATE_UP(tParams)
    gClickRateUp = tonumber(tParams.RATE)
    NotifyProxy('CLICK_RATE_UP', gClickRateUp) -- no table of params. Just the raw value here.
    Dbg:Debug("New Click Rate Up: " .. gClickRateUp)
end

function PRX_CMD.SET_CLICK_RATE_DOWN(tParams)
    gClickRateDown = tonumber(tParams.RATE)
    NotifyProxy('CLICK_RATE_DOWN', gClickRateDown) -- no table of params. Just the raw value here.
    Dbg:Debug("New Click Rate Down: " .. gClickRateDown)
end

function PRX_CMD.SET_HOLD_RATE_UP(tParams)
    gHoldRateUp = tonumber(tParams.RATE)
    NotifyProxy('HOLD_RATE_UP', gHoldRateUp) -- no table of params. Just the raw value here.
    Dbg:Debug("New Click Hold Up: " .. gHoldRateUp)
end

function PRX_CMD.SET_HOLD_RATE_DOWN(tParams)
    gHoldRateDown = tonumber(tParams.RATE)
    NotifyProxy('HOLD_RATE_DOWN', gHoldRateDown) -- no table of params. Just the raw value here.
    Dbg:Debug("New Click Hold Down: " .. gHoldRateDown)
end

function PRX_CMD.SET_BUTTON_COLOR(tParams)
    local buttonId = tonumber(tParams.BUTTON_ID)
    if buttonId == 0 then
        if tParams.ON_COLOR then
            gColorTopOn = tParams.ON_COLOR
        end
        if tParams.OFF_COLOR then
            gColorTopOff = tParams.OFF_COLOR
        end
    elseif buttonId == 1 then
        if tParams.ON_COLOR then
            gColorBottomOn = tParams.ON_COLOR
        end
        if tParams.OFF_COLOR then
            gColorBottomOff = tParams.OFF_COLOR
        end
    elseif buttonId == 2 then
        if tParams.ON_COLOR then
            gColorToggleOn = tParams.ON_COLOR
        end
        if tParams.OFF_COLOR then
            gColorToggleOff = tParams.OFF_COLOR
        end
    else
        Dbg:Debug("Invalid SET_BUTTON_COLOR Button Id")
        PrintTable(tParams)
        return
    end
    if tParams.ON_COLOR then
        NotifyProxy('BUTTON_INFO', {
            BUTTON_ID = buttonId,
            ON_COLOR = tParams.ON_COLOR
        })
    end
    if tParams.OFF_COLOR then
        NotifyProxy('BUTTON_INFO', {
            BUTTON_ID = buttonId,
            OFF_COLOR = tParams.OFF_COLOR
        })
    end
end

function PRX_CMD.UPDATE_COLOR_PRESET(tParams)
    local command = tParams.COMMAND
    if command == "MODIFIED" or command == "ADDED" then
        local presetId = tonumber(tParams.ID)
        local color = {
            X = tParams.COLOR_X,
            Y = tParams.COLOR_Y,
            mode = tonumber(tParams.COLOR_MODE)
        }
        if presetId == DEFAULT_ON_COLOR_PRESET_ID then
            C4:PersistSetValue('OnColor', color)
            gOnColor = color
        elseif presetId == DEFAULT_DIM_COLOR_PRESET_ID then
            C4:PersistSetValue('OffColor', color)
            gOffColor = color
        end
    end
end

-- #########################################################
--
-- CONNECTION Functions (don't mix DO_PRESS/DO_CLICK(come via bindings) up with BUTTON_ACTIONS(Come from Proxy).  Why two completely different api's?  ... Don't get me started.

function CONNECTION_CMD.DO_PUSH(idBinding, tParams)
    if idBinding == 200 then
        Dbg:Debug("Got Press on Top idBinding: " .. idBinding)
        RampToBrightness(gPresetLevel, gHoldHoldUp)
    elseif idBinding == 201 then
        Dbg:Debug("Got Press on Bottom idBinding: " .. idBinding)
        RampToBrightness(gPresetLevel, gHoldHoldDown)
    elseif idBinding == 202 then
        Dbg:Debug("Got Press on Toggle idBinding: " .. idBinding)
        if gBrightness == 0 then
            RampToBrightness(gPresetLevel, gHoldRateUp)
        else
            RampToBrightness(0, rateDown, gHoldRateDown)
        end
    else
        Dbg:Debug("Got Press on Unknown Button idBinding: " .. idBinding)
    end
end

function CONNECTION_CMD.DO_CLICK(idBinding, tParams)
    if idBinding == 200 then
        Dbg:Debug("Got Click on Top idBinding: " .. idBinding)
        RampToBrightness(gPresetLevel, gClickRateUp)
    elseif idBinding == 201 then
        Dbg:Debug("Got Click on Bottom idBinding: " .. idBinding)
        RampToBrightness(gPresetLevel, gClickRateDown)
    elseif idBinding == 202 then
        Dbg:Debug("Got Click on Toggle idBinding: " .. idBinding)
        if gBrightness == 0 then
            RampToBrightness(gPresetLevel, gClickRateUp)
        else
            RampToBrightness(0, rateDown, gClickRateDown)
        end
    else
        Dbg:Debug("Got Click on Unknown Button idBinding: " .. idBinding)
    end
end

function CONNECTION_CMD.DO_RELEASE(idBinding, tParams)
    if idBinding == 200 then
        Dbg:Debug("Got Release on Top idBinding: " .. idBinding)
        RampStopped()
    elseif idBinding == 201 then
        Dbg:Debug("Got Release on Bottom idBinding: " .. idBinding)
        RampStopped()
    elseif idBinding == 202 then
        Dbg:Debug("Got Release on Toggle idBinding: " .. idBinding)
        RampStopped()
    else
        Dbg:Debug("Got Click on Unknown Button idBinding: " .. idBinding)
    end
end

-- #########################################################
--
-- ADVNCED LIGHTING SCENE handling
function PRX_CMD.PUSH_SCENE(tParams)
    Dbg:Debug("This light was added to an advanced scene")
    -- print(tParams)
    --[[
        FROM_GROUP = 0,
        FLASH = 0,
        SCENE_ID = 0,
        IGNORE_RAMP = 0,
        ELEMENTS = <element><delay>0</delay><rate>0</rate><level>0</level></element>,<element>...</element>,
    ]]

    count = 0
    scene = {}
    scene.scend_id = tonumber(tParams.SCENE_ID)
    scene.flash = tonumber(tParams.FLASH)
    scene.ignore_ramp = tonumber(tParams.IGNORE_RAMP)
    scene.elements = {}
    scene.elementsCount = 0
    for elementMatch in string.gmatch(tParams.ELEMENTS, "<element>.-</element>") do
        element = {}
        -- Old element data
        element.delay = tonumber(string.match(elementMatch, "<delay>(.*)</delay>"))
        element.brightnessEnabled = string.match(elementMatch, "<brightnessEnabled>(.*)</brightnessEnabled>")
        element.brightnessRate = tonumber(string.match(elementMatch, "<brightnessRate>(.*)</brightnessRate>"))
        element.brightness = tonumber(string.match(elementMatch, "<brightness>(.*)</brightness>"))
        element.colorEnabled = string.match(elementMatch, "<colorEnabled>(.*)</colorEnabled>")
        if element.colorEnabled == "True" then
            element.color = {
                x = string.match(elementMatch, "<colorX>(.*)</colorX>"),
                y = string.match(elementMatch, "<colorY>(.*)</colorY>"),
                mode = tonumber(string.match(elementMatch, "<colorMode>(.*)</colorMode>"))
            }
        end
        element.colorRate = tonumber(string.match(elementMatch, "<colorRate>(.*)</colorRate>"))
        scene.elements[count] = element
        count = count + 1
    end
    scene.elementsCount = count
    ADV_SCENES[tParams.SCENE_ID] = scene
end

function PRX_CMD.REMOVE_SCENE(tParams)
    Dbg:Debug("This light was removed from an advanced scene")
    ADV_SCENES[tParams.SCENE_ID] = nil
end

function PRX_CMD.ALL_SCENES_PUSHED(tParams)
    -- This method is called when the agent has finished sending all the scenes for this light, which occurs when
    -- the light comes online.
    -- tParams is empty
end

function PRX_CMD.CLEAR_ALL_SCENES(tParams)
    -- This method is called when the agent ready to send all the scenes for this light, which occurs when
    -- the light comes online.
    -- tParams is empty
    ADV_SCENES = {}
end

function PRX_CMD.ACTIVATE_SCENE(tParams)
    Dbg:Debug("One of my advanced scenes was activated")
    gCurScene = {}
    if (ADV_SCENES[tParams.SCENE_ID] ~= nil) then
        print("executing my part for scene " .. tParams.SCENE_ID)
        gCurSceneID = tParams.SCENE_ID -- keep this as a string
        gCurStep = 0 -- start at element
        ActivateSceneHandler()
    end
end

gSceneTimer = nil
gCurSceneID = nil
gCurStep = 0

function ActivateSceneHandler()
    Dbg:Debug("ActivateSceneHandler " .. gCurStep)
    local scene = ADV_SCENES[gCurSceneID]
    if not scene then
        Dbg:Debug("invalid scene id")
        return
    end

    local elemIdx = math.floor(gCurStep / 2)
    if (elemIdx < scene.elementsCount) then
        Dbg:Debug("Step " .. gCurStep)
        local nextStepDelay = 0
        local element = scene.elements[elemIdx]
        -- Next step in the scene
        if (gCurStep % 2 == 0) then
            -- Execute the delay
            nextStepDelay = element.delay
            Dbg:Debug("executing delay of " .. nextStepDelay .. " ms")
        else
            -- execute the ramp and light level
            local brightnessRate = 0
            if element.brightnessEnabled == 'True' then
                brightnessRate = element.brightnessRate
                local brightness = element.brightness
                RampToBrightness(brightness, brightnessRate)
            end

            local colorRate = 0
            if element.colorEnabled == 'True' then
                colorRate = element.colorRate
                RampToColor(element.color.x, element.color.y, element.color.mode, colorRate)
            end

            if brightnessRate > colorRate then
                nextStepDelay = brightnessRate
            else
                nextStepDelay = colorRate
            end
        end
        gCurStep = gCurStep + 1 -- next step in the scene
        if nextStepDelay > 0 then
            gSceneTimer = C4:SetTimer(nextStepDelay, ActivateSceneHandler)
        else
            ActivateSceneHandler()
        end
    else
        -- Then we're done with the scene. Clean up.
        Dbg:Debug("Scene is done")
        if gSceneTimer then
            gSceneTimer:Cancel()
            gSceneTimer = nil
        end
        gCurSceneID = nil
        gCurStep = 0
        return
    end
end

function PRX_CMD.RAMP_SCENE_UP(tParams)
    local scene = ADV_SCENES[tParams.SCENE_ID]
    if scene.ignore_ramp == 1 then
        Dbg:Debug("Ignoring scene ramping")
        return
    end
    local rate = tonumber(tParams.RATE)
    RampToBrightness(100, rate)
end

function PRX_CMD.RAMP_SCENE_DOWN(tParams)
    local scene = ADV_SCENES[tParams.SCENE_ID]
    if scene.ignore_ramp == 1 then
        Dbg:Debug("Ignoring scene ramping")
        return
    end
    local rate = tonumber(tParams.RATE)
    RampToBrightness(0, rate)
end

function PRX_CMD.STOP_SCENE_RAMP(tParams)
    local scene = ADV_SCENES[tParams.SCENE_ID]
    if scene.ignore_ramp == 1 then
        Dbg:Debug("Ignoring scene ramping")
        return
    end
    RampStopped()
end

-- Execute command functions

function ExecuteCommand(strCommand, tParams)
    Dbg:Info("==> ExecuteCommand(): " .. strCommand .. "; Params: " .. table.tostring(tParams))

    if EX_CMD[strCommand] ~= nil then
        EX_CMD[strCommand](tParams)
    else
        print("ExecuteCommand: Unhandled command " .. strCommand);
    end
end

function EX_CMD.LUA_ACTION(tParams)
    if (tParams ~= nil) then
        for cmd, cmdv in pairs(tParams) do
            if (cmd == "ACTION" and cmdv ~= nil and LUA_ACTION[cmdv] ~= nil) then
                LUA_ACTION[cmdv](tParams)
                break
            end
        end
    end
end

function LUA_ACTION.TEST_COLOR_RGB(tParams)
    local strColor = tParams.Color
    local tColor = {}
    for c in string.gmatch(strColor, "([^,]+)") do
        table.insert(tColor, tonumber(c))
    end

    local x, y = C4:ColorRGBtoXY(tColor[1], tColor[2], tColor[3])
    LightColorChanged(x, y, COLOR_MODE_FULL_COLOR)
end

function LUA_ACTION.TEST_COLOR_HS(tParams)
    local h, s = tParams.Hue, tParams.Sat
    local x, y = C4:ColorHSVtoXY(h, s, 100)
    LightColorChanged(x, y, COLOR_MODE_FULL_COLOR)
end

--  Helper Functions

function PrintTable(tValue, sIndent)
    local function isTable(t)
        return type(t) == 'table'
    end
    sIndent = sIndent or "   "
    if tValue == nil then
        print("Cannot print empty table")
        return -1
    end
    if not isTable(tValue) then
        print("Tried to print string as table: " .. tValue)
        return -1
    end
    for k, v in pairs(tValue) do
        Dbg:Debug(sIndent .. tostring(k) .. ":  " .. tostring(v))
        if (type(v) == "table") then
            PrintTable(v, sIndent .. "   ")
        end
    end
end

function Round(value)
    return math.floor(value + 0.5)
end

function UpdateDeviceInfo()

    local displayname = C4:GetDeviceDisplayName(C4:GetDeviceID())
    C4:SendToProxy(1, "GET_ID", {
        name = displayname
    })
end

function ON_DRIVER_INIT.Startup()
    Dbg = Log.Create()
    Dbg:SetLogName("inSona RGBCW Light")

    gBrightness = 0
    gRampTimerInterval = 500 -- ms between when we send to updates to the proxy for old(pre 3.0) notification method
    -- Current color
    gColor = {
        X = 0,
        Y = 0
    }
end

function ON_DRIVER_LATE_INIT.DefaultOnOffColors()
    gOnColor, gOffColor = C4:PersistGetValue('OnColor'), C4:PersistGetValue('OffColor')
end

function ON_DRIVER_LATE_INIT.Startup()

    ON_PROPERTY_CHANGED.Dimmable(Properties["Dimmable"])
    ON_PROPERTY_CHANGED.SupportsColor(Properties['Supports Color'])
    ON_PROPERTY_CHANGED.SupportsCCT(Properties['Supports CCT'])
    ON_PROPERTY_CHANGED.CCTMin(Properties['CCT Min'])
    ON_PROPERTY_CHANGED.CCTMax(Properties['CCT Max'])

    -- ON_PROPERTY_CHANGED.ColorRate(Properties['Color Rate'])

    ON_PROPERTY_CHANGED.DebugLevel(Properties["Debug Level"])
    ON_PROPERTY_CHANGED.DebugMode(Properties["Debug Mode"])
    ON_PROPERTY_CHANGED.DebugDurationMinutes(Properties["Debug Duration Minutes"])
    -- ON_PROPERTY_CHANGED.DriverSpecificTestPresets(Properties["Driver Specific Test Presets"])
    -- C4:SetPropertyAttribs("Supports CCT", 1)
    -- C4:SetPropertyAttribs("Supports Color", 1)
    -- C4:SetPropertyAttribs("Dimmable", 1)

    NotifyProxy('ONLINE_CHANGED', {
        STATE = "false"
    })
    NotifyProxy('ONLINE_CHANGED', {
        STATE = "true"
    })

    -- SendExtrasSetupToProxy()
    -- ExtrasStateChanged()
    UpdateDeviceInfo()

end

function NotifyProxy(Notification, tParams)
    Dbg:Info("<== NotifyProxy: Notification = " .. Notification .. " Params:" .. table.tostring(tParams))
    C4:SendToProxy(PROXY_ID, Notification, tParams, "NOTIFY", true)
end

function NotifyLightBrightnessChanged()
    NotifyProxy('LIGHT_BRIGHTNESS_CHANGED', {
        LIGHT_BRIGHTNESS_CURRENT = Round(gBrightness)
    })
end

-- Table to string functions

function table.val_to_str(v)
    if "string" == type(v) then
        v = string.gsub(v, "\n", "\\n")
        if string.match(string.gsub(v, "[^'\"]", ""), '^"+$') then
            return "'" .. v .. "'"
        end
        return '"' .. string.gsub(v, '"', '\\"') .. '"'
    else
        return "table" == type(v) and table.tostring(v) or tostring(v)
    end
end

function table.key_to_str(k)
    if "string" == type(k) and string.match(k, "^[_%a][_%a%d]*$") then
        return k
    else
        return "[" .. table.val_to_str(k) .. "]"
    end
end

function table.tostring(tbl)
    if (type(tbl) ~= "table") then
        return tbl
    end
    local result, done = {}, {}
    for k, v in ipairs(tbl) do
        table.insert(result, table.val_to_str(v))
        done[k] = true
    end
    for k, v in pairs(tbl) do
        if not done[k] then
            table.insert(result, table.key_to_str(k) .. "=" .. table.val_to_str(v))
        end
    end
    return "{" .. table.concat(result, ",") .. "}"
end

function SendExtrasSetupToProxy()
    xml = [[
<extras_setup>
      <extra>
            <object type="list" id="TestList" label="Test List" command="DO_NOTHING" param_name="mySelection">
                <list>
                        <item text="Zero" value="0"/>
                        <item text="One" value="1"/>
                        <item text="Two" value="2"/>
                        <item text="Three" value="3"/>
                </list>
            </object>
            <object type="button" id="ButtonTest" label="Test Button" command="DO_NOTHING" buttontext="NoThInG" param_name="myParam"/>

            <section label="Temporary for UI Development">
                  <object type="checkbox" id="test0" label="Test 0" command="SET_TEST0"/>
                  <object type="switch" id="test1" label="Test 1" command="SET_TEST1"/>
                  <object type="number" id="test2" label="Test 2" command="SET_TEST2" min="-10" max="10" resolution=".5"/>
                  <object type="textfield" id="test3" label="Test 3" command="SET_TEST3"/>
                  <object type="text" id="test4" label="Test 4"/>
                  <object type="icon" id="test5" command="SET_TEST5"/>
                  <object type="switch" id="group1switch" label="Command Group 1">
                        <extraparameters>
                              <param name="param1" value="value1"/>
                        </extraparameters>
                  </object>
                  <object type="button" id="group1btn" label="Command Group 1" command="cmdg1"/>
            </section>
            <section label="Images">
                  <object type="icon" id="icon1" label="Icon 1" command="ICON_1"/>
                  <object type="icon" id="icon2" label="Icon 2" command="ICON_2"/>
                  <object type="icon" id="icon3" label="Icon 3" value="https://media.licdn.com/mpr/mpr/shrink_120_120/p/6/005/030/384/0fb4bb5.jpg" command="DO_NOTHING"/>
                  <object type="icon" id="icon4" label="Icon 4" value="http://danceparadenewyork.files.wordpress.com/2011/10/460_50611301.jpg" command="DO_NOTHING"/>
            </section>
            <section label="Labels">
                  <object type="text" id="label1" label="Label 00" value="No comment" command="DO_NOTHING"/>
                  <object type="text" id="label2" label="Label 01" value="No comment" command="DO_NOTHING"/>
            </section>
            <section label="Buttons">
                  <object type="button" id="button1" label="Button 1" buttontext="Push Me!" command="DO_NOTHING">
                        <extraparameters>
                              <param name="ONE" object_link_id="slider1"/>
                              <param name="TWO" object_link_id="textfield1"/>
                              <param name="THREE" object_link_id="numberslider1"/>
                              <param name="FOUR" object_link_id="checkbox1"/>
                              <param name="FIVE" object_link_id="list1"/>
                              <param name="SIX" object_link_id="switch1"/>
                        </extraparameters>
                  </object>
            </section>
            <section label="Text Fields">
                  <object type="textfield" id="textfield1" label="Text Field 1" command="DO_NOTHING"/>
                  <object type="textfield" id="textfield2" label="Text Field 1" command="DO_NOTHING"/>
            </section>
            <section label="Sliders">
                  <object type="slider" id="slider1" label="slider 1" min="0" max="100" command="DO_NOTHING"/>
                  <object type="slider" id="slider2" label="slider 2" min="-10" max="10" command="DO_NOTHING"/>
                  <object type="slider" id="slider3" label="slider 3" min="25" max="50" command="DO_NOTHING"/>
                  <object type="slider" id="slider4" label="slider 4" command="DO_NOTHING"/>
            </section>
            <section label="Color Selectors">
                  <object type="color" id="colorSelector1" label="Color Selector 1" value="#3AC481" command="DO_NOTHING"/>
            </section>
            <section label="Switches">
                  <object type="switch" id="switch1" label="Switch 1" command="DO_NOTHING"/>
                  <object type="switch" id="switch2" label="Switch 2" command="DO_NOTHING"/>
            </section>
            <section label="Checkboxes">
                  <object type="checkbox" id="checkbox1" label="Checkbox 1" command="DO_NOTHING"> </object>
                  <object type="checkbox" id="checkbox2" label="Checkbox 2" command="DO_NOTHING"> </object>
                  <object type="checkbox" id="checkbox3" label="Checkbox 3" command="DO_NOTHING"/> </section>
            <section label="Lists">
                  <object type="list" id="list1" label="My List" command="DO_NOTHING">
                        <list>
                              <item text="One" value="1"/>
                              <item text="Two" value="2"/>
                              <item text="Three" value="3"/>
                              <item text="Four" value="4"/>
                              <item text="Five" value="5"/>
                              <item text="Six" value="6"/>
                              <item text="Seven" value="7"/>
                        </list>
                  </object>
                  <object type="list" id="list2" label="Big States List" command="DO_NOTHING">
                        <list>
                              <item text="Alabama" value="AL"/>
                              <item text="Arizona" value="AR"/>
                              <item text="Arkansas" value="AK"/>
                              <item text="California" value="CA"/>
                              <item text="Connecticut" value="CT"/>
                              <item text="Colorado" value="CO"/>
                              <item text="Delaware" value="DE"/>
                              <item text="Florida" value="FL"/>
                              <item text="Georgia" value="GA"/>
                              <item text="Indiana" value="IN"/>
                              <item text="Illinois" value="IL"/>
                              <item text="Iowa" value="IA"/>
                              <item text="Idaho" value="ID"/>
                              <item text="New Jersey" value="NJ"/>
                              <item text="New York" value="NY"/>
                              <item text="New Hampshire" value="NH"/>
                              <item text="Nevada" value="NV"/>
                              <item text="Vermont" value="VT"/>
                              <item text="West Virginia" value="WV"/>
                              <item text="Virginia" value="VA"/>
                              <item text="Ohio" value="OH"/>
                              <item text="Kentucky" value="KY"/>
                              <item text="Pennsylvania" value="PA"/>
                              <item text="Massachusetts" value="MA"/>
                              <item text="Maine" value="ME"/>
                              <item text="Michigan" value="MI"/>
                              <item text="Tennessee" value="TN"/>
                              <item text="North Carolina" value="NC"/>
                              <item text="South Carolina" value="SC"/>
                              <item text="Mississippi" value="MS"/>
                              <item text="Louisiana" value="LA"/>
                              <item text="Missouri" value="MO"/>
                              <item text="Texas" value="TX"/>
                              <item text="Nebraska" value="NE"/>
                              <item text="Kansas" value="KS"/>
                              <item text="Wyoming" value="WY"/>
                              <item text="Utah" value="UT"/>
                              <item text="Washington" value="WA"/>
                        </list>
                  </object>
            </section>
            <section label="Number Sliders">
                  <object type="number" id="numberslider1" label="Number Slider 1" command="SET_TEST2" min="1" max="10" resolution="1"/>
            </section>
      </extra>
</extras_setup>
      ]]
    NotifyProxy("EXTRAS_SETUP_CHANGED", {
        XML = removeNewlines(xml)
    })
end

function ExtrasStateChanged()
    xml = [[
        <extras_state>
            <extra>
                <object id="object1" value="0"/>
                <object id="object2" value="0" hidden="false"/>
                <object id="object3" value="0"/>
            </extra>
        </extras_state>
        ]]
    NotifyProxy("EXTRAS_STATE_CHANGED", {
        XML = removeNewlines(xml)
    })
end

function removeNewlines(string)
    return string.gsub(string, [[\n]], "") -- remove line breaks
end

