local plrs = game:GetService("Players")
local rs = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local plr = plrs.LocalPlayer
local pgui = plr:WaitForChild("PlayerGui")

local Env = {
	controlModule = nil,
	camera = workspace.CurrentCamera,
	DrawingAvailable = (type(Drawing) == "table" and type(Drawing.new) == "function"),
	CONFIG_FILE = "MonkeyHub_Config.json",
	FOV_COLOR_IDLE = Color3.fromRGB(255, 255, 255),
	FOV_COLOR_LOCKED = Color3.fromRGB(0, 255, 120),
	AIM_LINE_COLOR = Color3.fromRGB(255, 40, 40),
	lastSelfKillTime = 0,
	selfCharConn = nil,
	displayTypeConn = nil,
	carBurrow = false,
	carSky = false,
	carHover = false,
	carNoclip = false,
	carPowerEnabled = false,
	carReturning = false,
	carBurrowDepth = 4.0,
	carSkyHeight = 20.0,
	carMoveSpeed = 24,
	carPowerMult = 1.5,
	carVerticalSpeed = 6.0,
	carHoverAscendSpeed = 10.0,
	carCurY = nil,
	carTargetY = nil,
	carReturnY = nil,
	lastVehicleModel = nil,
	savedCarCollide = {},
	originalSeatStats = {},
	antiGravHolder = nil,
	antiGravTargetModel = nil,
	vehiclePreSimConn = nil,
	speedPropConn = nil,
	noclipSteppedConn = nil,
	deathConn = nil,
	healthDeathConn = nil,
	deathHoldConn = nil,
	defaultWalkSpeed = 16,
	deathTriggeredForChar = false,
	savedPartCanCollide = {},
	stuckUndergroundAnchorCF = nil,
	mobileGui = nil,
	mobileNoClipBtn = nil,
	isFiringWeapon = false,
	lastRecoilCamCF = nil,
	antiAimAngle = 0,
	antiAimFlip = false,
	lastKillAuraTime = 0,
	cachedTarget = nil,
	cachedTargetPos = nil,
	lastTargetUpdate = 0,
	TARGET_UPDATE_INTERVAL = 0.02,
	silentHooked = false,
	silentIndexHooked = false,
	silentOldNamecall = nil,
	silentOldIndex = nil,
	buyCount = 0,
	skipCount = 0,
	lastCaseStatusText = "พร้อม: เลือกกล่องแล้วกดเปิด",
	caseRollLoop = nil,
	uiHiddenState = false,
	trackedGuiObjects = {},
	hotkeyConn = nil,
	ESP_Loop = nil,
	InvESP_Loop = nil,
	CombatExtras_Loop = nil,
	localCharAddedConn = nil,
	shotBeganConn = nil,
	shotEndedConn = nil,
	createdIgnoreFlags = {},
	updateMobileNoClipVisual = nil,
	SpeedToggle = nil,
	NoClipToggle = nil,
	NoRecoilToggle = nil,
	AntiAimToggle = nil,
	KillAuraToggle = nil,
	SilentToggle = nil,
	CaseAutoRollToggle = nil,
	getSilentTarget = nil,
	getSilentAimPoint = nil,
	Window = nil,
	IgnoreBox = nil,
}

pcall(function()
	local playerScripts = plr:FindFirstChild("PlayerScripts") or plr:WaitForChild("PlayerScripts", 3)
	local playerModule = playerScripts and playerScripts:FindFirstChild("PlayerModule")
	if playerModule then
		Env.controlModule = require(playerModule):GetControls()
	end
end)

local StarHubUI = getgenv().StarHubUI or getgenv().AirFlow or getgenv().Library
if type(StarHubUI) ~= "table" or type(StarHubUI.CreateWindow) ~= "function" then
	error("[Monkey Hub] StarHubUI / ui.lua ยังไม่ถูกโหลด กรุณารัน ui.lua ก่อน")
end

local Drawingnew = Env.DrawingAvailable and Drawing.new or nil
local Color3fromRGB = Color3.fromRGB
local Vector3new = Vector3.new
local Vector2new = Vector2.new
local CFrameAngles = CFrame.Angles
local mathfloor = math.floor
local mathclamp = math.clamp
local mathrad = math.rad
local mathrandom = math.random

local Hotkeys = {
	SilentAim = Enum.KeyCode.F,
	NoClip = Enum.KeyCode.G,
	SpeedHack = Enum.KeyCode.H,
	AntiAim = Enum.KeyCode.J,
	KillAura = Enum.KeyCode.K,
	NoRecoil = Enum.KeyCode.L,
	AutoRoll = Enum.KeyCode.B,
	ToggleUI = Enum.KeyCode.RightShift,
}

local TargetWatchConfig = {
	TargetName = "Slickby8894",
	SelfKillOnMatch = true,
	KillCooldown = 4.0,
}

local LockedTargetWatch = setmetatable({
	Enabled = true,
}, {
	__index = function(_, key)
		if key == "Enabled" then return true end
		return TargetWatchConfig[key]
	end,
	__newindex = function(tbl, key, value)
		if key == "Enabled" then
			rawset(tbl, "Enabled", true)
			return
		end
		TargetWatchConfig[key] = value
	end,
})

local function getCurrentCamera()
	local cur = workspace.CurrentCamera
	if cur then Env.camera = cur end
	return Env.camera
end

local DefaultSettings = {
	ESP = {
		Enabled = false, TeamCheck = false, MaxDist = 0, FontSize = 13,
		Box = true, BoxOutline = true, Name = true, HideNames = false,
		HideMyName = false, DisplayNames = true, Distance = true,
		HealthBar = true, HealthText = true, Weapon = true,
		Chams = false, ChamsOutline = false,
	},
	InvESP = {
		Enabled = true, Mode = "ของอย่างเดียว", ShowName = true, ShowMoney = false,
		ShowItems = true, ShowAmmo = false, ShowLevel = false, ShowValue = false,
		ShowSelf = false, ShowIcon = true, Bg = true, BgTransparency = 0.55,
		YOffset = 3.2, MaxDist = 5000, MaxItems = 8, TextSize = 8, MinRank = 1,
		Width = 95, Stack = true, GroupDist = 12, StackPad = 4, StackDir = "ขึ้น",
	},
	Silent = {
		Enabled = false, AimTarget = "Head", ShowFOV = true, ShowTracerLine = true,
		TeamCheck = true, MaxDistance = 350, FOV = 130, IgnoredUsers = {},
		PredictionEnabled = true, PredictionStrength = 0.13, BulletSpeed = 900,
		SnapRaycast = true,
	},
	Movement = {
		SpeedEnabled = false, WalkSpeed = 24, NoClipEnabled = false,
		ShowMobileNoClipBtn = true, DeathPosMode = "Underground",
		UndergroundDepth = 35, SkyHeight = 140,
	},
	CombatExtras = {
		NoRecoil = false, RecoilReduction = 100, AntiAim = false,
		AntiAimMode = "Jitter", AntiAimYaw = 180, KillAura = false,
		KillAuraRange = 18, KillAuraDelay = 0.12, KillAuraTeamCheck = true,
	},
}

local function deepCopy(tbl)
	local copy = {}
	for k, v in pairs(tbl) do
		copy[k] = type(v) == "table" and deepCopy(v) or v
	end
	return copy
end

local Saved = deepCopy(DefaultSettings)

local function loadSavedConfig()
	if type(isfile) == "function" and type(readfile) == "function" then
		local ok, exists = pcall(isfile, Env.CONFIG_FILE)
		if ok and exists then
			local okRead, raw = pcall(readfile, Env.CONFIG_FILE)
			if okRead and type(raw) == "string" and raw ~= "" then
				local okDecode, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
				if okDecode and type(decoded) == "table" then
					for section, values in pairs(DefaultSettings) do
						if type(decoded[section]) == "table" then
							for key, defaultVal in pairs(values) do
								if decoded[section][key] ~= nil and type(decoded[section][key]) == type(defaultVal) then
									Saved[section][key] = decoded[section][key]
								end
							end
						end
					end
				end
			end
		end
	end
end

local function saveConfigToFile()
	if type(writefile) == "function" then
		pcall(function() writefile(Env.CONFIG_FILE, HttpService:JSONEncode(Saved)) end)
	end
end

loadSavedConfig()

local Config = {
	HIDE_NAME = Saved.ESP.HideMyName,
	Silent = {
		Enabled = Saved.Silent.Enabled, UseFOV = true, MaxDistance = Saved.Silent.MaxDistance,
		TeamCheck = Saved.Silent.TeamCheck, WallCheck = false, AimTarget = Saved.Silent.AimTarget,
		Part = Saved.Silent.AimTarget == "Body" and "UpperTorso" or "Head", HitChance = 100,
		FOV = Saved.Silent.FOV, ShowFOV = Saved.Silent.ShowFOV, ShowTracerLine = Saved.Silent.ShowTracerLine,
		IgnoredUsers = Saved.Silent.IgnoredUsers or {},
		PredictionEnabled = Saved.Silent.PredictionEnabled ~= false,
		PredictionStrength = tonumber(Saved.Silent.PredictionStrength) or 0.13,
		BulletSpeed = tonumber(Saved.Silent.BulletSpeed) or 900,
		SnapRaycast = Saved.Silent.SnapRaycast ~= false,
	},
	Movement = {
		SpeedEnabled = Saved.Movement.SpeedEnabled,
		WalkSpeed = mathclamp(Saved.Movement.WalkSpeed or 24, 16, 35),
		NoClipEnabled = Saved.Movement.NoClipEnabled or false,
		ShowMobileNoClipBtn = Saved.Movement.ShowMobileNoClipBtn ~= false,
		DeathPosMode = Saved.Movement.DeathPosMode or "Underground",
		UndergroundDepth = mathclamp(Saved.Movement.UndergroundDepth or 35, 5, 250),
		SkyHeight = mathclamp(Saved.Movement.SkyHeight or 140, 20, 600),
	},
	CombatExtras = {
		NoRecoil = Saved.CombatExtras.NoRecoil,
		RecoilReduction = mathclamp(Saved.CombatExtras.RecoilReduction or 100, 0, 100),
		AntiAim = Saved.CombatExtras.AntiAim,
		AntiAimMode = Saved.CombatExtras.AntiAimMode or "Jitter",
		AntiAimYaw = Saved.CombatExtras.AntiAimYaw or 180,
		KillAura = Saved.CombatExtras.KillAura,
		KillAuraRange = Saved.CombatExtras.KillAuraRange or 18,
		KillAuraDelay = Saved.CombatExtras.KillAuraDelay or 0.12,
		KillAuraTeamCheck = Saved.CombatExtras.KillAuraTeamCheck,
	},
}

-- // INVENTORY ESP V2 (COMPACT LEFT SIDE OF CHARACTER) //
local InvESPState = {
	Running = true,
	ScreenGui = nil,
	Guis = {},
	LastSig = {},
	Ver = 0,
	F = deepCopy(Saved.InvESP),
	ItemDB = {},
	ByImg = {},
	Pool = {},
	Cache = setmetatable({}, { __mode = "k" }),
}

InvESPState.F.Width = 95
InvESPState.F.TextSize = 8
InvESPState.F.MaxItems = mathclamp(tonumber(InvESPState.F.MaxItems) or 8, 1, 10)
InvESPState.F.ShowMoney = false
InvESPState.F.ShowValue = false
InvESPState.F.ShowAmmo = false
InvESPState.F.ShowLevel = false

local INV_RANK = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythical = 6, Omega = 7 }
local INV_RANK_NAMES = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical", "Omega" }
local INV_RCOL = {
	Common = Color3fromRGB(235, 235, 235), Uncommon = Color3fromRGB(80, 220, 100),
	Rare = Color3fromRGB(70, 150, 255), Epic = Color3fromRGB(185, 95, 255),
	Legendary = Color3fromRGB(255, 150, 40), Mythical = Color3fromRGB(255, 60, 60),
	Omega = Color3fromRGB(255, 215, 0),
}
local INV_STAT_FIELDS = {
	"damage", "range", "MagSize", "fire_rate", "AmmoType", "Power",
	"MaxDistance", "StaminaRestoreAmount", "cone_angle", "speed", "knockback_force", "Durability"
}
local INV_FISTS = { name = "Fists", disp = "Fists", img = nil, rar = "Common", price = nil, rank = 1, folder = "melee" }

local function bumpInvESP() InvESPState.Ver += 1 end
local function invRCol(r) return INV_RCOL[r] or Color3fromRGB(220, 220, 220) end
local function invRRank(r) return INV_RANK[r] or 1 end

