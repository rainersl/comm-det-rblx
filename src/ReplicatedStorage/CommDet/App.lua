-- Comm-Det: app core. Creates the screen layers, scales the stage, switches screens,
-- opens modals, shows short notices (toasts) and phone messages.
local Config = require(script.Parent.Config)
local UI = require(script.Parent.UIKit)
local CaseState = require(script.Parent.Systems.CaseState)
local Audio = require(script.Parent.Systems.Audio)
local Progress = require(script.Parent.Systems.Progress)
local CaseList = require(script.Parent.CaseList)
local C, F = UI.C, UI.F

local App = {}
App.__index = App

local STAGE = Config.STAGE

local function screenGui(parent, name, order, safe)
	return UI.new("ScreenGui", {
		Name = name,
		DisplayOrder = order,
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = safe and Enum.ScreenInsets.DeviceSafeInsets or Enum.ScreenInsets.None,
		Parent = parent,
	})
end

-- 960x540 stage that scales to fit any screen
local function makeStage(gui, name)
	local stage = UI.frame({
		Name = name or "Stage",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(STAGE.X, STAGE.Y),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Parent = gui,
	})
	local scale = UI.new("UIScale", { Parent = stage })
	local function update()
		local abs = gui.AbsoluteSize
		if abs.X > 0 and abs.Y > 0 then
			scale.Scale = math.min(abs.X / STAGE.X, abs.Y / STAGE.Y)
			UI.setTextScale(scale.Scale)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	update()
	return stage
end

-- Screens that are not part of a running case (no progress snapshot)
local OUTSIDE_CASE = { Title = true, CaseSelect = true, Ending = true }

function App.new(playerGui, caseModule)
	local self = setmetatable({}, App)
	self.UI = UI
	self.screens = script.Parent.Screens
	self.casesFolder = script.Parent.Cases
	-- default case (until the player picks one on CaseSelect): the given module or the first in CaseList
	if not caseModule then
		for _, entry in ipairs(CaseList) do
			caseModule = self.casesFolder:FindFirstChild(entry.module)
			if caseModule then break end
		end
	end
	self.caseModule = caseModule
	Progress.start()

	self.backdropGui = screenGui(playerGui, "CommDet_Backdrop", 0, false)
	UI.desk(self.backdropGui)

	self.mainGui = screenGui(playerGui, "CommDet_Main", 1, true)
	self.stage = makeStage(self.mainGui)

	self.overlayGui = screenGui(playerGui, "CommDet_Overlay", 5, true)
	self.overlayGui.Enabled = false
	self.dimGui = screenGui(playerGui, "CommDet_Dim", 4, false)
	self.dimGui.Enabled = false
	self.dim = UI.new("TextButton", {
		Name = "Dim",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = C.black,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Parent = self.dimGui,
	})
	self.overlayStage = makeStage(self.overlayGui, "OverlayStage")

	self.toastGui = screenGui(playerGui, "CommDet_Toast", 10, true)
	self.toastStage = makeStage(self.toastGui, "ToastStage")

	-- sound on/off switch, top-right corner (big enough to tap on a phone)
	local soundBtn = UI.new("TextButton", {
		Name = "SoundToggle", Text = "SOUND: ON", FontFace = F.mono, TextSize = 12, TextColor3 = C.paper,
		BackgroundColor3 = C.ink, BackgroundTransparency = 0.35, BorderSizePixel = 0, AutoButtonColor = false,
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 0), Size = UDim2.fromOffset(92, 30), ZIndex = 60,
		Parent = self.toastStage,
	})
	UI.corner(4).Parent = soundBtn
	soundBtn.Activated:Connect(function()
		Audio.setMuted(not Audio.isMuted())
		soundBtn.Text = Audio.isMuted() and "SOUND: OFF" or "SOUND: ON"
		Audio.play("click")
	end)
	local musicBtn = soundBtn:Clone()
	musicBtn.Name = "MusicToggle"
	musicBtn.Text = "MUSIC: ON"
	musicBtn.Position = UDim2.new(1, -98, 0, 0)
	musicBtn.Parent = self.toastStage
	musicBtn.Activated:Connect(function()
		Audio.setMusicMuted(not Audio.isMusicMuted())
		musicBtn.Text = Audio.isMusicMuted() and "MUSIC: OFF" or "MUSIC: ON"
		Audio.play("click")
	end)

	-- debug menu for the developer: Ctrl+Shift+D (see Screens.Debug)
	game:GetService("UserInputService").InputBegan:Connect(function(input, processed)
		if processed or input.KeyCode ~= Enum.KeyCode.D then return end
		local UIS = game:GetService("UserInputService")
		local ctrl = UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)
		local shift = UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.RightShift)
		if ctrl and shift then
			local Debug = require(self.screens.Debug)
			if Debug.isDev() then Debug.open(self) end
		end
	end)

	if self.caseModule then
		self:newCase()
	end
	return self
