-- Kaze Hub loader: asks for a key, checks it on the server, then loads the real script.
local SERVER = "http://78.154.103.30:13440" -- must match BASE_URL of the key server
local KEY_FILE = "KazeSongs/key.txt"

local Http = game:GetService("HttpService")
local UIS = game:GetService("UserInputService")
local Tween = game:GetService("TweenService")
local player = game:GetService("Players").LocalPlayer
pcall(function() if not isfolder("KazeSongs") then makefolder("KazeSongs") end end)

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "KazeLoader", false
if not pcall(function() gui.Parent = gethui() end) then gui.Parent = player:WaitForChild("PlayerGui") end

local BLACK, NAVY, LINE, TEXT = Color3.fromRGB(8, 9, 14), Color3.fromRGB(20, 38, 86), Color3.fromRGB(42, 66, 130), Color3.fromRGB(226, 232, 248)
local function make(class, parent, x, y, w, h, text)
	local o = Instance.new(class)
	o.Position, o.Size, o.BorderSizePixel = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), 0
	o.BackgroundColor3 = class == "TextButton" and NAVY or Color3.fromRGB(14, 18, 32)
	if text then o.Text, o.TextColor3, o.TextSize, o.Font = text, TEXT, 14, Enum.Font.Nunito end
	if class ~= "TextLabel" and class ~= "ImageLabel" then
		Instance.new("UICorner", o).CornerRadius = UDim.new(0, 9)
		local st = Instance.new("UIStroke", o)
		st.Color, st.ApplyStrokeMode = LINE, Enum.ApplyStrokeMode.Border
	end
	o.Parent = parent
	return o
end

local win = make("Frame", gui, 0, 0, 340, 236)
win.Position, win.BackgroundColor3, win.Active = UDim2.new(0.5, -170, 0.5, -118), BLACK, true
win:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 14)
local scale = Instance.new("UIScale", win)
scale.Scale = 0.85
Tween:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Quint), {Scale = 1}):Play()

local logo = make("TextLabel", win, 16, 14, 36, 36, "KH")
logo.Font, logo.TextSize, logo.TextColor3 = Enum.Font.FredokaOne, 20, Color3.new(1, 1, 1)
Instance.new("UICorner", logo).CornerRadius = UDim.new(0, 9)
local shine = Instance.new("UIGradient", logo)
shine.Color, shine.Rotation = ColorSequence.new(Color3.fromRGB(58, 106, 240), NAVY), 60
local title = make("TextLabel", win, 60, 12, 200, 40, "Kaze Hub\nKey System")
title.BackgroundTransparency, title.Font, title.TextSize, title.TextXAlignment = 1, Enum.Font.FredokaOne, 17, Enum.TextXAlignment.Left
local close = make("TextButton", win, 300, 16, 26, 26, "X")

local sub = make("TextLabel", win, 16, 62, 308, 22, "Paste your key to continue")
sub.BackgroundTransparency = 1
local box = make("TextBox", win, 16, 90, 308, 36, "")
box.PlaceholderText, box.ClearTextOnFocus, box.TextSize = "KAZE-XXXXXX-XXXXXX-XXXXXX", false, 15
local getKey = make("TextButton", win, 16, 138, 148, 36, "Get Key")
local check = make("TextButton", win, 176, 138, 148, 36, "Check Key")
check.BackgroundColor3 = Color3.fromRGB(40, 100, 230)
local status = make("TextLabel", win, 16, 184, 308, 40, "")
status.BackgroundTransparency, status.TextWrapped, status.TextColor3 = 1, true, Color3.fromRGB(150, 170, 220)

local function say(text, bad) status.Text, status.TextColor3 = text, bad and Color3.fromRGB(255, 110, 110) or Color3.fromRGB(150, 170, 220) end

-- drag the window
local dragInput, dragStart, startPos
win.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		dragInput, dragStart, startPos = i, i.Position, win.Position
		i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then dragInput = nil end end)
	end
end)
UIS.InputChanged:Connect(function(i)
	if dragInput and (i == dragInput or i.UserInputType == Enum.UserInputType.MouseMovement) then
		local d = i.Position - dragStart
		win.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	end
end)

local reasons = {
	missing = "Invalid key.", expired = "This key has expired. Get a new one.", revoked = "This key was disabled.",
	other_user = "This key belongs to another account.", banned = "This account is banned.",
	bad_user = "Could not read your account.", rate_limited = "Too many tries. Wait a minute.", no_script = "Server error. Try again later.",
}

local busy = false
local function attempt(key)
	if busy then return end
	key = (key or ""):gsub("%s", ""):upper()
	if key == "" then say("Enter your key first.", true) return end
	busy = true
	say("Checking...")
	local ok, body = pcall(function() return game:HttpGet(("%s/api/check?key=%s&uid=%d"):format(SERVER, Http:UrlEncode(key), player.UserId)) end)
	if not ok then say("Cannot reach the server.", true) busy = false return end
	local good, data = pcall(Http.JSONDecode, Http, body)
	if not good or type(data) ~= "table" or not data.ok then
		say(reasons[good and type(data) == "table" and data.reason or ""] or "Invalid key.", true)
		busy = false
		return
	end
	pcall(writefile, KEY_FILE, key)
	say("Key accepted. Loading...")
	local ok2, src = pcall(function() return game:HttpGet(("%s/api/script?key=%s&uid=%d"):format(SERVER, Http:UrlEncode(key), player.UserId)) end)
	local fn, err = ok2 and loadstring(src)
	if not fn then say("Could not load the script. Try again.", true) busy = false return end
	gui:Destroy()
	task.spawn(fn)
end

getKey.Activated:Connect(function()
	if setclipboard then
		setclipboard(SERVER)
		say("Link copied. Open it in your browser to get a key.")
	else
		say("Open this link in your browser: " .. SERVER)
	end
end)
check.Activated:Connect(function() attempt(box.Text) end)
close.Activated:Connect(function() gui:Destroy() end)

-- remembered key
local okRead, saved = pcall(function() return isfile(KEY_FILE) and readfile(KEY_FILE) or nil end)
if okRead and saved and #saved > 5 then
	box.Text = saved
	task.defer(attempt, saved)
end