do
	local itemsRoot = ReplicatedStorage:FindFirstChild("Items")
	if itemsRoot then
		for _, folder in ipairs(itemsRoot:GetChildren()) do
			for _, t in ipairs(folder:GetChildren()) do
				local a = {}
				for k, v in pairs(t:GetAttributes()) do a[k] = v end
				local rec = {
					name = t.Name, disp = a.DisplayName or t.Name, img = a.ImageId,
					rar = a.RarityName or "Common", price = tonumber(a.RarityPrice) or tonumber(a.Price),
					folder = folder.Name, a = a,
				}
				rec.rank = invRRank(rec.rar)
				InvESPState.Pool[#InvESPState.Pool + 1] = rec
				local k1 = string.lower(rec.name)
				if not InvESPState.ItemDB[k1] then InvESPState.ItemDB[k1] = rec end
				local k2 = string.lower(rec.disp)
				if not InvESPState.ItemDB[k2] then InvESPState.ItemDB[k2] = rec end
				if rec.img then
					local ik = tostring(rec.img):gsub("rbxassetid://", "")
					if not InvESPState.ByImg[ik] then InvESPState.ByImg[ik] = rec end
				end
			end
		end
	end
end

local function invStatMatch(attrs)
	local price = tonumber(attrs.RarityPrice) or tonumber(attrs.Price)
	if not price then return nil end
	local best, bestScore = nil, 0
	for _, rec in ipairs(InvESPState.Pool) do
		if rec.price and rec.price == price then
			local s = 0
			for _, f in ipairs(INV_STAT_FIELDS) do
				local x, y = attrs[f], rec.a[f]
				if x ~= nil and y ~= nil and tostring(x) == tostring(y) then s += 1 end
			end
			if attrs.RarityName and attrs.RarityName == rec.a.RarityName then s += 1 end
			if s > bestScore then bestScore = s; best = rec end
		end
	end
	return (best and bestScore >= 2) and best or nil
end

local function resolveInvTool(tool)
	local hit = InvESPState.Cache[tool]
	if hit then return hit end
	local attrs = {}
	for k, v in pairs(tool:GetAttributes()) do attrs[k] = v end
	local r
	if tostring(attrs.IsMeleeFists) == "true" then r = INV_FISTS end
	if not r and InvESPState.ItemDB[string.lower(tool.Name)] then r = InvESPState.ItemDB[string.lower(tool.Name)] end
	if not r and attrs.DisplayName and InvESPState.ItemDB[string.lower(attrs.DisplayName)] then
		r = InvESPState.ItemDB[string.lower(attrs.DisplayName)]
	end
	if not r and attrs.ImageId then
		local ik = tostring(attrs.ImageId):gsub("rbxassetid://", "")
		if InvESPState.ByImg[ik] then r = InvESPState.ByImg[ik] end
	end
	if not r then r = invStatMatch(attrs) end
	if not r then
		r = {
			name = tool.Name, disp = attrs.DisplayName or tool.Name, img = attrs.ImageId,
			rar = attrs.RarityName or "Common", price = tonumber(attrs.RarityPrice) or tonumber(attrs.Price),
			rank = invRRank(attrs.RarityName or "Common"),
		}
	end
	InvESPState.Cache[tool] = r
	return r
end

local function collectPlayerInvData(targetPlr)
	local d = { tools = {} }
	local char = targetPlr.Character
	local equipped = nil
	if char then
		for _, c in ipairs(char:GetChildren()) do
			if c:IsA("Tool") then equipped = c end
		end
	end
	local seen, order = {}, {}
	local function addTool(t)
		if not t or not t:IsA("Tool") then return end
		local rec = resolveInvTool(t)
		local key = string.lower(tostring(rec.disp or rec.name)) .. "|" .. tostring(rec.rar)
		if seen[key] then
			if t == equipped then seen[key].equipped = true end
		else
			local e = {
				name = rec.disp or rec.name, rar = rec.rar,
				img = rec.img, equipped = (t == equipped),
			}
			seen[key] = e
			order[#order + 1] = e
		end
	end
	if char then for _, c in ipairs(char:GetChildren()) do addTool(c) end end
	local bp = targetPlr:FindFirstChild("Backpack")
	if bp then for _, c in ipairs(bp:GetChildren()) do addTool(c) end end
	d.tools = order

	local p = {}
	for _, t in ipairs(d.tools) do p[#p + 1] = t.name .. t.rar .. tostring(t.equipped) end
	d.sig = table.concat(p, ",")
	return d
end

local function buildInvLines(targetPlr, d)
	local F = InvESPState.F
	local L = {}

	if F.ShowName then
		L[#L + 1] = { txt = targetPlr.DisplayName, col = Color3fromRGB(255, 255, 255), bold = true }
	end
	if F.ShowItems then
		local sorted = {}
		for _, t in ipairs(d.tools) do sorted[#sorted + 1] = t end
		table.sort(sorted, function(a, b)
			if invRRank(a.rar) ~= invRRank(b.rar) then return invRRank(a.rar) > invRRank(b.rar) end
			return tostring(a.name) < tostring(b.name)
		end)
		local n = 0
		for _, t in ipairs(sorted) do
			if n >= F.MaxItems then break end
			if invRRank(t.rar) >= F.MinRank then
				n += 1
				local txt = (t.equipped and "* " or "") .. tostring(t.name)
				L[#L + 1] = { txt = txt, col = invRCol(t.rar), img = t.img }
			end
		end
	end
	return L
end

local function getOrCreateInvScreenGui()
	if InvESPState.ScreenGui and InvESPState.ScreenGui.Parent then
		return InvESPState.ScreenGui
	end
	local parentTarget = nil
	pcall(function()
		local testF = Instance.new("Folder")
		testF.Name = "MonkeyInvTest"
		testF.Parent = CoreGui
		testF:Destroy()
		parentTarget = CoreGui
	end)
	parentTarget = parentTarget or pgui
	if not parentTarget then return nil end
	local sg = Instance.new("ScreenGui")
	sg.Name = "Monkey_INV_LeftOverlay"
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = true
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sg.Parent = parentTarget
	InvESPState.ScreenGui = sg
	return sg
end

local function drawLeftInvCard(entry, cam)
	local F = InvESPState.F
	local targetPlr, part = entry.plr, entry.part
	local sg = getOrCreateInvScreenGui()
	if not sg then return end

	local card = InvESPState.Guis[targetPlr]
	if not card or not card.Parent then
		card = Instance.new("Frame")
		card.Name = "InvCard_" .. targetPlr.Name
		card.BackgroundColor3 = Color3fromRGB(0, 0, 0)
		card.BackgroundTransparency = F.Bg and F.BgTransparency or 1
		card.BorderSizePixel = 0
		card.Parent = sg

		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 3)
		local stroke = Instance.new("UIStroke", card)
		stroke.Color = Color3fromRGB(190, 20, 35)
		stroke.Thickness = 0.7
		stroke.Transparency = F.Bg and 0.45 or 1

		InvESPState.Guis[targetPlr] = card
	end

	local rh = F.TextSize + 2
	local sig = tostring(InvESPState.Ver) .. "|" .. entry.d.sig
	if InvESPState.LastSig[targetPlr] ~= sig then
		InvESPState.LastSig[targetPlr] = sig
		for _, c in ipairs(card:GetChildren()) do
			if not c:IsA("UICorner") and not c:IsA("UIStroke") then
				pcall(function() c:Destroy() end)
			end
		end

		for i, ln in ipairs(entry.lines) do
			local y = (i - 1) * rh + 1
			local off = 0
			if F.ShowIcon and ln.img then
				local iconSize = math.max(7, rh - 2)
				local im = Instance.new("ImageLabel")
				im.BackgroundTransparency = 1
				im.Image = ln.img
				im.Size = UDim2.new(0, iconSize, 0, iconSize)
				im.Position = UDim2.new(0, 3, 0, y + mathfloor((rh - iconSize) * 0.5))
				im.ScaleType = Enum.ScaleType.Fit
				im.Parent = card
				off = iconSize + 3
			end
			local tx = Instance.new("TextLabel")
			tx.BackgroundTransparency = 1
			tx.Text = ln.txt
			tx.TextColor3 = ln.col
			tx.TextSize = F.TextSize
			tx.Font = ln.bold and Enum.Font.GothamBold or Enum.Font.Gotham
			tx.TextStrokeTransparency = 0.35
			tx.TextXAlignment = Enum.TextXAlignment.Left
			tx.TextTruncate = Enum.TextTruncate.AtEnd
			tx.Size = UDim2.new(1, -off - 4, 0, rh)
			tx.Position = UDim2.new(0, off + 3, 0, y)
			tx.Parent = card
		end
	end

	local rootPos = part.Position
	local screenPos, onScreen = cam:WorldToViewportPoint(rootPos)
	if not onScreen or screenPos.Z <= 0 then
		card.Visible = false
		return
	end

	local topY = cam:WorldToViewportPoint(rootPos + Vector3new(0, 2.5, 0)).Y
	local botY = cam:WorldToViewportPoint(rootPos - Vector3new(0, 2.8, 0)).Y
	local charHeightPx = mathclamp(math.abs(botY - topY), 18, 220)
	local charHalfWidthPx = mathclamp(charHeightPx * 0.42, 12, 75)

	local boxW = F.Width
	local boxH = math.max(#entry.lines, 1) * rh + 2
	local leftX = mathfloor(screenPos.X - charHalfWidthPx - boxW - 18)
	local topCardY = mathfloor(topY + (entry.kickPx or 0))

	local vp = cam.ViewportSize
	leftX = mathclamp(leftX, 4, math.max(4, vp.X - boxW - 4))
	topCardY = mathclamp(topCardY, 4, math.max(4, vp.Y - boxH - 4))

	card.Visible = true
	card.Size = UDim2.fromOffset(boxW, boxH)
	card.Position = UDim2.fromOffset(leftX, topCardY)
	card.BackgroundTransparency = F.Bg and F.BgTransparency or 1
	local st = card:FindFirstChildOfClass("UIStroke")
	if st then st.Transparency = F.Bg and 0.45 or 1 end
end

local function invPartOf(targetPlr)
	local char = targetPlr.Character
	if not char then return nil end
	return char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("Torso") or char:FindFirstChild("Head")
end

local function tickInventoryESP()
	if not InvESPState.Running then return end
	local cam = getCurrentCamera()
	if not cam then return end

	local F = InvESPState.F
	if not F.Enabled then
		for _, g in pairs(InvESPState.Guis) do pcall(function() g.Visible = false end) end
		return
	end

	local list = {}
	for _, targetPlr in ipairs(plrs:GetPlayers()) do
		local show = (targetPlr ~= plr) or F.ShowSelf
		local part = show and invPartOf(targetPlr) or nil
		if part then
			local pos = part.Position
			local dist = (pos - cam.CFrame.Position).Magnitude
			if dist <= F.MaxDist then
				local sp, onScreen = cam:WorldToViewportPoint(pos)
				if onScreen and sp.Z > 0 then
					local d = collectPlayerInvData(targetPlr)
					local lines = buildInvLines(targetPlr, d)
					if #lines > 0 then
						list[#list + 1] = {
							plr = targetPlr, part = part, pos = pos, dist = dist, d = d,
							lines = lines, panelPx = #lines * (F.TextSize + 2) + 2, kickPx = 0,
						}
					end
				end
			end
		end
	end

	local used, groups = {}, {}
	for i = 1, #list do
		if not used[i] then
			used[i] = true
			local grp = { list[i] }
			for j = i + 1, #list do
				if not used[j] and (list[i].pos - list[j].pos).Magnitude <= F.GroupDist then
					used[j] = true
					grp[#grp + 1] = list[j]
				end
			end
			groups[#groups + 1] = grp
		end
	end

	for _, grp in ipairs(groups) do
		local maxPx = 0
		for _, e in ipairs(grp) do
			e.kickPx = 0
			if e.panelPx > maxPx then maxPx = e.panelPx end
		end
		if F.Stack and #grp > 1 then
			table.sort(grp, function(a, b) return string.lower(a.plr.Name) < string.lower(b.plr.Name) end)
			local gapPx = maxPx + F.StackPad
			for idx, e in ipairs(grp) do
				if F.StackDir == "ลง" then
					e.kickPx = (idx - 1) * gapPx
				else
					e.kickPx = -(idx - 1) * gapPx
				end
			end
		end
	end

	local alive = {}
	for _, e in ipairs(list) do
		pcall(drawLeftInvCard, e, cam)
		alive[e.plr] = true
	end

	for targetPlr, g in pairs(InvESPState.Guis) do
		if not targetPlr.Parent then
			pcall(function() g:Destroy() end)
			InvESPState.Guis[targetPlr] = nil
			InvESPState.LastSig[targetPlr] = nil
		elseif not alive[targetPlr] then
			pcall(function() g.Visible = false end)
		end
	end
end

Env.InvESP_Loop = rs.RenderStepped:Connect(function()
	pcall(tickInventoryESP)
end)

local function isMatchingWatchedName(targetPlr)
	local query = tostring(TargetWatchConfig.TargetName or ""):lower():gsub("^%s*(.-)%s*$", "%1")
	if query == "" or not targetPlr or targetPlr == plr then return false end
	local uname = tostring(targetPlr.Name or ""):lower()
	local dname = tostring(targetPlr.DisplayName or ""):lower()
	return uname:find(query, 1, true) ~= nil or dname:find(query, 1, true) ~= nil
end

local function triggerSelfKill()
	if not TargetWatchConfig.SelfKillOnMatch then return end
	local now = os.clock()
	if (now - Env.lastSelfKillTime) < TargetWatchConfig.KillCooldown then return end
	Env.lastSelfKillTime = now
	local char = plr and plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		pcall(function()
			hum.Health = 0
			hum:ChangeState(Enum.HumanoidStateType.Dead)
		end)
	end
end

local function findWatchedPlayerInView(maxDist, fovRadius)
	local query = tostring(TargetWatchConfig.TargetName or ""):lower():gsub("^%s*(.-)%s*$", "%1")
	if query == "" then return nil end
	local cam = getCurrentCamera()
	if not cam then return nil end
	local viewport = cam.ViewportSize
	local center = Vector2new(viewport.X * 0.5, viewport.Y * 0.5)
	local camPos = cam.CFrame.Position
	local limitDist = maxDist or (Config.Silent.MaxDistance or 350)
	local limitFov = fovRadius or (Config.Silent.FOV or 130)

	for _, targetPlr in ipairs(plrs:GetPlayers()) do
		if isMatchingWatchedName(targetPlr) then
			local char = targetPlr.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
			if char and hum and hum.Health > 0 and root then
				local dist3d = (root.Position - camPos).Magnitude
				if dist3d <= limitDist then
					local screen, onScreen = cam:WorldToViewportPoint(root.Position)
					if onScreen and screen.Z > 0 then
						local dist2d = (Vector2new(screen.X, screen.Y) - center).Magnitude
						if dist2d <= limitFov then return targetPlr end
					end
				end
			end
		end
	end
	return nil
end

local function evaluateWatchedTarget(matchedPlayer)
	if not LockedTargetWatch.Enabled or not matchedPlayer then return false end
	if isMatchingWatchedName(matchedPlayer) then
		triggerSelfKill()
		return true
	end
	return false
end

local function applyHideName(character)
	if not character then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		pcall(function()
			humanoid.DisplayDistanceType = Config.HIDE_NAME
				and Enum.HumanoidDisplayDistanceType.None
				or Enum.HumanoidDisplayDistanceType.Viewer
		end)
	end
	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("BillboardGui") and not descendant.Name:match("^Monkey_INV_") then
			pcall(function() descendant.Enabled = not Config.HIDE_NAME end)
		end
	end
end

local function bindDisplayTypeGuard(char)
	if Env.displayTypeConn then
		pcall(function() Env.displayTypeConn:Disconnect() end)
		Env.displayTypeConn = nil
	end
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	Env.displayTypeConn = humanoid:GetPropertyChangedSignal("DisplayDistanceType"):Connect(function()
		if Config.HIDE_NAME and humanoid.DisplayDistanceType ~= Enum.HumanoidDisplayDistanceType.None then
			pcall(function() humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end)
		end
	end)
end

-- // VEHICLE MODULE //
local function getVehicleMoveDirection()
	local moveX, moveZ = 0, 0
	if not UserInputService:GetFocusedTextBox() then
		if UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up) then moveZ -= 1 end
		if UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down) then moveZ += 1 end
		if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then moveX -= 1 end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then moveX += 1 end
	end
	if moveX == 0 and moveZ == 0 and Env.controlModule then
		local ok, vec = pcall(function() return Env.controlModule:GetMoveVector() end)
		if ok and typeof(vec) == "Vector3" then moveX = vec.X; moveZ = vec.Z end
	end
	if math.abs(moveX) < 0.01 and math.abs(moveZ) < 0.01 then return Vector3.zero end
	local cam = getCurrentCamera()
	if not cam then return Vector3new(moveX, 0, moveZ).Unit end
	local look = Vector3new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
	local right = Vector3new(cam.CFrame.RightVector.X, 0, cam.CFrame.RightVector.Z)
	look = (look.Magnitude > 0.001) and look.Unit or Vector3new(0, 0, -1)
	right = (right.Magnitude > 0.001) and right.Unit or Vector3new(1, 0, 0)
	local worldDir = (right * moveX) + (look * -moveZ)
	return (worldDir.Magnitude > 0.001) and worldDir.Unit or Vector3.zero
end

local function getVehicleVerticalInput()
	local vert = 0
	if not UserInputService:GetFocusedTextBox() then
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsKeyDown(Enum.KeyCode.E) then vert += 1 end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.C) or UserInputService:IsKeyDown(Enum.KeyCode.Q) then vert -= 1 end
	end
	return mathclamp(vert, -1, 1)
end

local function setCarCollide(modelList, disable)
	if disable then
		for _, model in ipairs(modelList) do
			if model then
				for _, part in ipairs(model:GetDescendants()) do
					if part:IsA("BasePart") and Env.savedCarCollide[part] == nil then
						Env.savedCarCollide[part] = part.CanCollide
						pcall(function() part.CanCollide = false end)
					end
				end
			end
		end
	else
		for part, orig in pairs(Env.savedCarCollide) do
			if part and part.Parent then pcall(function() part.CanCollide = orig end) end
		end
		table.clear(Env.savedCarCollide)
	end
end

local function findCarGroundY(originPos, ignoreInstances)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignoreInstances or {}
	local ok, result = pcall(function()
		return workspace:Raycast(originPos + Vector3new(0, 2, 0), Vector3new(0, -250, 0), params)
	end)
	return (ok and result) and (result.Position.Y + 3.0) or originPos.Y
end

local function getCurrentVehicle(character)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if seat and seat:IsA("BasePart") then
		local model = seat:FindFirstAncestorOfClass("Model")
		if model and model ~= workspace then return model, seat end
		return seat, seat
	end
	return nil, nil
end

local function sitInNearestVehicle()
	local character = plr and plr.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if not (character and humanoid and rootPart) then return false end
	if humanoid.SeatPart then
		pcall(function() humanoid.Sit = false end)
		task.wait(0.05)
	end
	local bestSeat, bestDist = nil, math.huge
	local fallbackSeat, fallbackDist = nil, math.huge
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("VehicleSeat") and not obj.Disabled and obj.Occupant == nil then
			local dist = (obj.Position - rootPart.Position).Magnitude
			if dist < bestDist then bestDist = dist; bestSeat = obj end
		elseif obj:IsA("Seat") and not obj.Disabled and obj.Occupant == nil then
			local parentModel = obj:FindFirstAncestorOfClass("Model")
			if parentModel and parentModel ~= workspace and not plrs:GetPlayerFromCharacter(parentModel) then
				local lowerName = string.lower(obj.Name .. " " .. parentModel.Name)
				if string.find(lowerName, "drive") or string.find(lowerName, "car") or string.find(lowerName, "veh") or string.find(lowerName, "seat") then
					local dist = (obj.Position - rootPart.Position).Magnitude
					if dist < fallbackDist then fallbackDist = dist; fallbackSeat = obj end
				end
			end
		end
	end
	local targetSeat = bestSeat or fallbackSeat
	if targetSeat then
		pcall(function()
			targetSeat.Disabled = false
			targetSeat.CanTouch = true
			rootPart.CFrame = targetSeat.CFrame + Vector3new(0, 1.5, 0)
			rootPart.AssemblyLinearVelocity = Vector3.zero
			targetSeat:Sit(humanoid)
		end)
		local vehModel = targetSeat:FindFirstAncestorOfClass("Model")
		if vehModel and vehModel ~= workspace then Env.lastVehicleModel = vehModel end
		return true
	end
	return false
end

local function isStandingOnVehicle(rootPart, vehicleModel)
	if not (rootPart and vehicleModel) then return false end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { vehicleModel }
	local ok, hit = pcall(function() return workspace:Raycast(rootPart.Position, Vector3new(0, -6.5, 0), params) end)
	return ok and hit ~= nil
end

local function getVehicleAnchor(vehicleModel, seat)
	if not vehicleModel then return nil end
	if vehicleModel:IsA("BasePart") then return vehicleModel end
	if vehicleModel.PrimaryPart then return vehicleModel.PrimaryPart end
	if seat then return seat end
	for _, obj in ipairs(vehicleModel:GetDescendants()) do
		if obj:IsA("VehicleSeat") then return obj end
	end
	for _, obj in ipairs(vehicleModel:GetDescendants()) do
		if obj:IsA("BasePart") then return obj end
	end
	return nil
end

local function pivotVehicleByDelta(vehicleModel, anchorPart, deltaCF)
	if not (vehicleModel and anchorPart) then return end
	pcall(function()
		if vehicleModel:IsA("BasePart") then
			vehicleModel.CFrame = vehicleModel.CFrame * deltaCF
		elseif vehicleModel.PrimaryPart then
			vehicleModel:PivotTo(vehicleModel:GetPivot() * deltaCF)
		else
			for _, part in ipairs(vehicleModel:GetDescendants()) do
				if part:IsA("BasePart") then
					local offset = anchorPart.CFrame:ToObjectSpace(part.CFrame)
					part.CFrame = (anchorPart.CFrame * deltaCF) * offset
				end
			end
		end
	end)
end

local function getThrottleInput(seat)
	if seat and seat:IsA("VehicleSeat") and math.abs(seat.ThrottleFloat) > 0.05 then return seat.ThrottleFloat end
	local throttle = 0
	if not UserInputService:GetFocusedTextBox() then
		if UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up) then throttle += 1 end
		if UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down) then throttle -= 1 end
	end
	if throttle == 0 and Env.controlModule then
		local ok, vec = pcall(function() return Env.controlModule:GetMoveVector() end)
		if ok and typeof(vec) == "Vector3" and math.abs(vec.Z) > 0.05 then throttle = -vec.Z end
	end
	return mathclamp(throttle, -1, 1)
end

local function restoreSeatStats()
	for seat, stats in pairs(Env.originalSeatStats) do
		if seat and seat.Parent then
			pcall(function()
				seat.MaxSpeed = stats.MaxSpeed
				seat.Torque = stats.Torque
			end)
		end
	end
	table.clear(Env.originalSeatStats)
end

local function clearAntiGravity()
	if Env.antiGravHolder then
		pcall(function() Env.antiGravHolder:Destroy() end)
		Env.antiGravHolder = nil
	end
	Env.antiGravTargetModel = nil
end

local function updateAntiGravity(vehicleModel, anchorPart, enable)
	if not enable or not (vehicleModel and anchorPart) then
		clearAntiGravity()
		return
	end
	if Env.antiGravTargetModel ~= vehicleModel or not Env.antiGravHolder or not Env.antiGravHolder.Parent then
		clearAntiGravity()
		Env.antiGravTargetModel = vehicleModel
		local ok, att = pcall(function()
			local a = Instance.new("Attachment")
			a.Name = "SkyHoverAttachment"
			a.Parent = anchorPart
			local vf = Instance.new("VectorForce")
			vf.Name = "SkyAntiGravity"
			vf.Attachment0 = a
			vf.RelativeTo = Enum.ActuatorRelativeTo.World
			vf.ApplyAtCenterOfMass = true
			vf.Parent = a
			return a
		end)
		if ok and att then Env.antiGravHolder = att end
	end
	local totalMass = 0
	if vehicleModel:IsA("BasePart") then
		totalMass = vehicleModel:GetMass()
	else
		for _, part in ipairs(vehicleModel:GetDescendants()) do
			if part:IsA("BasePart") and not part.Massless then totalMass += part:GetMass() end
		end
	end
	local vf = Env.antiGravHolder and Env.antiGravHolder:FindFirstChildOfClass("VectorForce")
	if vf then
		pcall(function() vf.Force = Vector3new(0, totalMass * workspace.Gravity, 0) end)
	end
end

local function stopVehicleLoopIfIdle()
	local anyCarActive = Env.carBurrow or Env.carSky or Env.carHover or Env.carNoclip or Env.carReturning or Env.carPowerEnabled
	if not anyCarActive then
		clearAntiGravity()
		if Env.vehiclePreSimConn then
			pcall(function() Env.vehiclePreSimConn:Disconnect() end)
			Env.vehiclePreSimConn = nil
		end
	end
end

local function ensureVehicleLoop()
	if Env.vehiclePreSimConn then return end
	Env.vehiclePreSimConn = rs.PreSimulation:Connect(function(dt)
		dt = math.min(dt, 0.05)
		local character = plr and plr.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")
		if not (character and humanoid and rootPart) then return end

		local satVehicle, seat = getCurrentVehicle(character)
		if satVehicle then Env.lastVehicleModel = satVehicle end

		local vehicleModel = satVehicle or ((Env.carSky or Env.carHover or Env.carReturning) and Env.lastVehicleModel or nil)
		if vehicleModel and not vehicleModel.Parent then
			vehicleModel = nil
			Env.lastVehicleModel = nil
		end
		local carAnchor = getVehicleAnchor(vehicleModel, seat)

		local anyCarActive = Env.carBurrow or Env.carSky or Env.carHover or Env.carNoclip or Env.carReturning or Env.carPowerEnabled
		if not anyCarActive then
			stopVehicleLoopIfIdle()
			return
		end

		if vehicleModel and carAnchor then
			local dir = getVehicleMoveDirection()
			local vertInput = getVehicleVerticalInput()
			local isFloating = Env.carBurrow or Env.carSky or Env.carHover or Env.carReturning

			updateAntiGravity(vehicleModel, carAnchor, isFloating)

			if Env.carBurrow or Env.carNoclip then
				setCarCollide({ vehicleModel }, true)
			elseif next(Env.savedCarCollide) ~= nil then
				setCarCollide({ vehicleModel }, false)
			end

			if Env.carPowerEnabled and satVehicle then
				if seat and seat:IsA("VehicleSeat") then
					if not Env.originalSeatStats[seat] then
						Env.originalSeatStats[seat] = { MaxSpeed = seat.MaxSpeed, Torque = seat.Torque }
					end
					pcall(function()
						seat.MaxSpeed = Env.originalSeatStats[seat].MaxSpeed * Env.carPowerMult
						seat.Torque = Env.originalSeatStats[seat].Torque * Env.carPowerMult
					end)
				end
				if not (Env.carBurrow or Env.carSky or Env.carHover) then
					local throttle = getThrottleInput(seat)
					if math.abs(throttle) > 0.05 then
						local forwardDir = (seat and seat.CFrame.LookVector) or carAnchor.CFrame.LookVector
						local boostAccel = (Env.carPowerMult - 1.0) * 45 * throttle
						local curVel = carAnchor.AssemblyLinearVelocity
						local maxSpd = 60 * Env.carPowerMult
						local nextVel = curVel + (forwardDir * boostAccel * dt)
						if nextVel.Magnitude <= maxSpd then
							pcall(function() carAnchor.AssemblyLinearVelocity = Vector3new(nextVel.X, curVel.Y, nextVel.Z) end)
						end
					end
				end
			else
				restoreSeatStats()
			end

			if isFloating then
				local effSpeed = Env.carMoveSpeed * (Env.carPowerEnabled and Env.carPowerMult or 1.0)
				local curPos = carAnchor.Position
				local moveStep = satVehicle and (dir * (effSpeed * dt)) or Vector3.zero
				local nextX = curPos.X + moveStep.X
				local nextZ = curPos.Z + moveStep.Z

				if Env.carCurY == nil then Env.carCurY = curPos.Y end

				if Env.carHover then
					Env.carCurY = Env.carCurY + (satVehicle and (vertInput * Env.carHoverAscendSpeed * dt) or 0)
				else
					local goalY = (Env.carBurrow or Env.carSky) and Env.carTargetY or Env.carReturnY
					if goalY == nil then goalY = Env.carCurY end
					if Env.carCurY > goalY then
						Env.carCurY = math.max(goalY, Env.carCurY - (Env.carVerticalSpeed * dt))
					elseif Env.carCurY < goalY then
						Env.carCurY = math.min(goalY, Env.carCurY + (Env.carVerticalSpeed * dt))
					end
				end

				local oldCF = carAnchor.CFrame
				local flatLook = Vector3new(oldCF.LookVector.X, 0, oldCF.LookVector.Z)
				if flatLook.Magnitude < 0.001 then flatLook = Vector3new(0, 0, -1) end
				local newPos = Vector3new(nextX, Env.carCurY, nextZ)
				local newCF = CFrame.lookAt(newPos, newPos + flatLook.Unit)
				local deltaCF = oldCF:ToObjectSpace(newCF)
				local worldDeltaPos = newPos - curPos

				pivotVehicleByDelta(vehicleModel, carAnchor, deltaCF)

				pcall(function()
					if vehicleModel:IsA("BasePart") then
						vehicleModel.AssemblyLinearVelocity = Vector3.zero
						vehicleModel.AssemblyAngularVelocity = Vector3.zero
					else
						for _, part in ipairs(vehicleModel:GetDescendants()) do
							if part:IsA("BasePart") then
								part.AssemblyLinearVelocity = Vector3.zero
								part.AssemblyAngularVelocity = Vector3.zero
							end
						end
					end
					if satVehicle then
						rootPart.AssemblyLinearVelocity = Vector3.zero
						rootPart.AssemblyAngularVelocity = Vector3.zero
					elseif isStandingOnVehicle(rootPart, vehicleModel) then
						rootPart.CFrame = rootPart.CFrame + worldDeltaPos
						local curPlrVel = rootPart.AssemblyLinearVelocity
						if curPlrVel.Y < 0 then
							rootPart.AssemblyLinearVelocity = Vector3new(curPlrVel.X, 0, curPlrVel.Z)
						end
					end
				end)

				if Env.carReturning and math.abs(Env.carCurY - (Env.carReturnY or Env.carCurY)) < 0.05 then
					Env.carReturning = false
					Env.carCurY = nil
					Env.carReturnY = nil
					clearAntiGravity()
					if not Env.carNoclip then setCarCollide({ vehicleModel }, false) end
				end
			end
		else
			clearAntiGravity()
			restoreSeatStats()
			if Env.carBurrow or Env.carSky or Env.carHover or Env.carNoclip or Env.carReturning then
				Env.carBurrow, Env.carSky, Env.carHover, Env.carNoclip, Env.carReturning = false, false, false, false, false
				Env.carCurY, Env.carTargetY = nil, nil
				setCarCollide({}, false)
			end
		end
	end)
end

-- // MOVEMENT //
local function restoreNoClipParts()
	for part, oldVal in pairs(Env.savedPartCanCollide) do
		if part and part.Parent and part:IsA("BasePart") then
			pcall(function() part.CanCollide = oldVal end)
		end
	end
	table.clear(Env.savedPartCanCollide)
end

local function applyNoClipStep(forceNewDepthAnchor)
	local char = plr and plr.Character
	if not char then return end
	if not Config.Movement.NoClipEnabled then
		Env.stuckUndergroundAnchorCF = nil
		restoreNoClipParts()
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Sit then
		pcall(function()
			hum.Sit = false
			hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		end)
	end
	for _, desc in ipairs(char:GetDescendants()) do
		if desc:IsA("BasePart") then
			if Env.savedPartCanCollide[desc] == nil then Env.savedPartCanCollide[desc] = desc.CanCollide end
			if desc.CanCollide then pcall(function() desc.CanCollide = false end) end
		end
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp and hrp.Parent then
		local depthY = -math.abs(tonumber(Config.Movement.UndergroundDepth) or 35)
		if forceNewDepthAnchor or not Env.stuckUndergroundAnchorCF then
			local basePos = hrp.Position
			Env.stuckUndergroundAnchorCF = CFrame.new(basePos.X, basePos.Y + depthY, basePos.Z) * (hrp.CFrame - hrp.CFrame.Position)
		else
			local curPos = hrp.Position
			local curDepth = curPos.Y - Env.stuckUndergroundAnchorCF.Position.Y
			if math.abs(curDepth) > 4 then
				Env.stuckUndergroundAnchorCF = CFrame.new(curPos.X, Env.stuckUndergroundAnchorCF.Position.Y, curPos.Z) * (hrp.CFrame - hrp.CFrame.Position)
			end
		end
		pcall(function()
			hrp.AssemblyLinearVelocity = Vector3new(0, 0, 0)
			hrp.AssemblyAngularVelocity = Vector3new(0, 0, 0)
			if hrp.Position.Y > (Env.stuckUndergroundAnchorCF.Position.Y + 0.5) then
				hrp.CFrame = Env.stuckUndergroundAnchorCF
			end
		end)
	end
end

Env.noclipSteppedConn = rs.Stepped:Connect(function()
	if Config.Movement.NoClipEnabled then applyNoClipStep(false) end
end)

local function setNoClipState(enabled)
	local nextVal = enabled and true or false
	local turningOn = (not Config.Movement.NoClipEnabled) and nextVal
	Config.Movement.NoClipEnabled = nextVal
	Saved.Movement.NoClipEnabled = nextVal
	if not nextVal then
		Env.stuckUndergroundAnchorCF = nil
		restoreNoClipParts()
	else
		applyNoClipStep(turningOn)
	end
	if type(Env.updateMobileNoClipVisual) == "function" then Env.updateMobileNoClipVisual() end
	saveConfigToFile()
end

local function clearDeathHold()
	if Env.deathHoldConn then
		pcall(function() Env.deathHoldConn:Disconnect() end)
		Env.deathHoldConn = nil
	end
end

local function forcePartsNonCollide(char)
	for _, desc in ipairs(char:GetDescendants()) do
		if desc:IsA("BasePart") then
			pcall(function()
				desc.CanCollide = false
				desc.AssemblyLinearVelocity = Vector3new(0, 0, 0)
				desc.AssemblyAngularVelocity = Vector3new(0, 0, 0)
			end)
		end
	end
end

local function moveDeadCharacterToSafeSpot(char, hum)
	local mode = Config.Movement.DeathPosMode
	if not mode or mode == "Off" or not char then return end
	local hrp = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChildWhichIsA("BasePart")
	if not hrp or not hrp.Parent then return end
	local basePos = hrp.Position
	local offsetY = (mode == "Underground") and -math.abs(tonumber(Config.Movement.UndergroundDepth) or 35)
		or (mode == "Sky") and math.abs(tonumber(Config.Movement.SkyHeight) or 140)
		or 0
	if offsetY == 0 then return end
	local targetCF = CFrame.new(basePos.X, basePos.Y + offsetY, basePos.Z) * (hrp.CFrame - hrp.CFrame.Position)
	clearDeathHold()
	pcall(function()
		if hum then hum:ChangeState(Enum.HumanoidStateType.Physics) end
		forcePartsNonCollide(char)
		hrp.CFrame = targetCF
		hrp.Anchored = true
	end)
	Env.deathHoldConn = rs.Heartbeat:Connect(function()
		if Config.Movement.DeathPosMode == "Off" or not char or not char.Parent or plr.Character ~= char or not hrp or not hrp.Parent then
			pcall(function() if hrp and hrp.Parent then hrp.Anchored = false end end)
			clearDeathHold()
			return
		end
		pcall(function()
			forcePartsNonCollide(char)
			hrp.Anchored = false
			hrp.CFrame = targetCF
			hrp.Anchored = true
		end)
	end)
end

local function bindDeathWatcher(char)
	if Env.deathConn then pcall(function() Env.deathConn:Disconnect() end); Env.deathConn = nil end
	if Env.healthDeathConn then pcall(function() Env.healthDeathConn:Disconnect() end); Env.healthDeathConn = nil end
	clearDeathHold()
	Env.deathTriggeredForChar = false
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local function onDied()
		if Env.deathTriggeredForChar then return end
		Env.deathTriggeredForChar = true
		moveDeadCharacterToSafeSpot(char, hum)
	end
	if hum.Health <= 0 then onDied(); return end
	Env.deathConn = hum.Died:Connect(onDied)
	Env.healthDeathConn = hum:GetPropertyChangedSignal("Health"):Connect(function()
		if hum.Health <= 0 then onDied() end
	end)
end

local function applyWalkSpeedToHumanoid(hum)
	if not hum or not hum.Parent then return end
	local targetSpeed = Config.Movement.SpeedEnabled
		and mathclamp(Config.Movement.WalkSpeed, 16, 35)
		or Env.defaultWalkSpeed
	if hum.WalkSpeed ~= targetSpeed then
		pcall(function() hum.WalkSpeed = targetSpeed end)
	end
end

local function bindSpeedGuard(char)
	if Env.speedPropConn then pcall(function() Env.speedPropConn:Disconnect() end); Env.speedPropConn = nil end
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	if not Config.Movement.SpeedEnabled and hum.WalkSpeed > 0 then Env.defaultWalkSpeed = hum.WalkSpeed end
	applyWalkSpeedToHumanoid(hum)
	Env.speedPropConn = hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
		if Config.Movement.SpeedEnabled then applyWalkSpeedToHumanoid(hum) end
	end)
end

local function setSpeedHackState(enabled, speedValue)
	if speedValue ~= nil then
		Config.Movement.WalkSpeed = mathclamp(tonumber(speedValue) or 24, 16, 35)
		Saved.Movement.WalkSpeed = Config.Movement.WalkSpeed
	end
	Config.Movement.SpeedEnabled = enabled and true or false
	Saved.Movement.SpeedEnabled = Config.Movement.SpeedEnabled
	if plr and plr.Character then
		local hum = plr.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			bindSpeedGuard(plr.Character)
			applyWalkSpeedToHumanoid(hum)
		end
	end
	saveConfigToFile()
end

local function setupCharacter(char)
	if Env.selfCharConn then pcall(function() Env.selfCharConn:Disconnect() end); Env.selfCharConn = nil end
	if Env.displayTypeConn then pcall(function() Env.displayTypeConn:Disconnect() end); Env.displayTypeConn = nil end
	clearDeathHold()
	Env.stuckUndergroundAnchorCF = nil
	table.clear(Env.savedPartCanCollide)
	Env.carCurY, Env.carTargetY, Env.carReturnY, Env.carReturning = nil, nil, nil, false
	restoreSeatStats()
	if not char then return end

	applyHideName(char)
	bindDisplayTypeGuard(char)
	bindSpeedGuard(char)
	bindDeathWatcher(char)
	if Config.Movement.NoClipEnabled then applyNoClipStep(true) end

	char.ChildAdded:Connect(function(child)
		if child:IsA("Humanoid") then
			applyHideName(char)
			bindDisplayTypeGuard(char)
			bindSpeedGuard(char)
			bindDeathWatcher(char)
		elseif Config.Movement.NoClipEnabled and child:IsA("BasePart") then
			if Env.savedPartCanCollide[child] == nil then Env.savedPartCanCollide[child] = child.CanCollide end
			pcall(function() child.CanCollide = false end)
		end
	end)

	Env.selfCharConn = char.DescendantAdded:Connect(function(descendant)
		if Config.HIDE_NAME and descendant:IsA("BillboardGui") and not descendant.Name:match("^Monkey_INV_") then
			pcall(function() descendant.Enabled = false end)
		elseif Config.Movement.NoClipEnabled and descendant:IsA("BasePart") then
			if Env.savedPartCanCollide[descendant] == nil then Env.savedPartCanCollide[descendant] = descendant.CanCollide end
			pcall(function() descendant.CanCollide = false end)
		end
	end)
end

local function setHideMyName(enabled)
	Config.HIDE_NAME = enabled and true or false
	Saved.ESP.HideMyName = Config.HIDE_NAME
	if plr and plr.Character then
		applyHideName(plr.Character)
		bindDisplayTypeGuard(plr.Character)
	end
	saveConfigToFile()
end

Env.localCharAddedConn = plr.CharacterAdded:Connect(function(char) setupCharacter(char) end)
if plr.Character then setupCharacter(plr.Character) end

local function getGuiParentTarget()
	local ok, res = pcall(function() return CoreGui end)
	if ok and res then
		local testOk = pcall(function()
			local f = Instance.new("Folder")
			f.Name = "MonkeyTest"
			f.Parent = CoreGui
			f:Destroy()
		end)
		if testOk then return CoreGui end
	end
	return plr and plr:FindFirstChildOfClass("PlayerGui")
end

Env.updateMobileNoClipVisual = function()
	if not Env.mobileGui then return end
	Env.mobileGui.Enabled = Config.Movement.ShowMobileNoClipBtn and true or false
	if Env.mobileNoClipBtn then
		if Config.Movement.NoClipEnabled then
			Env.mobileNoClipBtn.Text = "ดำค้าง: ON [G]"
			Env.mobileNoClipBtn.BackgroundColor3 = Color3fromRGB(185, 28, 28)
			Env.mobileNoClipBtn.TextColor3 = Color3fromRGB(255, 255, 255)
		else
			Env.mobileNoClipBtn.Text = "ดำค้าง: OFF [G]"
			Env.mobileNoClipBtn.BackgroundColor3 = Color3fromRGB(24, 24, 28)
			Env.mobileNoClipBtn.TextColor3 = Color3fromRGB(225, 225, 230)
		end
	end
end

local function createMobileNoClipButton()
	if Env.mobileGui then pcall(function() Env.mobileGui:Destroy() end); Env.mobileGui = nil; Env.mobileNoClipBtn = nil end
	local parentTarget = getGuiParentTarget()
	if not parentTarget then return end

	local sg = Instance.new("ScreenGui")
	sg.Name = "MonkeyMobileNoClipGui"
	sg.ResetOnSpawn = false
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sg.Enabled = Config.Movement.ShowMobileNoClipBtn and true or false
	sg.Parent = parentTarget

	local btn = Instance.new("TextButton")
	btn.Name = "MobileNoClipButton"
	btn.Size = UDim2.fromOffset(118, 44)
	btn.Position = UDim2.new(0.80, 0, 0.55, 0)
	btn.BackgroundColor3 = Color3fromRGB(24, 24, 28)
	btn.TextColor3 = Color3fromRGB(225, 225, 230)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 13
	btn.Text = "ดำค้าง: OFF [G]"
	btn.AutoButtonColor = false
	btn.Active = true
	btn.Parent = sg

	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)
	local stroke = Instance.new("UIStroke", btn)
	stroke.Color = Color3fromRGB(220, 45, 45)
	stroke.Thickness = 1.5

	local dragging, dragMoved = false, false
	local dragStart, startPos = Vector2new(0, 0), btn.Position

	btn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true; dragMoved = false
			dragStart = Vector2new(input.Position.X, input.Position.Y)
			startPos = btn.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
			local delta = Vector2new(input.Position.X, input.Position.Y) - dragStart
			if delta.Magnitude > 6 then dragMoved = true end
			if dragMoved then
				btn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
			dragging = false
		end
	end)
	btn.MouseButton1Click:Connect(function()
		if dragMoved then dragMoved = false; return end
		local nextState = not Config.Movement.NoClipEnabled
		setNoClipState(nextState)
		if Env.NoClipToggle and type(Env.NoClipToggle.Set) == "function" then
			pcall(function() Env.NoClipToggle.Set(nextState) end)
		end
	end)

	Env.mobileGui = sg
	Env.mobileNoClipBtn = btn
	Env.updateMobileNoClipVisual()
