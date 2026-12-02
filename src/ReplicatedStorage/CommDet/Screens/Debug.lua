-- Debug menu for the developer (live demos, testing): reset saved progress, start a case at the
-- hearing, and see whether saving and the AI features work here.
-- Open: Ctrl+Shift+D anywhere, or the small "debug" button on the title screen.
-- Only shown when the server marked this player as a developer (attribute "CommDetDev"),
-- and the server checks that again for every reset. See ServerScriptService.CommDetServices.DevService.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CaseList = require(script.Parent.Parent.CaseList)
local Progress = require(script.Parent.Parent.Systems.Progress)
local AIBridge = require(script.Parent.Parent.Systems.AIBridge)

local Debug = {}

function Debug.isDev()
	local p = Players.LocalPlayer
	return p ~= nil and p:GetAttribute("CommDetDev") == true
end

-- Calls fn when this player becomes a developer (now, or once the server sets the attribute)
function Debug.whenDev(fn)
	if Debug.isDev() then
		task.spawn(fn)
		return nil
	end
	local p = Players.LocalPlayer
	if not p then return nil end
	local conn
	conn = p:GetAttributeChangedSignal("CommDetDev"):Connect(function()
		if Debug.isDev() then
			conn:Disconnect()
			fn()
		end
	end)
	return conn
end

local function devAction(action, caseId)
	local folder = ReplicatedStorage:FindFirstChild("CommDetRemotes")
	local rf = folder and folder:FindFirstChild("DevAction")
	if not rf then return nil end
	local ok, res = pcall(rf.InvokeServer, rf, action, caseId)
	if ok and type(res) == "table" then return res end
	return nil
end

function Debug.open(app)
	if not Debug.isDev() then return end
	local UI = app.UI
	local C, F = UI.C, UI.F
	app:openModal(function(m, close)
		local _, s = UI.indexCard(m, { pos = UDim2.fromOffset(150, 34), size = UDim2.fromOffset(660, 470), rot = 0, lineTop = 74, lineGap = 30 })
		UI.text({ Text = "DEBUG MENU", FontFace = F.type, TextSize = 24, TextColor3 = C.ink, Position = UDim2.fromOffset(26, 18), Size = UDim2.fromOffset(400, 30), Parent = s })
		UI.text({ Text = "Only you can see this. Players never get it.", FontFace = F.hand, TextSize = 19, TextColor3 = C.red,
			Position = UDim2.fromOffset(26, 46), Size = UDim2.fromOffset(600, 26), Parent = s })

		-- status
		local p = Players.LocalPlayer
		local function line(y, text)
			return UI.text({ Text = text, FontFace = F.serif, TextSize = 16, TextColor3 = C.ink, Position = UDim2.fromOffset(26, y), Size = UDim2.fromOffset(610, 22), Parent = s })
		end
		line(82, ("Player: %s (%d)"):format(p and p.Name or "?", p and p.UserId or 0))
		line(106, Progress.isOnline() and "Saving: connected to the save server." or "Saving: offline, progress lasts for this session only.")
		local aiLine = line(130, "AI: checking…")
		if not AIBridge.isEnabled() then
			aiLine.Text = "AI: switched off in Config."
		else
			AIBridge.status(function(available)
				if aiLine.Parent then
					aiLine.Text = available and "AI: on. Own questions and the AI hint partner will work."
						or "AI: off here. It works only in the published game or Team Test; the written lines are used."
				end
			end)
		end

		local result = UI.text({ Text = "", FontFace = F.handBold, TextSize = 19, TextColor3 = C.green,
			Position = UDim2.fromOffset(26, 400), Size = UDim2.fromOffset(470, 50), Parent = s })

		local items = CaseList.load(app.casesFolder)

		-- reset
		UI.text({ Text = "RESET SAVED PROGRESS", FontFace = F.type, TextSize = 13, TextColor3 = C.inkFaint, Position = UDim2.fromOffset(26, 170), Size = UDim2.fromOffset(400, 16), Parent = s })
		local busy = false
		local function doReset(caseId, label)
			if busy then return end
			busy = true
			result.TextColor3 = C.inkSoft
			result.Text = "Resetting…"
			Progress.resetLocal(caseId)
			if app.case and (caseId == nil or app.case.id == caseId) then
				app:finishCase()
			end
			local res = devAction(caseId and "resetCase" or "resetAll", caseId)
			busy = false
			if res and res.ok then
				result.TextColor3 = C.green
				result.Text = label .. (res.persisted and " The cloud save is reset too." or " (Saving is off here, so only this session.)")
			elseif res == nil and not Progress.isOnline() then
				result.TextColor3 = C.green
				result.Text = label .. " (Saving is off here, so only this session.)"
			else
				result.TextColor3 = C.red
				result.Text = "The server did not reset the cloud save. Try again in a moment."
			end
		end
		-- a reset needs two taps
		local function resetButton(text, x, w, caseId, doneLabel)
			local armed = false
			local btn, api
			btn, api = UI.button(s, text, { style = "paper", pos = UDim2.fromOffset(x, 192), size = UDim2.fromOffset(w, 42), textSize = 14, onClick = function()
				if not armed then
					armed = true
					api.setText("Tap again to confirm")
					task.delay(3, function()
						if armed and btn.Parent then
							armed = false
							api.setText(text)
						end
					end)
					return
				end
				armed = false
				api.setText(text)
				doReset(caseId, doneLabel)
			end })
		end
		resetButton("Reset everything", 26, 190, nil, "All progress, scores and ranks are reset.")
		for i, item in items do
			resetButton(("Reset Case %02d"):format(i), 226 + (i - 1) * 200, 190, item.case.id,
				("%s is reset."):format(item.case.title or ("Case " .. i)))
		end

		-- demo shortcuts
		UI.text({ Text = "DEMO SHORTCUTS", FontFace = F.type, TextSize = 13, TextColor3 = C.inkFaint, Position = UDim2.fromOffset(26, 256), Size = UDim2.fromOffset(400, 16), Parent = s })
		for i, item in items do
			UI.button(s, ("Case %02d at the hearing"):format(i), { pos = UDim2.fromOffset(26 + (i - 1) * 260, 278), size = UDim2.fromOffset(250, 42), textSize = 14, onClick = function()
				close()
				if app:startCase(item.module) then
					for id in app.case.clues or {} do pcall(app.state.find, app.state, id) end
					app:go("Hearing")
				end
			end })
		end
		UI.text({ Text = "Starts the case fresh with every clue found and opens the hearing. For a demo that runs short on time.",
			FontFace = F.hand, TextSize = 17, TextColor3 = C.blue, Position = UDim2.fromOffset(26, 326), Size = UDim2.fromOffset(610, 50), Parent = s })

		UI.button(s, "Close", { style = "paper", pos = UDim2.fromOffset(520, 410), size = UDim2.fromOffset(116, 42), textSize = 15, onClick = function()
			close()
			-- refresh what the title and case files show after a reset
			if app.current == "Title" or app.current == "CaseSelect" then
				app:go(app.current)
			end
		end })
	end, { dim = 0.15 })
end

return Debug
