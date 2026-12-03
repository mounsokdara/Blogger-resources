local analyticsService = game:GetService("RbxAnalyticsService")
local tweenService = game:GetService("TweenService")
local userInputService = game:GetService("UserInputService")
local runService = game:GetService("RunService")
local hardwareId = analyticsService:GetClientId()
local verifyLink = "https://darahub.xyz/verify?vp="
local telegramLink = "https://t.me/DarahubRbx"
local youtubeLink = "https://youtu.be/C_jvn5kgtco"
local HapticService = game:GetService("HapticService")
local HttpService = game:GetService("HttpService")

local builderIcons = "rbxasset://LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/BuilderIcons.json"
local function icon(name, color)
    if color then
        return '<font family="' .. builderIcons .. '" color="' .. color .. '">' .. name .. '</font>'
    end
    return '<font family="' .. builderIcons .. '">' .. name .. '</font>'
end

if not hookfunction then
    local assExecutorName = "Unknown Ass Executor"
    pcall(function()
        if identifyexecutor then
            local exec = identifyexecutor()
            if type(exec) == "table" then
                assExecutorName = exec.name or exec.executor or exec.identifier or tostring(exec)
            elseif type(exec) == "string" then
                assExecutorName = exec
            end
        end
    end)
    NotifyToast({
        title = "Unc-Checks",
        content = "Your Executor is suck bro get a better one. If you ignore these steps The script wont work! INJECTOR Name: " .. assExecutorName,
        duration = 1000000000,
        icon = "triangle-exclamation",
        iconColor = "#FF0000"
    })
end

local saveFolder = "Darahub"
local saveFile = "Darahub/SixDigitCode.json"
local mainloaderUrl = "https://darahub.xyz/H8WJF2993DJ38RII8SI39X9811I8FI2KDFF9B9EKOWID8CKWW88DIC9X9/Mainloader.lua"

local function currentMonthKey()
    local t = os.date("!*t")
    return t.year * 100 + t.month
end