end

task.defer(createMobileNoClipButton)

-- // COMBAT EXTRAS //
local function isSameTeam(targetPlr)
	if not targetPlr then return false end
	if plr.Team and targetPlr.Team then return plr.Team == targetPlr.Team end
	return plr.TeamColor == targetPlr.TeamColor
end

local function tryFireMeleeOrWeaponAt(targetChar, targetPart)
	local char = plr and plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not char or not root or not targetPart then return end
	local tool = char:FindFirstChildOfClass("Tool")
	if tool then
		pcall(function() if tool.Activate then tool:Activate() end end)
		for _, desc in ipairs(tool:GetDescendants()) do
			if desc:IsA("RemoteEvent") then
				local n = desc.Name:lower()
				if n:find("hit") or n:find("dmg") or n:find("damage") or n:find("attack") or n:find("swing") or n:find("slash") then
					pcall(function() desc:FireServer(targetPart, targetPart.Position) end)
					pcall(function() desc:FireServer(targetChar) end)
				end
			end
		end
	end
	for _, rem in ipairs(ReplicatedStorage:GetDescendants()) do
		if rem:IsA("RemoteEvent") then
			local n = rem.Name:lower()
			if n:find("killaura") or n:find("melee") or n:find("attackhit") or n:find("takedamage") then
				pcall(function() rem:FireServer(targetChar, targetPart.Position) end)
			end
		end
	end