end

local function setState(self, case, state)
	if self.stateConn then
		self.stateConn:Disconnect()
		self.stateConn = nil
	end
	if self.state and self.state ~= state and self.state.changed then
		local old = self.state.changed
		task.defer(function() old:Destroy() end)
	end
	self.case = case
	self.state = state
	self.phoneOpen = false
	-- save after decisions, time changes, new clues and evidence (Progress throttles this)
	self.stateConn = state.changed.Event:Connect(function()
		Progress.saveCase(self)
	end)
end

-- Fresh state for the current case module (not marked as a running case until startCase)
function App:newCase()
	setState(self, require(self.caseModule), CaseState.new(require(self.caseModule)))
	self.caseActive = false
end

-- Start (or continue) a case. moduleName = ModuleScript name in Cases/.
-- snapshot = CaseState:snapshot() data to continue from.
-- Returns ok (case started), restored (the snapshot was applied).
function App:startCase(moduleName, snapshot)
	local mod = self.casesFolder:FindFirstChild(moduleName)
	if not mod or not mod:IsA("ModuleScript") then
		warn("[CommDet] case module not found: " .. tostring(moduleName))
		return false
	end
	local ok, case = pcall(require, mod)
	if not ok or type(case) ~= "table" then
		warn("[CommDet] case module failed: " .. tostring(case))
		return false
	end
	local okState, state = pcall(CaseState.new, case)
	if not okState then
		warn("[CommDet] could not start case " .. moduleName .. ": " .. tostring(state))
		return false
	end
	local restoredOk = false
	if snapshot then
		local okRestore, restored = pcall(state.restore, state, snapshot)
		if okRestore and restored then
			restoredOk = true
		else
			warn("[CommDet] saved progress could not be restored, starting fresh: " .. tostring(restored))
			state = CaseState.new(case)
		end
	end
	self.caseModule = mod
	setState(self, case, state)
	self.caseActive = true
	return true, restoredOk
end

-- The case is over (Ending screen): stop saving snapshots for it
function App:finishCase()
	self.caseActive = false
	if self.state then self.state.finished = true end
end

-- Switch screen: Title, CaseSelect, Briefing, Map, Board, Interview, Sampling, MoneyTrail, Report, Hearing, Ending
function App:go(screenName, args)
	self:closeModal()
	if self.cleanup then
		pcall(self.cleanup)
		self.cleanup = nil
	end
	if self.screen then
		self.screen:Destroy()
	end
	local container = UI.frame({
		Name = screenName,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = self.stage,
	})
	self.screen = container
	self.current = screenName
	Audio.forScreen(screenName, args)
	local modScript = self.screens:FindFirstChild(screenName) or self.screens:WaitForChild(screenName, 5)
	local okReq, mod = false, nil
	if modScript then
		okReq, mod = pcall(require, modScript)
	end
	if not okReq or type(mod) ~= "table" or type(mod.build) ~= "function" then
		warn("[CommDet] Screen " .. screenName .. " is missing or broken: " .. tostring(mod))
		-- never leave the player on an empty page
		local back = self.caseActive and screenName ~= "Map" and "Map" or (screenName ~= "Title" and "Title" or nil)
		if back then
			local _, sheet = UI.paper(container, { pos = UDim2.fromOffset(480, 270), anchor = Vector2.new(0.5, 0.5), size = UDim2.fromOffset(420, 160), color = C.paper })
			UI.text({ Text = "This file is missing from the cabinet.", FontFace = F.type, TextSize = 18, Position = UDim2.fromOffset(20, 20),
				Size = UDim2.new(1, -40, 0, 50), Parent = sheet })
			UI.button(sheet, back == "Map" and "Back to the map" or "Back", { pos = UDim2.new(1, -20, 1, -18), anchor = Vector2.new(1, 1),
				size = UDim2.fromOffset(200, 42), onClick = function() self:go(back) end })
		end
	else
		local ok, result = pcall(mod.build, self, container, args)
		if not ok then
			warn("[CommDet] Screen " .. screenName .. " failed: " .. tostring(result))
		elseif type(result) == "function" then
			self.cleanup = result
		end
	end
	-- saved progress: a snapshot after every screen change inside a case
	if self.caseActive and not OUTSIDE_CASE[screenName] and self.current == screenName then
		Progress.saveCase(self)
	end
	-- short fade-in
	local fade = UI.frame({ BackgroundColor3 = C.black, Size = UDim2.new(4, 0, 4, 0), Position = UDim2.fromScale(-1.5, -1.5), ZIndex = 999, Parent = container })
	UI.tween(fade, 0.35, { BackgroundTransparency = 1 }).Completed:Connect(function()
		fade:Destroy()
	end)