local function buildB64Chars()
    local chars = {}
    for b = 65, 90 do chars[#chars + 1] = string.char(b) end
    for b = 97, 122 do chars[#chars + 1] = string.char(b) end
    for b = 48, 57 do chars[#chars + 1] = string.char(b) end
    chars[#chars + 1] = "+"
    chars[#chars + 1] = "/"
    return table.concat(chars)
end
local b64Chars = buildB64Chars()

local function generateSeed()
    math.randomseed(tick() * 1000 + math.random(1, 999999))
    local out = {}
    for i = 1, 16 do
        local idx = math.random(1, #b64Chars - 2)
        out[i] = b64Chars:sub(idx, idx)
    end
    return table.concat(out)
end

local function xorCipher(data, key)
    local out = {}
    for i = 1, #data do
        local dataByte = string.byte(data, i)
        local keyByte = string.byte(key, ((i - 1) % #key) + 1)
        out[i] = string.char(bit32.bxor(dataByte, keyByte))
    end
    return table.concat(out)
end

local function base64Encode(data)
    local out = {}
    local len = #data
    local i = 1
    while i <= len do
        local b1, b2, b3 = string.byte(data, i, i + 2)
        b2 = b2 or 0
        b3 = b3 or 0
        local n = b1 * 65536 + b2 * 256 + b3
        out[#out + 1] = b64Chars:sub(math.floor(n / 262144) % 64 + 1, math.floor(n / 262144) % 64 + 1)
        out[#out + 1] = b64Chars:sub(math.floor(n / 4096) % 64 + 1, math.floor(n / 4096) % 64 + 1)
        out[#out + 1] = (i + 1 <= len) and b64Chars:sub(math.floor(n / 64) % 64 + 1, math.floor(n / 64) % 64 + 1) or "="
        out[#out + 1] = (i + 2 <= len) and b64Chars:sub(n % 64 + 1, n % 64 + 1) or "="
        i = i + 3
    end
    return table.concat(out)
end

local function base64Decode(data)
    data = data:gsub("[^" .. b64Chars .. "=]", "")
    local out = {}
    local len = #data
    local i = 1
    local function val(c)
        if c == "=" or c == "" then return 0 end
        return (b64Chars:find(c, 1, true) or 1) - 1
    end
    while i <= len do
        local c1, c2, c3, c4 = data:sub(i, i), data:sub(i + 1, i + 1), data:sub(i + 2, i + 2), data:sub(i + 3, i + 3)
        local n = val(c1) * 262144 + val(c2) * 4096 + val(c3) * 64 + val(c4)
        out[#out + 1] = string.char(math.floor(n / 65536) % 256)
        if c3 ~= "=" and c3 ~= "" then out[#out + 1] = string.char(math.floor(n / 256) % 256) end
        if c4 ~= "=" and c4 ~= "" then out[#out + 1] = string.char(n % 256) end
        i = i + 4
    end
    return table.concat(out)
end

local function toUrlSafePayload(b64)
    return (b64:gsub("+", "-"):gsub("/", "_"):gsub("=", ""))
end

local function fromUrlSafePayload(token)
    local b64 = token:gsub("-", "+"):gsub("_", "/")
    local pad = (4 - (#b64 % 4)) % 4
    return b64 .. string.rep("=", pad)
end

local function encryptTable(tbl)
    local key = generateSeed()
    local json = HttpService:JSONEncode(tbl)
    local cipher = toUrlSafePayload(base64Encode(xorCipher(json, key)))
    return key .. "." .. cipher
end

local function decryptTable(token)
    local key, cipher = token:match("^([^.]+)%.(.+)$")
    if not key or not cipher then return nil end
    local ok, json = pcall(function() return xorCipher(base64Decode(fromUrlSafePayload(cipher)), key) end)
    if not ok then return nil end
    local decodeOk, result = pcall(function() return HttpService:JSONDecode(json) end)
    if not decodeOk then return nil end
    return result
end

local function encryptPayload(hwid, seed)
    return encryptTable({ hwid = hwid, seed = seed })
end

local function generateExpectedCode(hwid, seed, monthKey)
    monthKey = monthKey or currentMonthKey()
    local combined = hwid .. "|" .. seed .. "|" .. tostring(monthKey)
    local hash = 0
    for i = 1, #combined do
        local charCode = string.byte(combined, i)
        hash = ((hash * 32) - hash + charCode)
        hash = math.abs(hash) % 2147483647
    end
    local codeNum = math.abs(hash % 900000 + 100000)
    return string.format("%06d", codeNum)
end

local function saveCode(code, seed)
    local ok, err = pcall(function()
        if isfolder and not isfolder(saveFolder) then
            makefolder(saveFolder)
        end
        local data = { code = code, hwid = hardwareId, seed = seed, timestamp = os.time(), monthKey = currentMonthKey() }
        local token = encryptTable(data)
        writefile(saveFile, HttpService:JSONEncode({ vr = token }))
    end)
    if not ok then warn("[Darahub] Failed to save code: " .. tostring(err)) end
    return ok
end

local function loadSavedData()
    local ok, result = pcall(function()
        if isfile and isfile(saveFile) then
            local content = readfile(saveFile)
            if content and #content > 0 then
                local decodeOk, wrapper = pcall(function() return HttpService:JSONDecode(content) end)
                if decodeOk and type(wrapper) == "table" and type(wrapper.vr) == "string" then
                    return decryptTable(wrapper.vr)
                end
            end
        end
        return nil
    end)
    if ok then return result end
    warn("[Darahub] Failed to read saved code: " .. tostring(result))
    return nil
end

local function runMainloader()
    local ok, err = pcall(function()
        local src = game:HttpGet(mainloaderUrl)
        local fn = loadstring(src)
        if fn then fn() end
    end)
    if not ok then warn("[Darahub] Mainloader error: " .. tostring(err)) end
end

do
    local saved = loadSavedData()
    local nowKey = currentMonthKey()
    if saved and saved.hwid == hardwareId and saved.code and saved.seed and saved.monthKey == nowKey then
        if saved.code == generateExpectedCode(hardwareId, saved.seed, nowKey) then
            runMainloader()
            return
        end
    end
end

local pendingSeed = generateSeed()

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "VerificationGUI"
screenGui.IgnoreGuiInset = true
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = game:GetService("CoreGui")

local colors = {
    primary = Color3.fromRGB(103, 80, 164),
    onPrimary = Color3.fromRGB(255, 255, 255),
    primaryContainer = Color3.fromRGB(234, 221, 255),
    onPrimaryContainer = Color3.fromRGB(33, 0, 93),
    secondary = Color3.fromRGB(98, 91, 113),
    onSecondary = Color3.fromRGB(255, 255, 255),
    secondaryContainer = Color3.fromRGB(232, 222, 248),
    onSecondaryContainer = Color3.fromRGB(29, 25, 43),
    tertiary = Color3.fromRGB(125, 82, 96),
    onTertiary = Color3.fromRGB(255, 255, 255),
    tertiaryContainer = Color3.fromRGB(255, 216, 228),
    onTertiaryContainer = Color3.fromRGB(49, 17, 29),
    error = Color3.fromRGB(179, 38, 30),
    onError = Color3.fromRGB(255, 255, 255),
    errorContainer = Color3.fromRGB(249, 222, 220),
    onErrorContainer = Color3.fromRGB(65, 14, 11),
    surface = Color3.fromRGB(255, 251, 254),
    onSurface = Color3.fromRGB(28, 27, 31),
    surfaceVariant = Color3.fromRGB(231, 224, 236),
    onSurfaceVariant = Color3.fromRGB(73, 69, 79),
    background = Color3.fromRGB(255, 251, 254),
    onBackground = Color3.fromRGB(28, 27, 31),
    surfaceContainerLowest = Color3.fromRGB(255, 255, 255),
    surfaceContainerLow = Color3.fromRGB(247, 242, 250),
    surfaceContainer = Color3.fromRGB(243, 237, 247),
    surfaceContainerHigh = Color3.fromRGB(236, 230, 240),
    surfaceContainerHighest = Color3.fromRGB(230, 224, 233),
    outline = Color3.fromRGB(121, 116, 126),
    outlineVariant = Color3.fromRGB(202, 196, 208),
    shadow = Color3.fromRGB(0, 0, 0),
    scrim = Color3.fromRGB(0, 0, 0),
    inverseSurface = Color3.fromRGB(49, 48, 51),
    inverseOnSurface = Color3.fromRGB(244, 239, 244),
    inversePrimary = Color3.fromRGB(208, 188, 255),
    success = Color3.fromRGB(46, 125, 50),
    black = Color3.fromRGB(0, 0, 0),
    lightGreen = Color3.fromRGB(67, 201, 0),
    onLightGreen = Color3.fromRGB(255, 255, 255),
}

local openOffsetY = 24
local closeOffsetY = 24
local openDuration = 0.4
local closeDuration = 0.2
local openStartScale = 0.9

local mainFrame = Instance.new("CanvasGroup")
mainFrame.Name = "MainCard"
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.Position = UDim2.new(0.5, 0, 0.5, openOffsetY)
mainFrame.Size = UDim2.new(0.25, 0, 1, 0)
mainFrame.BackgroundColor3 = colors.surfaceContainer
mainFrame.BackgroundTransparency = 0
mainFrame.BorderSizePixel = 0
mainFrame.ClipsDescendants = true
mainFrame.Active = true
mainFrame.GroupTransparency = 1
mainFrame.GroupColor3 = Color3.fromRGB(255, 255, 255)
mainFrame.Parent = screenGui

local uiScale = Instance.new("UIScale")
uiScale.Scale = openStartScale
uiScale.Parent = mainFrame

local aspect = Instance.new("UIAspectRatioConstraint")
aspect.AspectRatio = 340 / 470
aspect.AspectType = Enum.AspectType.FitWithinMaxSize
aspect.DominantAxis = Enum.DominantAxis.Width
aspect.Parent = mainFrame

local cardCorner = Instance.new("UICorner")
cardCorner.CornerRadius = UDim.new(0.07, 0)
cardCorner.Parent = mainFrame

local stroke = Instance.new("UIStroke")
stroke.Color = colors.outlineVariant
stroke.Thickness = 1
stroke.Parent = mainFrame

local headerFrame = Instance.new("Frame")
headerFrame.Name = "Header"
headerFrame.BackgroundColor3 = colors.primary
headerFrame.BackgroundTransparency = 0
headerFrame.BorderSizePixel = 0
headerFrame.Size = UDim2.new(1, 0, 0.15, 0)
headerFrame.Position = UDim2.new(0, 0, 0, 0)
headerFrame.Active = true
headerFrame.Parent = mainFrame

local headerTitle = Instance.new("TextLabel")
headerTitle.Name = "HeaderTitle"
headerTitle.Text = icon("shield-check") .. "  Verification"
headerTitle.TextColor3 = colors.onPrimary
headerTitle.BackgroundTransparency = 1
headerTitle.Font = Enum.Font.GothamBold
headerTitle.TextSize = 18
headerTitle.TextXAlignment = Enum.TextXAlignment.Left
headerTitle.RichText = true
headerTitle.Size = UDim2.new(0.72, 0, 1, 0)
headerTitle.Position = UDim2.new(0.06, 0, 0, 0)
headerTitle.Active = false
headerTitle.Parent = headerFrame

local function createRoundedGroup(parent, name, size, position, cornerRadius)
    local group = Instance.new("CanvasGroup")
    group.Name = name
    group.BackgroundTransparency = 1
    group.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    group.BorderSizePixel = 0
    group.ClipsDescendants = true
    group.Active = true
    group.GroupTransparency = 0
    group.GroupColor3 = Color3.fromRGB(255, 255, 255)
    group.Size = size
    group.Position = position
    group.Parent = parent

    local corner = Instance.new("UICorner")
    corner.CornerRadius = cornerRadius
    corner.Parent = group

    return group
end

local closeGroup = createRoundedGroup(
    headerFrame,
    "CloseGroup",
    UDim2.new(0.12, 0, 0.55, 0),
    UDim2.new(0.84, 0, 0.225, 0),
    UDim.new(1, 0)
)
Instance.new("UIAspectRatioConstraint").Parent = closeGroup
local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.Text = icon("x")
closeButton.TextColor3 = colors.onPrimary
closeButton.BackgroundTransparency = 1
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 18
closeButton.AutoButtonColor = false
closeButton.ClipsDescendants = false
closeButton.RichText = true
closeButton.Active = true
closeButton.Size = UDim2.new(1, 0, 1, 0)
closeButton.Position = UDim2.new(0, 0, 0, 0)
closeButton.Parent = closeGroup

local subtitleLabel = Instance.new("TextLabel")
subtitleLabel.Name = "Subtitle"
subtitleLabel.Text = "Enter your 6-digit verification code"
subtitleLabel.TextColor3 = colors.onSurfaceVariant
subtitleLabel.BackgroundTransparency = 1
subtitleLabel.Font = Enum.Font.Gotham
subtitleLabel.TextSize = 12
subtitleLabel.TextXAlignment = Enum.TextXAlignment.Left
subtitleLabel.Size = UDim2.new(0.882, 0, 0.043, 0)
subtitleLabel.Position = UDim2.new(0.059, 0, 0.185, 0)
subtitleLabel.Parent = mainFrame

local inputContainer = Instance.new("Frame")
inputContainer.Name = "InputContainer"
inputContainer.BackgroundColor3 = colors.surfaceContainerHighest
inputContainer.BackgroundTransparency = 0
inputContainer.BorderSizePixel = 0
inputContainer.ClipsDescendants = true
inputContainer.Size = UDim2.new(0.882, 0, 0.102, 0)
inputContainer.Position = UDim2.new(0.059, 0, 0.255, 0)
inputContainer.Parent = mainFrame

local inputCorner = Instance.new("UICorner")
inputCorner.CornerRadius = UDim.new(0.208, 0)
inputCorner.Parent = inputContainer

local inputStroke = Instance.new("UIStroke")
inputStroke.Color = colors.outline
inputStroke.Thickness = 1
inputStroke.Parent = inputContainer

local codeInput = Instance.new("TextBox")
codeInput.Name = "CodeInput"
codeInput.PlaceholderText = ""
codeInput.Text = ""
codeInput.ClearTextOnFocus = false
codeInput.BackgroundTransparency = 1
codeInput.TextColor3 = colors.onSurface
codeInput.PlaceholderColor3 = colors.onSurfaceVariant
codeInput.Font = Enum.Font.Gotham
codeInput.TextSize = 16
codeInput.TextXAlignment = Enum.TextXAlignment.Center
codeInput.Size = UDim2.new(0.933, 0, 0.792, 0)
codeInput.Position = UDim2.new(0.033, 0, 0.104, 0)
codeInput.Parent = inputContainer

local floatingLabel = Instance.new("TextLabel")
floatingLabel.Name = "FloatingLabel"
floatingLabel.Text = "Verification Code"
floatingLabel.TextColor3 = colors.primary
floatingLabel.BackgroundTransparency = 1
floatingLabel.Font = Enum.Font.GothamMedium
floatingLabel.TextSize = 11
floatingLabel.Visible = false
floatingLabel.Position = UDim2.new(0.033, 0, -0.146, 0)
floatingLabel.Parent = inputContainer

local verifyGroup = createRoundedGroup(
    mainFrame,
    "VerifyGroup",
    UDim2.new(0.882, 0, 0.078, 0),
    UDim2.new(0.059, 0, 0.375, 0),
    UDim.new(0.55, 0)
)

local verifyButton = Instance.new("TextButton")
verifyButton.Name = "VerifyButton"
verifyButton.Text = "VERIFY"
verifyButton.BackgroundColor3 = colors.lightGreen
verifyButton.TextColor3 = colors.onLightGreen
verifyButton.Font = Enum.Font.GothamBold
verifyButton.TextSize = 13
verifyButton.AutoButtonColor = false
verifyButton.ClipsDescendants = false
verifyButton.Size = UDim2.new(1, 0, 1, 0)
verifyButton.Position = UDim2.new(0, 0, 0, 0)
verifyButton.Parent = verifyGroup

local copyLinkGroup = createRoundedGroup(
    mainFrame,
    "CopyLinkGroup",
    UDim2.new(0.882, 0, 0.078, 0),
    UDim2.new(0.059, 0, 0.468, 0),
    UDim.new(0.55, 0)
)

local copyLinkButton = Instance.new("TextButton")
copyLinkButton.Name = "CopyLinkButton"
copyLinkButton.Text = "Get Verify Code"
copyLinkButton.BackgroundColor3 = colors.surfaceContainerHighest
copyLinkButton.TextColor3 = colors.black
copyLinkButton.Font = Enum.Font.GothamBold
copyLinkButton.TextSize = 12
copyLinkButton.AutoButtonColor = false
copyLinkButton.ClipsDescendants = false
copyLinkButton.Size = UDim2.new(1, 0, 1, 0)
copyLinkButton.Position = UDim2.new(0, 0, 0, 0)
copyLinkButton.Parent = copyLinkGroup

local copyTelegramGroup = createRoundedGroup(
    mainFrame,
    "CopyTelegramGroup",
    UDim2.new(0.882, 0, 0.078, 0),
    UDim2.new(0.059, 0, 0.561, 0),
    UDim.new(0.55, 0)
)

local copyTelegramButton = Instance.new("TextButton")
copyTelegramButton.Name = "CopyTelegramButton"
copyTelegramButton.Text = ""
copyTelegramButton.BackgroundColor3 = colors.surfaceContainerHighest
copyTelegramButton.TextColor3 = colors.black
copyTelegramButton.Font = Enum.Font.GothamBold
copyTelegramButton.TextSize = 12
copyTelegramButton.AutoButtonColor = false
copyTelegramButton.ClipsDescendants = false
copyTelegramButton.Size = UDim2.new(1, 0, 1, 0)
copyTelegramButton.Position = UDim2.new(0, 0, 0, 0)
copyTelegramButton.Parent = copyTelegramGroup

-- Centered container holding the icon circle + text
local telegramContent = Instance.new("Frame")
telegramContent.Name = "TelegramContent"
telegramContent.BackgroundTransparency = 1
telegramContent.BorderSizePixel = 0
telegramContent.Active = false
telegramContent.AnchorPoint = Vector2.new(0.5, 0.5)
telegramContent.Position = UDim2.new(0.5, 0, 0.5, 0)
telegramContent.Size = UDim2.new(0, 0, 1, 0)
telegramContent.AutomaticSize = Enum.AutomaticSize.X
telegramContent.ZIndex = 2
telegramContent.Parent = copyTelegramButton

local telegramContentLayout = Instance.new("UIListLayout")
telegramContentLayout.FillDirection = Enum.FillDirection.Horizontal
telegramContentLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
telegramContentLayout.VerticalAlignment = Enum.VerticalAlignment.Center
telegramContentLayout.SortOrder = Enum.SortOrder.LayoutOrder
telegramContentLayout.Padding = UDim.new(0, 6)
telegramContentLayout.Parent = telegramContent

-- Blue circular background for the paper-airplane icon
local telegramIconCircle = Instance.new("Frame")
telegramIconCircle.Name = "TelegramIconCircle"
telegramIconCircle.BackgroundColor3 = Color3.fromRGB(38, 165, 228) -- #26A5E4
telegramIconCircle.BackgroundTransparency = 0
telegramIconCircle.BorderSizePixel = 0
telegramIconCircle.Active = false
telegramIconCircle.Size = UDim2.new(0, 18, 0, 18)
telegramIconCircle.LayoutOrder = 1
telegramIconCircle.ZIndex = 2
telegramIconCircle.Parent = telegramContent

local telegramIconCircleCorner = Instance.new("UICorner")
telegramIconCircleCorner.CornerRadius = UDim.new(1, 0)
telegramIconCircleCorner.Parent = telegramIconCircle

local telegramIconLabel = Instance.new("TextLabel")
telegramIconLabel.Name = "TelegramIconLabel"
telegramIconLabel.Text = icon("paper-airplane", "#FFFFFF")
telegramIconLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
telegramIconLabel.BackgroundTransparency = 1
telegramIconLabel.Font = Enum.Font.GothamBold
telegramIconLabel.TextSize = 10
telegramIconLabel.RichText = true
telegramIconLabel.Active = false
telegramIconLabel.Size = UDim2.new(1, 0, 1, 0)
telegramIconLabel.Position = UDim2.new(0, 0, 0, 0)
telegramIconLabel.ZIndex = 3
telegramIconLabel.Parent = telegramIconCircle

local telegramTextLabel = Instance.new("TextLabel")
telegramTextLabel.Name = "TelegramTextLabel"
telegramTextLabel.Text = "Join our Telegram"
telegramTextLabel.TextColor3 = colors.black
telegramTextLabel.BackgroundTransparency = 1
telegramTextLabel.Font = Enum.Font.GothamBold
telegramTextLabel.TextSize = 12
telegramTextLabel.TextXAlignment = Enum.TextXAlignment.Left
telegramTextLabel.TextYAlignment = Enum.TextYAlignment.Center
telegramTextLabel.Active = false
telegramTextLabel.AutomaticSize = Enum.AutomaticSize.X
telegramTextLabel.Size = UDim2.new(0, 0, 1, 0)
telegramTextLabel.LayoutOrder = 2
telegramTextLabel.ZIndex = 2
telegramTextLabel.Parent = telegramContent

-- NEW: YouTube tutorial button
local copyYoutubeGroup = createRoundedGroup(
    mainFrame,
    "CopyYoutubeGroup",
    UDim2.new(0.882, 0, 0.078, 0),
    UDim2.new(0.059, 0, 0.654, 0),
    UDim.new(0.55, 0)
)

local copyYoutubeButton = Instance.new("TextButton")
copyYoutubeButton.Name = "CopyYoutubeButton"
copyYoutubeButton.Text = icon("youtube", "#FF0000") .. ' <font color="#000000">YouTube Tutorial</font>'
copyYoutubeButton.BackgroundColor3 = colors.surfaceContainerHighest
copyYoutubeButton.TextColor3 = colors.black
copyYoutubeButton.Font = Enum.Font.GothamBold
copyYoutubeButton.TextSize = 12
copyYoutubeButton.AutoButtonColor = false
copyYoutubeButton.ClipsDescendants = false
copyYoutubeButton.RichText = true
copyYoutubeButton.Size = UDim2.new(1, 0, 1, 0)
copyYoutubeButton.Position = UDim2.new(0, 0, 0, 0)
copyYoutubeButton.Parent = copyYoutubeGroup

local statusLabel = Instance.new("TextLabel")
statusLabel.Name = "StatusLabel"
statusLabel.Text = ""
statusLabel.TextColor3 = colors.primary
statusLabel.BackgroundTransparency = 1
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 11
statusLabel.TextXAlignment = Enum.TextXAlignment.Center
statusLabel.RichText = true
statusLabel.Size = UDim2.new(0.882, 0, 0.06, 0)
statusLabel.Position = UDim2.new(0.059, 0, 0.745, 0)
statusLabel.Parent = mainFrame

local helperText = Instance.new("TextLabel")
helperText.Name = "HelperText"
helperText.Text = icon("lightning-bolt") .. " Your unique HWID is used to generate codes"
helperText.TextColor3 = colors.onSurfaceVariant
helperText.BackgroundTransparency = 1
helperText.Font = Enum.Font.Gotham
helperText.TextSize = 10
helperText.TextXAlignment = Enum.TextXAlignment.Center
helperText.RichText = true
helperText.Size = UDim2.new(0.882, 0, 0.043, 0)
helperText.Position = UDim2.new(0.059, 0, 0.93, 0)
helperText.Parent = mainFrame

local isClosing = false
local isOpening = true

local function Open()
    mainFrame.GroupTransparency = 1
    mainFrame.Position = UDim2.new(0.5, 0, 0.5, openOffsetY)
    uiScale.Scale = openStartScale

    local info = TweenInfo.new(openDuration, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    tweenService:Create(mainFrame, info, {
        GroupTransparency = 0,
        Position = UDim2.new(0.5, 0, 0.5, 0),
    }):Play()
    local scaleTween = tweenService:Create(uiScale, info, { Scale = 1 })
    scaleTween:Play()
    scaleTween.Completed:Connect(function()
        isOpening = false
    end)
end

local function Close(callback)
    if isClosing then return end
    isClosing = true

    local info = TweenInfo.new(closeDuration, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
    tweenService:Create(mainFrame, info, {
        GroupTransparency = 1,
        Position = UDim2.new(0.5, 0, 0.5, closeOffsetY),
    }):Play()
    local scaleTween = tweenService:Create(uiScale, info, { Scale = openStartScale })
    scaleTween:Play()
    scaleTween.Completed:Connect(function()
        if screenGui and screenGui.Parent then
            screenGui:Destroy()
        end
        if callback then callback() end
    end)
end

local activeRipples = {}
local rippleIdCounter = 0

local function destroyRippleFor(inputObject)
    local entry = activeRipples[inputObject]
    if entry then
        if entry.frame and entry.frame.Parent then
            entry.frame:Destroy()
        end
        activeRipples[inputObject] = nil
    end
end

local function fadeOutRippleFor(inputObject)
    local entry = activeRipples[inputObject]
    if not entry or not entry.frame or not entry.frame.Parent then
        destroyRippleFor(inputObject)
        return
    end
    if entry.fading then return end
    entry.fading = true
    local fadeTween = tweenService:Create(entry.frame, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
        BackgroundTransparency = 1
    })
    fadeTween:Play()
    fadeTween.Completed:Connect(function()
        destroyRippleFor(inputObject)
    end)
end

local function createRipple(button, inputObject, rippleColor, startTransparency, peakTransparency)
    if not button or not button.Parent then return end
    if not inputObject or not inputObject.Position then return end

    destroyRippleFor(inputObject)

    local buttonPos = button.AbsolutePosition
    if not buttonPos or buttonPos.X ~= buttonPos.X or buttonPos.Y ~= buttonPos.Y then return end

    local rippleSize = 1000
    local relativeX = inputObject.Position.X - buttonPos.X
    local relativeY = inputObject.Position.Y - buttonPos.Y

    local ripple = Instance.new("Frame")
    ripple.Name = "Ripple_" .. tostring(rippleIdCounter)
    rippleIdCounter = rippleIdCounter + 1
    ripple.BackgroundColor3 = rippleColor or Color3.fromRGB(255, 255, 255)
    ripple.BackgroundTransparency = startTransparency or 0.6
    ripple.BorderSizePixel = 0
    ripple.ZIndex = 1
    ripple.ClipsDescendants = false
    ripple.Parent = button

    local rippleCorner = Instance.new("UICorner")
    rippleCorner.CornerRadius = UDim.new(1, 0)
    rippleCorner.Parent = ripple

    ripple.Size = UDim2.new(0, 0, 0, 0)
    ripple.Position = UDim2.new(0, relativeX, 0, relativeY)
    ripple.AnchorPoint = Vector2.new(0.5, 0.5)

    local growTween = tweenService:Create(ripple, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, rippleSize, 0, rippleSize),
        BackgroundTransparency = peakTransparency or 0.3
    })
    growTween:Play()

    activeRipples[inputObject] = { frame = ripple, button = button, fading = false }
    return ripple
end

local function bindRipple(button, rippleColor, startTransparency, peakTransparency)
    button.InputBegan:Connect(function(input)
        if input.UserInputState ~= Enum.UserInputState.Begin then return end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and
           input.UserInputType ~= Enum.UserInputType.Touch then return end
        createRipple(button, input, rippleColor, startTransparency, peakTransparency)
    end)

    button.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or
           input.UserInputType == Enum.UserInputType.Touch then
            fadeOutRippleFor(input)
        end
    end)
end

bindRipple(closeButton, Color3.fromRGB(255, 255, 255), 0.6, 0.3)
bindRipple(verifyButton, Color3.fromRGB(20, 60, 25), 0.85, 0.75)
bindRipple(copyLinkButton, Color3.fromRGB(0, 0, 0), 0.82, 0.72)
bindRipple(copyTelegramButton, Color3.fromRGB(0, 0, 0), 0.82, 0.72)
bindRipple(copyYoutubeButton, Color3.fromRGB(0, 0, 0), 0.82, 0.72) -- NEW

local activeDrag = nil

headerFrame.InputBegan:Connect(function(input)
    if input.UserInputState ~= Enum.UserInputState.Begin then return end
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 and
       input.UserInputType ~= Enum.UserInputType.Touch then return end
    if activeDrag or isClosing or isOpening then return end

    local pos = input.Position
    local cbPos = closeGroup.AbsolutePosition
    local cbSize = closeGroup.AbsoluteSize
    if pos.X >= cbPos.X and pos.X <= cbPos.X + cbSize.X
       and pos.Y >= cbPos.Y and pos.Y <= cbPos.Y + cbSize.Y then
        return
    end

    activeDrag = {
        input = input,
        startPos = input.Position,
        frameStartPos = mainFrame.Position,
    }
end)

userInputService.InputChanged:Connect(function(input)
    if not activeDrag then return end
    if input ~= activeDrag.input then return end
    if input.UserInputType ~= Enum.UserInputType.MouseMovement and
       input.UserInputType ~= Enum.UserInputType.Touch then return end
    local currentPos = input.Position
    if not currentPos or currentPos.X ~= currentPos.X then return end
    local delta = currentPos - activeDrag.startPos
    mainFrame.Position = UDim2.new(
        activeDrag.frameStartPos.X.Scale,
        activeDrag.frameStartPos.X.Offset + delta.X,
        activeDrag.frameStartPos.Y.Scale,
        activeDrag.frameStartPos.Y.Offset + delta.Y
    )
end)

userInputService.InputEnded:Connect(function(input)
    if activeDrag and input == activeDrag.input then
        activeDrag = nil
    end
end)

local function verifyCode(inputCode)
    if not inputCode or #inputCode ~= 6 or not tonumber(inputCode) then
        if HapticService:IsMotorSupported(Enum.UserInputType.Gamepad1, Enum.VibrationMotor.Large) then
            HapticService:SetMotor(Enum.UserInputType.Gamepad1, Enum.VibrationMotor.Large, 1.0)
            task.wait(0.2)
            HapticService:SetMotor(Enum.UserInputType.Gamepad1, Enum.VibrationMotor.Large, 0)
        end
        return false, icon("triangle-exclamation") .. " Please enter a valid 6-digit code"
    end
    local expectedCode = generateExpectedCode(hardwareId, pendingSeed, currentMonthKey())
    if inputCode == expectedCode then
        return true, icon("circle-check") .. " Code verified successfully!"
    else
        if HapticService:IsMotorSupported(Enum.UserInputType.Gamepad1, Enum.VibrationMotor.Large) then
            HapticService:SetMotor(Enum.UserInputType.Gamepad1, Enum.VibrationMotor.Large, 1.0)
            task.wait(0.2)
            HapticService:SetMotor(Enum.UserInputType.Gamepad1, Enum.VibrationMotor.Large, 0)
        end
        return false, icon("circle-x") .. " Invalid verification code"
    end
end

local function copyToClipboard(text)
    local clipboardSuccess = pcall(function() setclipboard(text) end)
    if clipboardSuccess then return true end
    local textbox = Instance.new("TextBox")
    textbox.Text = text
    textbox.Position = UDim2.new(0, -1000, 0, -1000)
    textbox.Parent = screenGui
    textbox:CaptureFocus()
    textbox:ReleaseFocus()
    textbox:Destroy()
    return true
end

local function shakeFrame()
    local originalPosition = mainFrame.Position
    for i = 1, 6 do
        local offset = (i % 2 == 0 and -6 or 6)
        mainFrame.Position = UDim2.new(originalPosition.X.Scale, originalPosition.X.Offset + offset,
                                        originalPosition.Y.Scale, originalPosition.Y.Offset)
        task.wait(0.04)
    end
    mainFrame.Position = originalPosition
end

codeInput:GetPropertyChangedSignal("Text"):Connect(function()
    local text = codeInput.Text
    local filtered = text:gsub("[^%d]", "")
    if #filtered > 6 then filtered = filtered:sub(1, 6) end
    if filtered ~= text then codeInput.Text = filtered end
    floatingLabel.Visible = (#codeInput.Text > 0)
    if #codeInput.Text > 0 then
        inputStroke.Color = colors.primary
    else
        inputStroke.Color = colors.outline
    end
end)

codeInput.Focused:Connect(function()
    inputStroke.Color = colors.primary
    inputStroke.Thickness = 2
    inputContainer.BackgroundColor3 = colors.surface
end)

local isVerifying = false

local function handleVerify()
    if isVerifying then return end
    isVerifying = true
    local code = codeInput.Text
    local success, message = verifyCode(code)
    statusLabel.Text = message
    if success then
        statusLabel.TextColor3 = colors.success
        local saved = saveCode(code, pendingSeed)
        if not saved then
            statusLabel.Text = icon("triangle-exclamation") .. " Verified, but failed to save"
        end
        task.wait(0.6)
        Close(function()
            runMainloader()
        end)
    else
        statusLabel.TextColor3 = colors.error
        shakeFrame()
        codeInput.Text = ""
        codeInput:CaptureFocus()
        isVerifying = false
    end
end

codeInput.FocusLost:Connect(function(enterPressed)
    inputStroke.Thickness = 1
    if #codeInput.Text == 0 then
        inputStroke.Color = colors.outline
        inputContainer.BackgroundColor3 = colors.surfaceContainerHighest
    end
    if enterPressed then handleVerify() end
end)

verifyButton.MouseButton1Click:Connect(handleVerify)

closeButton.MouseButton1Click:Connect(function()
    task.wait(0.05)
    Close()
end)

copyLinkButton.MouseButton1Click:Connect(function()
    local fullLink = verifyLink .. encryptPayload(hardwareId, pendingSeed)
    if copyToClipboard(fullLink) then
        statusLabel.Text = icon("circle-check") .. [[ Verification Link copied to clipboard!
        Paste in your browser]]
        statusLabel.TextColor3 = colors.success
    else
        statusLabel.Text = icon("circle-x") .. " Failed to copy code"
        statusLabel.TextColor3 = colors.error
    end
    task.wait(2)
    statusLabel.Text = ""
end)

copyTelegramButton.MouseButton1Click:Connect(function()
    if copyToClipboard(telegramLink) then
        statusLabel.Text = icon("circle-check") .. " Telegram link copied to clipboard!"
        statusLabel.TextColor3 = colors.success
    else
        statusLabel.Text = icon("circle-x") .. " Failed to copy link"
        statusLabel.TextColor3 = colors.error
    end
    task.wait(2)
    statusLabel.Text = ""
end)
copyYoutubeButton.MouseButton1Click:Connect(function()
    if copyToClipboard(youtubeLink) then
        statusLabel.Text = icon("circle-check") .. " YouTube tutorial link copied to clipboard!"
        statusLabel.TextColor3 = colors.success
    else
        statusLabel.Text = icon("circle-x") .. " Failed to copy link"
        statusLabel.TextColor3 = colors.error
    end
    task.wait(2)
    statusLabel.Text = ""
end)

Open()