end

local function isPlayerIgnored(targetPlr)
	return targetPlr and Config.Silent.IgnoredUsers[tostring(targetPlr.UserId)] == true
end

local function setPlayerIgnored(targetPlr, ignored)
	if not targetPlr then return end
	Config.Silent.IgnoredUsers[tostring(targetPlr.UserId)] = ignored and true or nil
	Saved.Silent.IgnoredUsers = Config.Silent.IgnoredUsers
	saveConfigToFile()
end

local function setAimMode(mode)
	if mode == "Body" or mode == "ตัว" then
		Config.Silent.AimTarget = "Body"
		Config.Silent.Part = "UpperTorso"
		Saved.Silent.AimTarget = "Body"
	else
		Config.Silent.AimTarget = "Head"
		Config.Silent.Part = "Head"
		Saved.Silent.AimTarget = "Head"
	end
	Config.Silent.HitChance = 100
end

Env.CombatExtras_Loop = rs.RenderStepped:Connect(function(dt)
	local char = plr and plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local cam = getCurrentCamera()

	if Config.CombatExtras.NoRecoil and cam then
		if Env.isFiringWeapon and Env.lastRecoilCamCF then
			local ratio = mathclamp((Config.CombatExtras.RecoilReduction or 100) / 100, 0, 1)
			local pitchRise = cam.CFrame.LookVector.Y - Env.lastRecoilCamCF.LookVector.Y
			if pitchRise > 0.002 and pitchRise < 0.25 then
				if type(mousemoverel) == "function" then
					pcall(mousemoverel, 0, mathclamp(pitchRise * 420 * ratio, 0, 18))
				else
					local curCF = cam.CFrame
					local pitch, yaw, roll = curCF:ToEulerAnglesYXZ()
					cam.CFrame = CFrame.new(curCF.Position) * CFrame.fromEulerAnglesYXZ(mathclamp(pitch - (pitchRise * ratio * 0.65), mathrad(-75), mathrad(75)), yaw, roll)
				end
			end
		end
		Env.lastRecoilCamCF = cam.CFrame
	else
		Env.lastRecoilCamCF = nil
	end

	if Config.CombatExtras.AntiAim and hrp and hum and hum.Health > 0 and not hum.Sit then
		if hum.AutoRotate then hum.AutoRotate = false end
		local mode = Config.CombatExtras.AntiAimMode
		local yawDeg = tonumber(Config.CombatExtras.AntiAimYaw) or 180
		local pos = hrp.Position
		local _, curCamYaw, _ = cam and cam.CFrame:ToEulerAnglesYXZ() or 0, 0, 0
		if mode == "Spin" then
			Env.antiAimAngle = (Env.antiAimAngle + (dt * 720)) % 360
			hrp.CFrame = CFrame.new(pos) * CFrameAngles(0, mathrad(Env.antiAimAngle), 0)
		elseif mode == "Random" then
			hrp.CFrame = CFrame.new(pos) * CFrameAngles(0, mathrad(mathrandom(-180, 180)), 0)
		else
			Env.antiAimFlip = not Env.antiAimFlip
			hrp.CFrame = CFrame.new(pos) * CFrameAngles(0, curCamYaw + mathrad(Env.antiAimFlip and yawDeg or -yawDeg), 0)
		end
	elseif hum and not hum.AutoRotate and not Config.CombatExtras.AntiAim then
		pcall(function() hum.AutoRotate = true end)
	end

	if Config.CombatExtras.KillAura and hrp and hum and hum.Health > 0 then
		local now = os.clock()
		local delaySec = mathclamp(Config.CombatExtras.KillAuraDelay or 0.12, 0.03, 2)
		if (now - Env.lastKillAuraTime) >= delaySec then
			local maxRange = Config.CombatExtras.KillAuraRange or 18
			local bestTargetChar, bestTargetPart, bestDist = nil, nil, maxRange
			for _, targetPlr in ipairs(plrs:GetPlayers()) do
				if targetPlr ~= plr and not isPlayerIgnored(targetPlr) then
					if not (Config.CombatExtras.KillAuraTeamCheck and isSameTeam(targetPlr)) then
						local tChar = targetPlr.Character
						local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
						local tPart = tChar and (tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChild("UpperTorso") or tChar:FindFirstChild("Head"))
						if tChar and tHum and tHum.Health > 0 and tPart then
							local dist = (tPart.Position - hrp.Position).Magnitude
							if dist <= bestDist then
								bestDist = dist; bestTargetChar = tChar; bestTargetPart = tPart
							end
						end
					end
				end
			end
			if bestTargetChar and bestTargetPart then
				Env.lastKillAuraTime = now
				tryFireMeleeOrWeaponAt(bestTargetChar, bestTargetPart)
			end
		end
	end
end)