end

-- Modal window. builder(frame, close) builds content in 960x540 coordinates.
function App:openModal(builder, opts)
	self:closeModal()
	opts = opts or {}
	local frame = UI.frame({
		Name = "Modal",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = self.overlayStage,
	})
	self.modal = frame
	if not opts.silent then Audio.play("paper", { minGap = 0.3, pitch = 0.95 + math.random() * 0.1 }) end
	self.overlayGui.Enabled = true
	self.dimGui.Enabled = true
	self.dim.BackgroundTransparency = 1
	UI.tween(self.dim, 0.2, { BackgroundTransparency = opts.dim or 0.35 })
	local closed = false
	local function close()
		if closed then return end
		closed = true
		if self.modal == frame then
			self:closeModal()
		end
		if opts.onClose then opts.onClose() end
	end
	if self.dimConn then self.dimConn:Disconnect() end
	self.dimConn = self.dim.Activated:Connect(function()
		if opts.closeOnDim then close() end
	end)
	builder(frame, close)
	return close
end

function App:closeModal()
	if self.modal then
		self.modal:Destroy()
		self.modal = nil
	end
	self.overlayGui.Enabled = false
	self.dimGui.Enabled = false
end

-- Short notice: handwriting on a paper strip at the top of the screen
function App:toast(text, color)
	if self.toastFrame then
		self.toastFrame:Destroy()
	end
	local holder, sheet = UI.paper(self.toastStage, {
		name = "Toast",
		pos = UDim2.new(0.5, 0, 0, -70),
		size = UDim2.fromOffset(560, 58),
		anchor = Vector2.new(0.5, 0),
		rot = -1,
		color = C.card,
		z = 50,
	})
	for _, ch in holder:GetChildren() do
		if ch:IsA("GuiObject") then ch.ZIndex = 50 end
	end
	local tl = UI.text({
		Text = text,
		FontFace = F.hand,
		TextSize = 18,
		TextScaled = true,
		TextColor3 = color or C.blue,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Size = UDim2.new(1, -24, 1, -8),
		Position = UDim2.fromOffset(12, 4),
		ZIndex = 51,
		Parent = sheet,
	})
	UI.new("UITextSizeConstraint", { MaxTextSize = 21, MinTextSize = 15, Parent = tl })
	UI.tape(holder, UDim2.new(0.5, 0, 0, 0), 2, 70, 52)
	self.toastFrame = holder
	UI.tween(holder, 0.25, { Position = UDim2.new(0.5, 0, 0, 10) }, Enum.EasingStyle.Back)
	task.delay(3.4, function()
		if holder.Parent then
			UI.tween(holder, 0.25, { Position = UDim2.new(0.5, 0, 0, -70) }).Completed:Connect(function()
				holder:Destroy()
			end)
		end
	end)
end

-- Spend investigation time (returns true when the three days are over)
function App:spend(n)
	return self.state:spend(n)
end

-- Show the next pending phone message, if any. Messages chain one after another.
function App:checkPhone(onDone)
	if self.phoneOpen then return end
	local msg = self.state:pendingPhone()
	if not msg then
		if onDone then onDone() end
		return
	end
	self.phoneOpen = true
	local Phone = require(self.screens:WaitForChild("Phone"))
	Phone.open(self, msg, function()
		self.phoneOpen = false
		task.delay(0.4, function()
			self:checkPhone(onDone)
		end)
	end)
end

return App