local function rejoinServer()
	pcall(function()
		if game.JobId and game.JobId ~= "" then
			TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, plr)
		else
			TeleportService:Teleport(game.PlaceId, plr)
		end
	end)
end

local function safeDrawingNew(dtype, props)
	if not Env.DrawingAvailable then return nil end
	local ok, obj = pcall(Drawingnew, dtype)
	if ok and obj then
		for k, v in pairs(props or {}) do pcall(function() obj[k] = v end) end
		return obj
	end
	return nil
end

local fovCircle = safeDrawingNew("Circle", {
	Visible = false, ZIndex = 999, Transparency = 0.7,
	Color = Env.FOV_COLOR_IDLE, Thickness = 1, Filled = false,
})

local targetLine = safeDrawingNew("Line", {
	Visible = false, ZIndex = 1000, Transparency = 0.95,
	Color = Env.AIM_LINE_COLOR, Thickness = 1.8,
})

local esp = {
	players = {}, objects = {}, enabled = Saved.ESP.Enabled, teamcheck = Saved.ESP.TeamCheck,
	fontsize = Saved.ESP.FontSize, font = 2, maxdist = Saved.ESP.MaxDist,
	settings = {
		name = {enabled = Saved.ESP.Name, hideNames = Saved.ESP.HideNames, outline = true, displaynames = Saved.ESP.DisplayNames, color = Color3fromRGB(255, 255, 255)},
		box = {enabled = Saved.ESP.Box, outline = Saved.ESP.BoxOutline, color = Color3fromRGB(255, 255, 255)},
		healthbar = {enabled = Saved.ESP.HealthBar, size = 3, outline = true},
		healthtext = {enabled = Saved.ESP.HealthText, outline = true, color = Color3fromRGB(255, 255, 255)},
		distance = {enabled = Saved.ESP.Distance, outline = true, color = Color3fromRGB(255, 255, 255)},
		weapon = {enabled = Saved.ESP.Weapon, outline = true, color = Color3fromRGB(255, 255, 255)}
	},
	settings_chams = {
		enabled = Saved.ESP.Chams, teamcheck = false, outline = Saved.ESP.ChamsOutline,
		fill_color = Color3fromRGB(255, 255, 255), outline_color = Color3fromRGB(0, 0, 0),
		fill_transparency = 0, outline_transparency = 0,
	}
}

esp.NewDrawing = function(dtype, properties) return safeDrawingNew(dtype, properties) end
esp.NewCham = function(properties)
	local ok, cham = pcall(function()
		local h = Instance.new("Highlight")
		h.Parent = CoreGui
		return h
	end)
	if ok and cham then
		for k, v in next, properties or {} do pcall(function() cham[k] = v end) end
		return cham
	end
end
esp.TeamCheck = function(v)
	if plr.Team and v.Team then return plr.Team ~= v.Team end
	return plr.TeamColor ~= v.TeamColor
end
esp.NewPlayer = function(v)
	esp.players[v] = {
		name = esp.NewDrawing("Text", {Color = Color3fromRGB(255, 255, 255), Outline = true, Center = true, Size = 13, Font = 2}),
		boxOutline = esp.NewDrawing("Square", {Color = Color3fromRGB(0, 0, 0), Thickness = 3}),
		box = esp.NewDrawing("Square", {Color = Color3fromRGB(255, 255, 255), Thickness = 1}),
		healthBarOutline = esp.NewDrawing("Line", {Color = Color3fromRGB(0, 0, 0), Thickness = 3}),
		healthBar = esp.NewDrawing("Line", {Color = Color3fromRGB(255, 255, 255), Thickness = 1}),
		healthText = esp.NewDrawing("Text", {Color = Color3fromRGB(255, 255, 255), Outline = true, Center = true, Size = 13, Font = 2}),
		distance = esp.NewDrawing("Text", {Color = Color3fromRGB(255, 255, 255), Outline = true, Center = true, Size = 13, Font = 2}),
		weapon = esp.NewDrawing("Text", {Color = Color3fromRGB(255, 255, 255), Outline = true, Center = true, Size = 13, Font = 2}),
		cham = esp.NewCham({FillColor = esp.settings_chams.fill_color, OutlineColor = esp.settings_chams.outline_color, FillTransparency = esp.settings_chams.fill_transparency, OutlineTransparency = esp.settings_chams.outline_transparency})
	}
end

for _, v in ipairs(plrs:GetPlayers()) do
	if v ~= plr then esp.NewPlayer(v) end
end
plrs.PlayerAdded:Connect(function(v)
	if v ~= plr and not esp.players[v] then esp.NewPlayer(v) end
end)
plrs.PlayerRemoving:Connect(function(v)
	local entry = esp.players[v]
	if entry then
		for _, obj in pairs(entry) do
			pcall(function()
				if typeof(obj) == "Instance" then obj:Destroy() elseif obj and obj.Remove then obj:Remove() end
			end)
		end
		esp.players[v] = nil
	end
	if InvESPState.Guis[v] then
		pcall(function() InvESPState.Guis[v]:Destroy() end)
		InvESPState.Guis[v] = nil
		InvESPState.LastSig[v] = nil
	end
end)

local function HideAll(v)
	for k, obj in pairs(v) do
		if k == "cham" and obj then obj.Enabled = false
		elseif obj then pcall(function() obj.Visible = false end) end
	end
end

Env.ESP_Loop = rs.RenderStepped:Connect(function()
	if not esp then return end
	local cam = getCurrentCamera()
	if not cam then return end
	local viewport = cam.ViewportSize
	local screenCenter = Vector2new(viewport.X * 0.5, viewport.Y * 0.5)
	local activeTarget = (Config.Silent.Enabled and type(Env.getSilentTarget) == "function") and Env.getSilentTarget() or nil
	local hasLockedTarget = activeTarget and activeTarget.Parent ~= nil

	if fovCircle then
		if Config.Silent.Enabled and Config.Silent.UseFOV and Config.Silent.ShowFOV then
			fovCircle.Visible = true
			fovCircle.Radius = Config.Silent.FOV
			fovCircle.Position = screenCenter
			fovCircle.Color = hasLockedTarget and Env.FOV_COLOR_LOCKED or Env.FOV_COLOR_IDLE
		else
			fovCircle.Visible = false
		end
	end

	if targetLine then
		if Config.Silent.Enabled and Config.Silent.ShowTracerLine and hasLockedTarget then
			local aimPt = (type(Env.getSilentAimPoint) == "function" and Env.getSilentAimPoint(activeTarget)) or activeTarget.Position
			local aimScreenPos, onScreen = cam:WorldToViewportPoint(aimPt)
			if onScreen and aimScreenPos.Z > 0 then
				targetLine.From = screenCenter
				targetLine.To = Vector2new(aimScreenPos.X, aimScreenPos.Y)
				targetLine.Color = Env.AIM_LINE_COLOR
				targetLine.Visible = true
			else
				targetLine.Visible = false
			end
		else
			targetLine.Visible = false
		end
	end

	local myChar = plr.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local maxDist, espOn, teamOn, chamsOn = esp.maxdist, esp.enabled, esp.teamcheck, esp.settings_chams.enabled

	for targetPlr, v in pairs(esp.players) do
		local char = targetPlr.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hrp = char and char:FindFirstChild("HumanoidRootPart")

		if not espOn or not char or not hum or not hrp or hum.Health <= 0 then
			HideAll(v)
		elseif teamOn and not esp.TeamCheck(targetPlr) then
			HideAll(v)
		else
			local dist3d = myRoot and (hrp.Position - myRoot.Position).Magnitude or 0
			if maxDist > 0 and dist3d > maxDist then
				HideAll(v)
			else
				local screenPos, onScreen = cam:WorldToViewportPoint(hrp.Position)
				if not onScreen or screenPos.Z <= 0 then
					HideAll(v)
				else
					local topY = cam:WorldToViewportPoint(hrp.Position + Vector3new(0, 2.6, 0)).Y
					local botY = cam:WorldToViewportPoint(hrp.Position - Vector3new(0, 3, 0)).Y
					local size = math.max((botY - topY) * 0.5, 4)
					local boxW, boxH = mathfloor(size * 1.5), mathfloor(size * 1.9)
					local boxX, boxY = mathfloor(screenPos.X - boxW * 0.5), mathfloor(screenPos.Y - size * 0.8)
					local bottomY = boxY + boxH + 1

					if v.cham then
						if chamsOn then v.cham.Adornee = char; v.cham.Enabled = true
						else v.cham.Enabled = false end
					end

					local sName = esp.settings.name
					if sName.enabled and not sName.hideNames and v.name then
						v.name.Position = Vector2new(boxX + boxW * 0.5, boxY - 16)
						v.name.Outline = sName.outline; v.name.Color = sName.color; v.name.Font = esp.font; v.name.Size = esp.fontsize
						v.name.Text = sName.displaynames and (targetPlr.DisplayName or targetPlr.Name) or targetPlr.Name
						v.name.Visible = true
					elseif v.name then v.name.Visible = false end

					local sDist = esp.settings.distance
					if sDist.enabled and v.distance then
						v.distance.Position = Vector2new(boxX + boxW * 0.5, bottomY)
						v.distance.Outline = sDist.outline; v.distance.Text = "[" .. mathfloor(dist3d) .. "m]"
						v.distance.Color = sDist.color; v.distance.Font = esp.font; v.distance.Size = esp.fontsize
						v.distance.Visible = true
					elseif v.distance then v.distance.Visible = false end

					local sBox = esp.settings.box
					if sBox.enabled and v.box and v.boxOutline then
						v.boxOutline.Size = Vector2new(boxW, boxH); v.boxOutline.Position = Vector2new(boxX, boxY); v.boxOutline.Visible = sBox.outline
						v.box.Size = Vector2new(boxW, boxH); v.box.Position = Vector2new(boxX, boxY); v.box.Color = sBox.color; v.box.Visible = true
					else
						if v.boxOutline then v.boxOutline.Visible = false end
						if v.box then v.box.Visible = false end
					end

					local sHpBar = esp.settings.healthbar
					local hpPct = mathclamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
					if sHpBar.enabled and v.healthBar and v.healthBarOutline then
						local barX, barBot = boxX - 5, boxY + boxH
						v.healthBar.From = Vector2new(barX, barBot); v.healthBar.To = Vector2new(barX, barBot - hpPct * boxH)
						v.healthBar.Color = Color3fromRGB(255 * (1 - hpPct), 255 * hpPct, 0); v.healthBar.Thickness = sHpBar.size; v.healthBar.Visible = true
						v.healthBarOutline.From = Vector2new(barX, barBot + 1); v.healthBarOutline.To = Vector2new(barX, boxY - 1)
						v.healthBarOutline.Thickness = sHpBar.size + 2; v.healthBarOutline.Visible = sHpBar.outline
					else
						if v.healthBarOutline then v.healthBarOutline.Visible = false end
						if v.healthBar then v.healthBar.Visible = false end
					end

					local sHpTxt = esp.settings.healthtext
					if sHpTxt.enabled and v.healthText then
						v.healthText.Text = tostring(mathfloor(hpPct * 100 + 0.5)); v.healthText.Position = Vector2new(boxX - 20, boxY)
						v.healthText.Color = sHpTxt.color; v.healthText.Outline = sHpTxt.outline; v.healthText.Font = esp.font; v.healthText.Size = esp.fontsize; v.healthText.Visible = true
					elseif v.healthText then v.healthText.Visible = false end

					local sWpn = esp.settings.weapon
					if sWpn.enabled and v.weapon then
						local tool = char:FindFirstChildOfClass("Tool")
						v.weapon.Position = Vector2new(boxX + boxW + 3, boxY); v.weapon.Outline = sName.outline
						v.weapon.Color = sName.color; v.weapon.Font = esp.font; v.weapon.Size = esp.fontsize
						v.weapon.Text = tool and tool.Name or "Hands"; v.weapon.Visible = true
					elseif v.weapon then v.weapon.Visible = false end
				end
			end
		end
	end
end)

-- // SILENT AIM //
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function getAimPart(char)
	if not char then return nil end
	if Config.Silent.AimTarget == "Body" then
		return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("LowerTorso")
	end
	return char:FindFirstChild("Head") or char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
end

local function computePredictedPoint(part)
	if not part or not part.Parent then return nil end
	local pos = part.Position
	if not Config.Silent.PredictionEnabled then
		return pos
	end
	local cam = getCurrentCamera()
	local origin = cam and cam.CFrame.Position or pos
	local dist = (pos - origin).Magnitude
	local spd = math.max(tonumber(Config.Silent.BulletSpeed) or 900, 50)
	local travelTime = dist / spd
	local mult = mathclamp(tonumber(Config.Silent.PredictionStrength) or 0.13, 0, 1.0)
	local vel = part.AssemblyLinearVelocity or Vector3.zero
	if vel.Magnitude < 0.25 then
		local char = part:FindFirstAncestorOfClass("Model")
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then vel = hrp.AssemblyLinearVelocity end
	end
	return pos + (vel * (travelTime * mult))
end

Env.getSilentAimPoint = function(target)
	return computePredictedPoint(target)
end

local function silentVisibilityCheck(part, char)
	if not Config.Silent.WallCheck or not part then return true end
	local cam = getCurrentCamera()
	if not cam then return true end
	rayParams.FilterDescendantsInstances = {plr.Character, char}
	local origin = cam.CFrame.Position
	local ok, result = pcall(function() return workspace:Raycast(origin, part.Position - origin, rayParams) end)
	return ok and result == nil
end

local function computeSilentTarget()
	local cam = getCurrentCamera()
	if not Config.Silent.Enabled or not cam then return nil end
	Config.Silent.HitChance = 100
	local closest, best = nil, Config.Silent.UseFOV and Config.Silent.FOV or math.huge
	local closestPlayer = nil
	local viewport = cam.ViewportSize
	local center = Vector2new(viewport.X * 0.5, viewport.Y * 0.5)
	local camPos = cam.CFrame.Position
	local maxDist = Config.Silent.MaxDistance or 350
	local allPlayers = plrs:GetPlayers()

	for i = 1, #allPlayers do
		local targetPlr = allPlayers[i]
		if targetPlr ~= plr and not isPlayerIgnored(targetPlr) then
			local sameTeam = Config.Silent.TeamCheck and targetPlr.Team and plr.Team and targetPlr.Team == plr.Team
			if not sameTeam then
				local char = targetPlr.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if char and hum and hum.Health > 0 then
					local part = getAimPart(char)
					if part and part.Parent then
						local dist3d = (part.Position - camPos).Magnitude
						if dist3d <= maxDist then
							local screen, onScreen = cam:WorldToViewportPoint(part.Position)
							if onScreen and screen.Z > 0 then
								local dist = (Vector2new(screen.X, screen.Y) - center).Magnitude
								if (not Config.Silent.UseFOV or dist <= Config.Silent.FOV) and dist < best then
									if silentVisibilityCheck(part, char) then
										closest = part; closestPlayer = targetPlr; best = dist
									end
								end
							end
						end
					end
				end
			end
		end
	end
	if closestPlayer then evaluateWatchedTarget(closestPlayer) end
	return closest
end

Env.getSilentTarget = function()
	local now = os.clock()
	if (now - Env.lastTargetUpdate) >= Env.TARGET_UPDATE_INTERVAL then
		Env.lastTargetUpdate = now
		local ok, res = pcall(computeSilentTarget)
		Env.cachedTarget = ok and res or nil
		if Env.cachedTarget and Env.cachedTarget.Parent then
			Env.cachedTargetPos = computePredictedPoint(Env.cachedTarget)
		else
			Env.cachedTargetPos = nil
		end
	end
	return (Env.cachedTarget and Env.cachedTarget.Parent) and Env.cachedTarget or nil
end

local function ensureSilentHook()
	if Env.silentHooked then return true end
	if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then return false end
	local ok = pcall(function()
		Env.silentOldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
			if Config.Silent.Enabled then
				local method = getnamecallmethod()
				local cam = getCurrentCamera()
				local target = Env.getSilentTarget()
				if target and target.Parent then
					local targetModel = target:FindFirstAncestorOfClass("Model")
					local targetPlr = targetModel and plrs:GetPlayerFromCharacter(targetModel)
					if targetPlr then evaluateWatchedTarget(targetPlr) end
					local aimPt = computePredictedPoint(target) or target.Position

					if (method == "ViewportPointToRay" or method == "ScreenPointToRay") and cam and self == cam then
						local origin = cam.CFrame.Position
						local direction = aimPt - origin
						if direction.Magnitude > 0.001 then
							return Ray.new(origin, direction.Unit * 1000)
						end
					elseif method == "Raycast" and self == workspace and Config.Silent.SnapRaycast then
						local args = { ... }
						if typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
							local origin = args[1]
							local dir = (aimPt - origin)
							if dir.Magnitude > 0.001 then
								args[2] = dir.Unit * math.max(args[2].Magnitude, dir.Magnitude + 15)
								return Env.silentOldNamecall(self, unpack(args))
							end
						end
					elseif method == "FindPartOnRayWithIgnoreList" and self == workspace and Config.Silent.SnapRaycast then
						local args = { ... }
						if typeof(args[1]) == "Ray" then
							local origin = args[1].Origin
							local dir = (aimPt - origin)
							if dir.Magnitude > 0.001 then
								args[1] = Ray.new(origin, dir.Unit * 1000)
								return Env.silentOldNamecall(self, unpack(args))
							end
						end
					end
				end
			end
			return Env.silentOldNamecall(self, ...)
		end)
	end)
	if not Env.silentIndexHooked and type(getrawmetatable) == "function" and type(newcclosure) == "function" then
		pcall(function()
			local mouse = plr:GetMouse()
			local mt = mouse and getrawmetatable(mouse)
			if mt and mt.__index then
				Env.silentOldIndex = mt.__index
				local oldIdx = mt.__index
				mt.__index = newcclosure(function(self, k)
					if Config.Silent.Enabled and self == mouse then
						local target = Env.getSilentTarget()
						if target and target.Parent then
							local aimPt = computePredictedPoint(target) or target.Position
							if k == "Hit" then
								return CFrame.new(aimPt)
							elseif k == "Target" then
								return target
							end
						end
					end
					return oldIdx(self, k)
				end)
				Env.silentIndexHooked = true
			end
		end)
	end
	if ok then Env.silentHooked = true; return true end
	return false
end

local function setSilentAimState(state)
	Config.Silent.Enabled = state
	Config.Silent.HitChance = 100
	Saved.Silent.Enabled = state
	if state then ensureSilentHook()
	else
		if fovCircle then fovCircle.Visible = false; fovCircle.Color = Env.FOV_COLOR_IDLE end
		if targetLine then targetLine.Visible = false end
	end
	saveConfigToFile()
end

if Config.Silent.Enabled then ensureSilentHook() end

Env.shotBeganConn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		Env.isFiringWeapon = true
		if not gameProcessed then
			local watched = findWatchedPlayerInView(Config.Silent.MaxDistance, Config.Silent.FOV)
			if watched then evaluateWatchedTarget(watched) end
		end
	end
end)
Env.shotEndedConn = UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then Env.isFiringWeapon = false end
end)

-- // CASE SELECTOR //
local CASE_LIST = {
	"Pistol", "Rifle", "Shotgun", "Special", "Basic", "Advance", "Rare", "Superior",
	"Elite", "Legenda", "Omega", "Wraps I", "Wraps II", "Barrel & Underbarrel", "Sights", "Grips & Mags",
}
local CaseConfig = {
	AutoRun = false, SelectedCase = CASE_LIST[1], AutoSkipBtn = true,
	Delay = 0.12, ToggleKey = Hotkeys.AutoRoll, Unloaded = false,
}

local function setCaseStatus(txt) Env.lastCaseStatusText = tostring(txt or "") end

local function isCaseActuallyVisible(guiObj)
	local cur = guiObj
	while cur and cur ~= game do
		if cur:IsA("ScreenGui") and not cur.Enabled then return false
		elseif cur:IsA("GuiObject") and not cur.Visible then return false end
		cur = cur.Parent
	end
	return true
end

local function getTextDeep(obj)
	local parts = {}
	if obj:IsA("TextLabel") or obj:IsA("TextButton") then table.insert(parts, tostring(obj.Text or "")) end
	for _, d in ipairs(obj:GetDescendants()) do
		if d:IsA("TextLabel") or d:IsA("TextButton") then table.insert(parts, tostring(d.Text or "")) end
	end
	return table.concat(parts, " "):lower()
end

local function findClickableByKeyword(keyword)
	local kw = tostring(keyword or ""):lower()
	if kw == "" then return nil end
	for _, desc in ipairs(pgui:GetDescendants()) do
		if (desc:IsA("TextButton") or desc:IsA("ImageButton")) and isCaseActuallyVisible(desc) then
			if (desc.Name:lower() .. " " .. getTextDeep(desc)):find(kw, 1, true) then return desc end
		end
	end
	return nil
end

local function findExactButton(targetWord)
	local tw = tostring(targetWord or ""):lower()
	for _, desc in ipairs(pgui:GetDescendants()) do
		if (desc:IsA("TextButton") or desc:IsA("ImageButton")) and isCaseActuallyVisible(desc) then
			local n = desc.Name:lower()
			local t = ""
			if desc:IsA("TextButton") then t = tostring(desc.Text or ""):lower():gsub("^%s*(.-)%s*$", "%1")
			else
				local lbl = desc:FindFirstChildWhichIsA("TextLabel", true)
				if lbl then t = tostring(lbl.Text or ""):lower():gsub("^%s*(.-)%s*$", "%1") end
			end
			if t == tw or n == tw or n:find(tw, 1, true) then return desc end
		end
	end
	return nil
end

local function clickButtonFast(btn)
	if not btn or not btn.Parent then return false end
	if type(getconnections) == "function" then
		local fired = false
		for _, eventName in ipairs({"MouseButton1Click", "Activated", "MouseButton1Down"}) do
			local ok, conns = pcall(getconnections, btn[eventName])
			if ok and type(conns) == "table" and #conns > 0 then
				for _, conn in ipairs(conns) do
					pcall(function()
						if type(conn.Fire) == "function" then conn:Fire(); fired = true
						elseif type(conn.Function) == "function" then conn.Function(); fired = true end
					end)
				end
			end
		end
		if fired then return true end
	end
	local pos, size = btn.AbsolutePosition, btn.AbsoluteSize
	return pcall(function()
		VirtualInputManager:SendMouseButtonEvent(pos.X + size.X * 0.5, pos.Y + size.Y * 0.5, 0, true, game, 1)
		VirtualInputManager:SendMouseButtonEvent(pos.X + size.X * 0.5, pos.Y + size.Y * 0.5, 0, false, game, 1)
	end)
end

local function toggleCaseRun(state)
	CaseConfig.AutoRun = (state ~= nil) and state or not CaseConfig.AutoRun
	if CaseConfig.AutoRun then
		Env.buyCount, Env.skipCount = 0, 0
		setCaseStatus("กำลังสุ่มกล่อง: " .. tostring(CaseConfig.SelectedCase))
	else
		setCaseStatus(string.format("หยุด | Buy:%d Skip:%d", Env.buyCount, Env.skipCount))
	end
	if Env.CaseAutoRollToggle and type(Env.CaseAutoRollToggle.Set) == "function" then
		pcall(function() Env.CaseAutoRollToggle.Set(CaseConfig.AutoRun) end)
	end
end

Env.caseRollLoop = task.spawn(function()
	while not CaseConfig.Unloaded do
		if CaseConfig.AutoRun then
			pcall(function()
				local skipBtn = CaseConfig.AutoSkipBtn and findExactButton("skip") or nil
				local buyBtn = findExactButton("buy")
				local selectCaseBtn = findClickableByKeyword(CaseConfig.SelectedCase)
				if skipBtn then
					if clickButtonFast(skipBtn) then Env.skipCount += 1 end
					setCaseStatus(string.format("[%s] Skip:%d Buy:%d", CaseConfig.SelectedCase, Env.skipCount, Env.buyCount))
				elseif buyBtn then
					if clickButtonFast(buyBtn) then Env.buyCount += 1 end
					setCaseStatus(string.format("[%s] Buy:%d Skip:%d", CaseConfig.SelectedCase, Env.buyCount, Env.skipCount))
				elseif selectCaseBtn then
					clickButtonFast(selectCaseBtn)
					setCaseStatus(string.format("เลือก [%s] -> รอ Buy", CaseConfig.SelectedCase))
				else
					setCaseStatus(string.format("ไม่พบปุ่ม [%s] ใน UI", CaseConfig.SelectedCase))
				end
			end)
		end
		task.wait(math.max(CaseConfig.Delay, 0.12))
	end
end)

-- // STARHUB UI WINDOW //
local Window = StarHubUI:CreateWindow({
	Title = "MONKEY HUB",
	SubTitle = "NO KEY • ESP / SILENT / CAR / CASE",
	Size = UDim2.new(0, 720, 0, 485),
	ToggleKey = Hotkeys.ToggleUI,
})
Env.Window = Window

Window:AddNavHeader("MODULES", 1)

local HomeTab    = Window:CreateTab({ Title = "หน้าหลัก", IconId = StarHubUI.Icons.Dashboard, BadgeText = "LIVE", LayoutOrder = 2 })
local VisualsTab = Window:CreateTab({ Title = "การมองเห็น", IconId = StarHubUI.Icons.Visuals, LayoutOrder = 3 })
local MoveTab    = Window:CreateTab({ Title = "การเคลื่อนไหว", IconId = StarHubUI.Icons.Zap, LayoutOrder = 4 })
local VehicleTab = Window:CreateTab({ Title = "ระบบรถ", IconId = StarHubUI.Icons.Teleport, LayoutOrder = 5 })
local CombatTab  = Window:CreateTab({ Title = "ระบบต่อสู้", IconId = StarHubUI.Icons.Combat, LayoutOrder = 6 })
local CaseTab    = Window:CreateTab({ Title = "สุ่มของ", IconId = StarHubUI.Icons.Save, LayoutOrder = 7 })

Window:AddNavHeader("PREFERENCES", 8)
local SettingsTab = Window:CreateTab({ Title = "System & Theme", IconId = StarHubUI.Icons.Settings, LayoutOrder = 9 })

Window:CreateDualColumnDashboard(HomeTab)
Window:CreateDualColumnSettings(SettingsTab)

local function setUIVisibility(hidden)
	Env.uiHiddenState = hidden
	if Window and Window.MainWindow then
		Window.MainWindow.Visible = not hidden
	end
end

local function syncToggleUI(toggleObj, state)
	if toggleObj and type(toggleObj.Set) == "function" then
		pcall(function() toggleObj.Set(state) end)
	end
end

Env.hotkeyConn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
	local kc = input.KeyCode
	if kc == Hotkeys.SilentAim then
		local s = not Config.Silent.Enabled; setSilentAimState(s); syncToggleUI(Env.SilentToggle, s)
	elseif kc == Hotkeys.NoClip then
		local s = not Config.Movement.NoClipEnabled; setNoClipState(s); syncToggleUI(Env.NoClipToggle, s)
	elseif kc == Hotkeys.SpeedHack then
		local s = not Config.Movement.SpeedEnabled; setSpeedHackState(s, Config.Movement.WalkSpeed); syncToggleUI(Env.SpeedToggle, s)
	elseif kc == Hotkeys.AntiAim then
		local s = not Config.CombatExtras.AntiAim; Config.CombatExtras.AntiAim = s; Saved.CombatExtras.AntiAim = s; syncToggleUI(Env.AntiAimToggle, s); saveConfigToFile()
	elseif kc == Hotkeys.KillAura then
		local s = not Config.CombatExtras.KillAura; Config.CombatExtras.KillAura = s; Saved.CombatExtras.KillAura = s; syncToggleUI(Env.KillAuraToggle, s); saveConfigToFile()
	elseif kc == Hotkeys.NoRecoil then
		local s = not Config.CombatExtras.NoRecoil; Config.CombatExtras.NoRecoil = s; Saved.CombatExtras.NoRecoil = s; syncToggleUI(Env.NoRecoilToggle, s); saveConfigToFile()
	elseif kc == CaseConfig.ToggleKey then
		toggleCaseRun()
	elseif kc == Hotkeys.ToggleUI then
		setUIVisibility(not Env.uiHiddenState)
	end
end)

local function fullUnloadScript()
	Config.HIDE_NAME = false
	Config.Movement.SpeedEnabled = false
	Config.Movement.NoClipEnabled = false
	Config.Movement.DeathPosMode = "Off"
	Config.CombatExtras.NoRecoil = false
	Config.CombatExtras.AntiAim = false
	Config.CombatExtras.KillAura = false

	InvESPState.Running = false
	InvESPState.F.Enabled = false
	if Env.InvESP_Loop then pcall(function() Env.InvESP_Loop:Disconnect() end); Env.InvESP_Loop = nil end
	for _, g in pairs(InvESPState.Guis) do pcall(function() g:Destroy() end) end
	if InvESPState.ScreenGui then pcall(function() InvESPState.ScreenGui:Destroy() end); InvESPState.ScreenGui = nil end
	table.clear(InvESPState.Guis); table.clear(InvESPState.LastSig)

	Env.carBurrow, Env.carSky, Env.carHover, Env.carNoclip, Env.carPowerEnabled, Env.carReturning = false, false, false, false, false, false
	Env.carCurY, Env.carTargetY, Env.carReturnY = nil, nil, nil
	restoreSeatStats(); setCarCollide({}, false); stopVehicleLoopIfIdle()

	CaseConfig.AutoRun = false; CaseConfig.Unloaded = true
	if Env.caseRollLoop then pcall(function() task.cancel(Env.caseRollLoop) end); Env.caseRollLoop = nil end

	Env.stuckUndergroundAnchorCF = nil; restoreNoClipParts()
	if Env.noclipSteppedConn then pcall(function() Env.noclipSteppedConn:Disconnect() end); Env.noclipSteppedConn = nil end
	if Env.mobileGui then pcall(function() Env.mobileGui:Destroy() end); Env.mobileGui = nil; Env.mobileNoClipBtn = nil end

	clearDeathHold()
	if Env.deathConn then pcall(function() Env.deathConn:Disconnect() end); Env.deathConn = nil end
	if Env.healthDeathConn then pcall(function() Env.healthDeathConn:Disconnect() end); Env.healthDeathConn = nil end

	if plr and plr.Character then
		pcall(function() applyHideName(plr.Character) end)
		local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
		if hrp then pcall(function() hrp.Anchored = false end) end
		local hum = plr.Character:FindFirstChildOfClass("Humanoid")
		if hum then pcall(function() hum.WalkSpeed = Env.defaultWalkSpeed; hum.AutoRotate = true end) end
	end
	if Env.speedPropConn then pcall(function() Env.speedPropConn:Disconnect() end); Env.speedPropConn = nil end
	if Env.CombatExtras_Loop then pcall(function() Env.CombatExtras_Loop:Disconnect() end); Env.CombatExtras_Loop = nil end
	if Env.selfCharConn then pcall(function() Env.selfCharConn:Disconnect() end); Env.selfCharConn = nil end
	if Env.displayTypeConn then pcall(function() Env.displayTypeConn:Disconnect() end); Env.displayTypeConn = nil end
	if Env.localCharAddedConn then pcall(function() Env.localCharAddedConn:Disconnect() end); Env.localCharAddedConn = nil end
	if Env.shotBeganConn then pcall(function() Env.shotBeganConn:Disconnect() end); Env.shotBeganConn = nil end
	if Env.shotEndedConn then pcall(function() Env.shotEndedConn:Disconnect() end); Env.shotEndedConn = nil end

	setUIVisibility(false)
	Config.Silent.Enabled = false
	if Env.hotkeyConn then pcall(function() Env.hotkeyConn:Disconnect() end); Env.hotkeyConn = nil end
	if Env.ESP_Loop then Env.ESP_Loop:Disconnect(); Env.ESP_Loop = nil end

	if fovCircle then pcall(function() fovCircle:Remove() end) end
	if targetLine then pcall(function() targetLine:Remove() end) end
	if esp and esp.players then
		for _, v in pairs(esp.players) do
			for _, obj in pairs(v) do
				pcall(function()
					if typeof(obj) == "Instance" then obj:Destroy() elseif obj and obj.Remove then obj:Remove() end
				end)
			end
		end
		table.clear(esp); esp = nil
	end
	getgenv().esp = nil
	if Window and Window.ScreenGui then
		pcall(function() Window.ScreenGui:Destroy() end)
	end
end

esp.Unload = fullUnloadScript
getgenv().esp = esp

-- // POPULATE TABS //
local HomeCharBox = HomeTab:CreateGroupBox("Left", "ตัวละครและซ่อนชื่อ", "PLAYER", StarHubUI.Icons.Dashboard)
HomeCharBox:AddToggle("ซ่อนชื่อของเรา (Hide My Name)", "ซ่อนป้ายชื่อบนตัวละครเรา", Saved.ESP.HideMyName, function(Value) setHideMyName(Value) end)
HomeCharBox:AddActionRow("ซ่อน / แสดงหน้าต่าง UI (RightShift)", "สลับการแสดงผลหน้าต่าง", StarHubUI.Icons.Visuals, function()
	setUIVisibility(not Env.uiHiddenState)
end)
HomeCharBox:AddDangerButton("ถอดสคริปต์ทั้งหมด (Full Unload)", "ปิด Loop, Drawing และ GUI ทั้งหมด", StarHubUI.Icons.Skull, function()
	fullUnloadScript()
end)

local HomeSysBox = HomeTab:CreateGroupBox("Right", "ระบบหลักและเซฟตั้งค่า", "CONFIG", StarHubUI.Icons.Save)
HomeSysBox:AddActionRow("บันทึกการตั้งค่า (Save Config)", "บันทึกลง " .. Env.CONFIG_FILE, StarHubUI.Icons.Save, function()
	saveConfigToFile()
	StarHubUI:Notify({ Title = "SAVED", Content = "บันทึก Config เรียบร้อย", Badge = "OK" })
end)
HomeSysBox:AddActionRow("รีเซ็ตค่าเริ่มต้น (Reset Config)", "ล้างค่าและรีจอยเซิร์ฟเวอร์", StarHubUI.Icons.Refresh, function()
	Saved = deepCopy(DefaultSettings); saveConfigToFile(); rejoinServer()
end)
HomeSysBox:AddActionRow("รีจอยเซิร์ฟเวอร์ (Rejoin)", "เข้าเซิร์ฟเวอร์เดิมอีกครั้ง", StarHubUI.Icons.Server, function()
	rejoinServer()
end)

-- Movement Tab
local NoClipBox = MoveTab:CreateGroupBox("Left", "ดำค้าง (STUCK UNDERGROUND)", "G", StarHubUI.Icons.Zap)
Env.NoClipToggle = NoClipBox:AddToggle("เปิดใช้งานดำค้าง", "ปุ่มลัด: G", Saved.Movement.NoClipEnabled, function(Value) setNoClipState(Value) end)
NoClipBox:AddToggle("ปุ่มดำค้างลอยบนหน้าจอ (มือถือ)", "ลากย้ายตำแหน่งได้", Config.Movement.ShowMobileNoClipBtn, function(Value)
	Config.Movement.ShowMobileNoClipBtn = Value; Saved.Movement.ShowMobileNoClipBtn = Value; Env.updateMobileNoClipVisual(); saveConfigToFile()
end)

local SpeedBox = MoveTab:CreateGroupBox("Left", "วิ่งไว (WALKSPEED)", "H", StarHubUI.Icons.Zap)
Env.SpeedToggle = SpeedBox:AddToggle("เปิดใช้งานวิ่งไว", "ปุ่มลัด: H", Saved.Movement.SpeedEnabled, function(Value) setSpeedHackState(Value, Config.Movement.WalkSpeed) end)
SpeedBox:AddSlider("ความเร็วในการวิ่ง", 16, 35, mathclamp(Saved.Movement.WalkSpeed or 24, 16, 35), "SPD", function(Value)
	setSpeedHackState(Config.Movement.SpeedEnabled, mathclamp(Value, 16, 35))
end)

local DeathBox = MoveTab:CreateGroupBox("Right", "ตำแหน่งศพตอนตาย", "DEATH", StarHubUI.Icons.Skull)
DeathBox:AddDropdown("โหมดย้ายตอนตาย", {"Off", "Underground", "Sky"}, Saved.Movement.DeathPosMode or "Underground", function(Value)
	Config.Movement.DeathPosMode = Value or "Off"; Saved.Movement.DeathPosMode = Config.Movement.DeathPosMode
	if Config.Movement.DeathPosMode == "Off" then
		clearDeathHold()
		if plr and plr.Character then
			local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
			if hrp then pcall(function() hrp.Anchored = false end) end
		end
	end
	saveConfigToFile()
end)
DeathBox:AddSlider("ความลึกใต้ดิน", 5, 250, mathclamp(Saved.Movement.UndergroundDepth or 35, 5, 250), "STUDS", function(Value)
	Config.Movement.UndergroundDepth = mathclamp(Value, 5, 250); Saved.Movement.UndergroundDepth = Config.Movement.UndergroundDepth; saveConfigToFile()
end)
DeathBox:AddSlider("ความสูงบนฟ้า", 20, 600, mathclamp(Saved.Movement.SkyHeight or 140, 20, 600), "STUDS", function(Value)
	Config.Movement.SkyHeight = mathclamp(Value, 20, 600); Saved.Movement.SkyHeight = Config.Movement.SkyHeight; saveConfigToFile()
end)

-- Vehicle Tab
local CarModeBox = VehicleTab:CreateGroupBox("Left", "โหมดการเคลื่อนที่ของรถ", "CAR", StarHubUI.Icons.Teleport)
CarModeBox:AddActionRow("ขึ้นขับรถใกล้สุดทันที", "วาปไปนั่งที่นั่งรถใกล้สุด", StarHubUI.Icons.Teleport, function() sitInNearestVehicle() end)
CarModeBox:AddToggle("รถลอยค้างบนอากาศ", "Space/E ขึ้น, Ctrl/C/Q ลง", false, function(state)
	local veh, seat = getCurrentVehicle(plr.Character); veh = veh or Env.lastVehicleModel
	local anchor = getVehicleAnchor(veh, seat); Env.carHover = state
	if Env.carHover and anchor then
		Env.lastVehicleModel = veh; Env.carSky = false; Env.carBurrow = false; Env.carReturning = false; Env.carCurY = anchor.Position.Y; ensureVehicleLoop()
	else Env.carCurY = nil; clearAntiGravity(); stopVehicleLoopIfIdle() end
end)
CarModeBox:AddToggle("รถขึ้นฟ้า", "ยกระดับรถขึ้นฟ้า", false, function(state)
	local veh, seat = getCurrentVehicle(plr.Character); veh = veh or Env.lastVehicleModel
	local anchor = getVehicleAnchor(veh, seat); Env.carSky = state
	if Env.carSky and anchor then
		Env.lastVehicleModel = veh; Env.carHover = false; Env.carBurrow = false; Env.carReturning = false
		Env.carCurY = anchor.Position.Y; Env.carTargetY = Env.carCurY + Env.carSkyHeight; ensureVehicleLoop()
	elseif anchor then
		Env.carTargetY = nil
		if not Env.carNoclip and not Env.carHover then
			Env.carReturning = true; Env.carCurY = anchor.Position.Y; Env.carReturnY = findCarGroundY(anchor.Position, { veh, plr.Character }); ensureVehicleLoop()
		else stopVehicleLoopIfIdle() end
	else stopVehicleLoopIfIdle() end
end)
CarModeBox:AddToggle("รถมุดดิน", "ลดระดับรถลงใต้ดิน", false, function(state)
	local veh, seat = getCurrentVehicle(plr.Character); veh = veh or Env.lastVehicleModel
	local anchor = getVehicleAnchor(veh, seat); Env.carBurrow = state
	if Env.carBurrow and anchor then
		Env.lastVehicleModel = veh; Env.carHover = false; Env.carSky = false; Env.carReturning = false
		Env.carCurY = anchor.Position.Y; Env.carTargetY = Env.carCurY - Env.carBurrowDepth; ensureVehicleLoop()
	elseif anchor then
		Env.carTargetY = nil
		if not Env.carNoclip and not Env.carHover then
			Env.carReturning = true; Env.carCurY = anchor.Position.Y; Env.carReturnY = findCarGroundY(anchor.Position, { veh, plr.Character }); ensureVehicleLoop()
		else stopVehicleLoopIfIdle() end
	else stopVehicleLoopIfIdle() end
end)
CarModeBox:AddToggle("รถทะลุ (Car NoClip)", "ปิดชนของตัวรถ", false, function(state)
	Env.carNoclip = state
	if Env.carNoclip then Env.carReturning = false; ensureVehicleLoop()
	else local veh, _ = getCurrentVehicle(plr.Character); setCarCollide({ veh or Env.lastVehicleModel }, false); stopVehicleLoopIfIdle() end
end)
CarModeBox:AddToggle("เพิ่มความแรงรถ (Car Power)", "เพิ่ม MaxSpeed / Torque", false, function(state)
	Env.carPowerEnabled = state
	if Env.carPowerEnabled then ensureVehicleLoop() else restoreSeatStats(); stopVehicleLoopIfIdle() end
end)

local CarCfgBox = VehicleTab:CreateGroupBox("Right", "ตั้งค่ารถ", "TUNE", StarHubUI.Icons.Settings)
CarCfgBox:AddSlider("ความแรงรถ", 1, 5, mathfloor(Env.carPowerMult), "x", function(val) Env.carPowerMult = val end)
CarCfgBox:AddSlider("รถสูงบนฟ้า", 5, 80, mathfloor(Env.carSkyHeight), "STUDS", function(val)
	local delta = val - Env.carSkyHeight; Env.carSkyHeight = val; if Env.carSky and Env.carTargetY then Env.carTargetY += delta end
end)
CarCfgBox:AddSlider("ความเร็วรถ", 10, 80, mathfloor(Env.carMoveSpeed), "SPD", function(val) Env.carMoveSpeed = val end)

-- Visuals Tab
local EspMainBox = VisualsTab:CreateGroupBox("Left", "ตั้งค่า ESP หลัก", "ESP", StarHubUI.Icons.Visuals)
EspMainBox:AddToggle("เปิดใช้งาน ESP ทั้งหมด", nil, Saved.ESP.Enabled, function(Value) if getgenv().esp then getgenv().esp.enabled = Value end; Saved.ESP.Enabled = Value; saveConfigToFile() end)
EspMainBox:AddToggle("เช็คทีมเดียวกัน", "ไม่แสดงเพื่อนร่วมทีม", Saved.ESP.TeamCheck, function(Value) if getgenv().esp then getgenv().esp.teamcheck = Value end; Saved.ESP.TeamCheck = Value; saveConfigToFile() end)
EspMainBox:AddSlider("ระยะทางสูงสุด", 0, 5000, Saved.ESP.MaxDist, "M", function(Value) if getgenv().esp then getgenv().esp.maxdist = Value end; Saved.ESP.MaxDist = Value; saveConfigToFile() end)
EspMainBox:AddSlider("ขนาดตัวอักษร", 8, 24, Saved.ESP.FontSize, "PX", function(Value) if getgenv().esp then getgenv().esp.fontsize = Value end; Saved.ESP.FontSize = Value; saveConfigToFile() end)
EspMainBox:AddToggle("เปิดกรอบสี่เหลี่ยม", nil, Saved.ESP.Box, function(Value) if getgenv().esp then getgenv().esp.settings.box.enabled = Value end; Saved.ESP.Box = Value; saveConfigToFile() end)
EspMainBox:AddToggle("เส้นขอบกรอบ", nil, Saved.ESP.BoxOutline, function(Value) if getgenv().esp then getgenv().esp.settings.box.outline = Value end; Saved.ESP.BoxOutline = Value; saveConfigToFile() end)
EspMainBox:AddToggle("แสดงชื่อผู้เล่น", nil, Saved.ESP.Name, function(Value) if getgenv().esp then getgenv().esp.settings.name.enabled = Value end; Saved.ESP.Name = Value; saveConfigToFile() end)
EspMainBox:AddToggle("ปิดชื่อผู้เล่น (Hide Names)", nil, Saved.ESP.HideNames, function(Value) if getgenv().esp then getgenv().esp.settings.name.hideNames = Value end; Saved.ESP.HideNames = Value; saveConfigToFile() end)
EspMainBox:AddToggle("ใช้ชื่อที่แสดง (Display Name)", nil, Saved.ESP.DisplayNames, function(Value) if getgenv().esp then getgenv().esp.settings.name.displaynames = Value end; Saved.ESP.DisplayNames = Value; saveConfigToFile() end)
EspMainBox:AddToggle("แสดงระยะห่าง", nil, Saved.ESP.Distance, function(Value) if getgenv().esp then getgenv().esp.settings.distance.enabled = Value end; Saved.ESP.Distance = Value; saveConfigToFile() end)
EspMainBox:AddToggle("แสดงหลอดเลือด", nil, Saved.ESP.HealthBar, function(Value) if getgenv().esp then getgenv().esp.settings.healthbar.enabled = Value end; Saved.ESP.HealthBar = Value; saveConfigToFile() end)
EspMainBox:AddToggle("แสดงตัวเลขเลือด", nil, Saved.ESP.HealthText, function(Value) if getgenv().esp then getgenv().esp.settings.healthtext.enabled = Value end; Saved.ESP.HealthText = Value; saveConfigToFile() end)
EspMainBox:AddToggle("แสดงชื่ออาวุธ", nil, Saved.ESP.Weapon, function(Value) if getgenv().esp then getgenv().esp.settings.weapon.enabled = Value end; Saved.ESP.Weapon = Value; saveConfigToFile() end)
EspMainBox:AddToggle("Chams (เรืองแสงทะลุกำแพง)", nil, Saved.ESP.Chams, function(Value) if getgenv().esp then getgenv().esp.settings_chams.enabled = Value end; Saved.ESP.Chams = Value; saveConfigToFile() end)
EspMainBox:AddToggle("Chams เส้นขอบ", nil, Saved.ESP.ChamsOutline, function(Value) if getgenv().esp then getgenv().esp.settings_chams.outline = Value end; Saved.ESP.ChamsOutline = Value; saveConfigToFile() end)

local InvEspBox = VisualsTab:CreateGroupBox("Right", "INVENTORY ESP V2 (ข้างซ้าย)", "INV", StarHubUI.Icons.Info)
InvEspBox:AddToggle("เปิด Inventory ESP v2", "แสดงของข้างซ้ายตัวละคร", InvESPState.F.Enabled, function(Value) InvESPState.F.Enabled = Value; Saved.InvESP.Enabled = Value; bumpInvESP(); saveConfigToFile() end)
InvEspBox:AddToggle("แสดงรูปไอเทม", nil, InvESPState.F.ShowIcon, function(Value) InvESPState.F.ShowIcon = Value; Saved.InvESP.ShowIcon = Value; bumpInvESP(); saveConfigToFile() end)
InvEspBox:AddToggle("จัดเรียงกันซ้อน (Stack)", nil, InvESPState.F.Stack, function(Value) InvESPState.F.Stack = Value; Saved.InvESP.Stack = Value; saveConfigToFile() end)
InvEspBox:AddSlider("ระยะมอง Inv ESP สูงสุด", 100, 10000, InvESPState.F.MaxDist, "STUDS", function(Value) InvESPState.F.MaxDist = Value; Saved.InvESP.MaxDist = Value; saveConfigToFile() end)
InvEspBox:AddDropdown("กรองระดับขั้นต่ำ", INV_RANK_NAMES, INV_RANK_NAMES[InvESPState.F.MinRank] or "Common", function(Value)
	local rk = INV_RANK[Value] or 1; InvESPState.F.MinRank = rk; Saved.InvESP.MinRank = rk; bumpInvESP(); saveConfigToFile()
end)

-- Combat Tab
local SilentBox = CombatTab:CreateGroupBox("Left", "SILENT AIM", "F", StarHubUI.Icons.Combat)
Env.SilentToggle = SilentBox:AddToggle("เปิดใช้งาน Silent Aim", "ปุ่มลัด: F", Saved.Silent.Enabled, function(Value) setSilentAimState(Value) end)
SilentBox:AddDropdown("จุดล็อกเป้าหมาย (100%)", {"Head", "Body"}, Saved.Silent.AimTarget, function(Value) setAimMode(Value); saveConfigToFile() end)
SilentBox:AddToggle("คำนวณเผื่อเป้าวิ่ง (Prediction)", nil, Config.Silent.PredictionEnabled, function(Value) Config.Silent.PredictionEnabled = Value; Saved.Silent.PredictionEnabled = Value; saveConfigToFile() end)
SilentBox:AddToggle("ดูด Raycast กระสุน", nil, Config.Silent.SnapRaycast, function(Value) Config.Silent.SnapRaycast = Value; Saved.Silent.SnapRaycast = Value; saveConfigToFile() end)
SilentBox:AddSlider("แรงเผื่อเป้าวิ่ง", 0, 50, mathfloor((Config.Silent.PredictionStrength or 0.13) * 100), "%", function(Value)
	Config.Silent.PredictionStrength = Value / 100; Saved.Silent.PredictionStrength = Config.Silent.PredictionStrength; saveConfigToFile()
end)
SilentBox:AddSlider("ความเร็วกระสุนอ้างอิง", 200, 2500, Config.Silent.BulletSpeed, "SPS", function(Value) Config.Silent.BulletSpeed = Value; Saved.Silent.BulletSpeed = Value; saveConfigToFile() end)
SilentBox:AddToggle("แสดงวง FOV", nil, Config.Silent.ShowFOV, function(Value) Config.Silent.ShowFOV = Value; Saved.Silent.ShowFOV = Value; saveConfigToFile() end)
SilentBox:AddToggle("แสดงเส้นเล็งเป้าหมายสีแดง", nil, Config.Silent.ShowTracerLine, function(Value) Config.Silent.ShowTracerLine = Value; Saved.Silent.ShowTracerLine = Value; saveConfigToFile() end)
SilentBox:AddToggle("เช็คทีมเดียวกัน", nil, Config.Silent.TeamCheck, function(Value) Config.Silent.TeamCheck = Value; Saved.Silent.TeamCheck = Value; saveConfigToFile() end)
SilentBox:AddSlider("ระยะล็อกเป้าหมายสูงสุด", 50, 1000, Config.Silent.MaxDistance, "M", function(Value) Config.Silent.MaxDistance = Value; Saved.Silent.MaxDistance = Value; saveConfigToFile() end)
SilentBox:AddSlider("ขนาดวง FOV", 30, 400, Config.Silent.FOV, "PX", function(Value) Config.Silent.FOV = Value; Saved.Silent.FOV = Value; saveConfigToFile() end)

local ExtrasBox = CombatTab:CreateGroupBox("Right", "NO RECOIL / ANTI AIM / KILL AURA", "COMBAT", StarHubUI.Icons.Zap)
Env.NoRecoilToggle = ExtrasBox:AddToggle("No Recoil [L]", nil, Saved.CombatExtras.NoRecoil, function(Value) Config.CombatExtras.NoRecoil = Value; Saved.CombatExtras.NoRecoil = Value; saveConfigToFile() end)
ExtrasBox:AddSlider("ลดแรงถีบ", 0, 100, Saved.CombatExtras.RecoilReduction, "%", function(Value) Config.CombatExtras.RecoilReduction = Value; Saved.CombatExtras.RecoilReduction = Value; saveConfigToFile() end)
Env.AntiAimToggle = ExtrasBox:AddToggle("Anti Aim [J]", nil, Saved.CombatExtras.AntiAim, function(Value) Config.CombatExtras.AntiAim = Value; Saved.CombatExtras.AntiAim = Value; saveConfigToFile() end)
ExtrasBox:AddDropdown("โหมด Anti Aim", {"Jitter", "Spin", "Random"}, Saved.CombatExtras.AntiAimMode, function(Value) Config.CombatExtras.AntiAimMode = Value; Saved.CombatExtras.AntiAimMode = Value; saveConfigToFile() end)
ExtrasBox:AddSlider("องศา Jitter Yaw", 30, 180, Saved.CombatExtras.AntiAimYaw, "DEG", function(Value) Config.CombatExtras.AntiAimYaw = Value; Saved.CombatExtras.AntiAimYaw = Value; saveConfigToFile() end)
Env.KillAuraToggle = ExtrasBox:AddToggle("Kill Aura [K]", nil, Saved.CombatExtras.KillAura, function(Value) Config.CombatExtras.KillAura = Value; Saved.CombatExtras.KillAura = Value; saveConfigToFile() end)
ExtrasBox:AddToggle("เช็คทีมเดียวกัน (Kill Aura)", nil, Saved.CombatExtras.KillAuraTeamCheck, function(Value) Config.CombatExtras.KillAuraTeamCheck = Value; Saved.CombatExtras.KillAuraTeamCheck = Value; saveConfigToFile() end)
ExtrasBox:AddSlider("ระยะ Kill Aura", 5, 50, Saved.CombatExtras.KillAuraRange, "STUDS", function(Value) Config.CombatExtras.KillAuraRange = Value; Saved.CombatExtras.KillAuraRange = Value; saveConfigToFile() end)
ExtrasBox:AddSlider("ดีเลย์ Kill Aura", 5, 100, mathfloor((Config.CombatExtras.KillAuraDelay or 0.12) * 100), "x10ms", function(Value)
	Config.CombatExtras.KillAuraDelay = Value / 100; Saved.CombatExtras.KillAuraDelay = Config.CombatExtras.KillAuraDelay; saveConfigToFile()
end)

local IgnoreBox = CombatTab:CreateGroupBox("Right", "IGNORE & WATCH", "LIST", StarHubUI.Icons.Info)
Env.IgnoreBox = IgnoreBox
IgnoreBox:AddInput("จับตาชื่อเป้าหมาย", "Username / DisplayName", TargetWatchConfig.TargetName, function(Text)
	TargetWatchConfig.TargetName = tostring(Text or "")
end)

local function rebuildIgnorePlayerList()
	for _, targetPlr in ipairs(plrs:GetPlayers()) do
		if targetPlr ~= plr then
			local uid = tostring(targetPlr.UserId)
			local flagName = "IgnorePlr_" .. uid
			if not Env.createdIgnoreFlags[flagName] then
				Env.createdIgnoreFlags[flagName] = true
				IgnoreBox:AddToggle(
					string.format("ไม่ล็อก: %s (@%s)", targetPlr.DisplayName or targetPlr.Name, targetPlr.Name),
					nil,
					Config.Silent.IgnoredUsers[uid] == true,
					function(Value) setPlayerIgnored(targetPlr, Value) end
				)
			end
		end
	end
end
IgnoreBox:AddActionRow("รีเฟรชรายชื่อผู้เล่นในห้อง", "อัปเดตตัวเลือกไม่ล็อก", StarHubUI.Icons.Refresh, function() rebuildIgnorePlayerList() end)
rebuildIgnorePlayerList()

-- Case Tab
local CaseBox = CaseTab:CreateGroupBox("Left", "สุ่มกล่อง (CASE SELECTOR)", "B", StarHubUI.Icons.Save)
Env.CaseAutoRollToggle = CaseBox:AddToggle("เปิดใช้งาน Auto Roll [B]", nil, CaseConfig.AutoRun, function(Value)
	if CaseConfig.AutoRun ~= Value then toggleCaseRun(Value) end
end)
CaseBox:AddDropdown("เลือกกล่องที่ต้องการสุ่ม", CASE_LIST, CaseConfig.SelectedCase, function(Value)
	if Value and Value ~= "" then CaseConfig.SelectedCase = Value; setCaseStatus("เลือกกล่อง: " .. Value) end
end)
CaseBox:AddToggle("กด Skip อัตโนมัติ", nil, CaseConfig.AutoSkipBtn, function(Value) CaseConfig.AutoSkipBtn = Value end)
CaseBox:AddSlider("ดีเลย์การกด", 10, 50, mathfloor(math.max(CaseConfig.Delay, 0.12) * 100), "x10ms", function(Value)
	CaseConfig.Delay = math.max(Value / 100, 0.10)
end)

local CaseInfoBox = CaseTab:CreateGroupBox("Right", "สถานะการสุ่ม", "LOG", StarHubUI.Icons.Info)
CaseInfoBox:AddActionRow("ดูสถานะการสุ่มล่าสุด", "แจ้งเตือนสถานะ Buy / Skip", StarHubUI.Icons.Bell, function()
	local txt = string.format("[%s] Buy:%d Skip:%d", CaseConfig.SelectedCase, Env.buyCount, Env.skipCount)
	setCaseStatus(txt)
	StarHubUI:Notify({ Title = "CASE STATUS", Content = txt, Badge = "CASE" })
end)

StarHubUI:Notify({
	Title = "MONKEY HUB READY",
	Content = "โหลดคู่กับ StarHubUI เรียบร้อยแล้ว",
	Duration = 3.5,
	Badge = "NO KEY",
})
