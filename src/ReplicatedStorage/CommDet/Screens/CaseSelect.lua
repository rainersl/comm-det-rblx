-- Case select: the detective's desk with one folder per case (CaseList.lua),
-- each with its status (new / in progress / solved) and the player's detective rank.
local CaseList = require(script.Parent.Parent.CaseList)
local Progress = require(script.Parent.Parent.Systems.Progress)
local Record = require(script.Parent.Record)

local CaseSelect = {}

local function minutesText(case)
	if type(case.minutes) == "number" then
		return ("ABOUT %d MINUTES"):format(case.minutes)
	end
	return nil
end

function CaseSelect.build(app, root)
	local UI = app.UI
	local C, F = UI.C, UI.F
	local alive = true
	local conns = {}

	--------------------------------------------------------------------
	-- Desk details: coffee ring and a pencil
	--------------------------------------------------------------------
	local ring = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(846, 470), Size = UDim2.fromOffset(70, 70), Parent = root })
	UI.corner(UDim.new(0.5, 0)).Parent = ring
	UI.stroke(Color3.fromRGB(90, 60, 36), 4, 0.55).Parent = ring
	local pencil = UI.frame({ BackgroundColor3 = Color3.fromRGB(214, 170, 60), Position = UDim2.fromOffset(640, 500), Size = UDim2.fromOffset(150, 8), Rotation = -6, Parent = root })
	UI.frame({ BackgroundColor3 = Color3.fromRGB(230, 200, 160), Position = UDim2.new(1, 0, 0, 1), Size = UDim2.fromOffset(12, 6), Parent = pencil })
	UI.frame({ BackgroundColor3 = Color3.fromRGB(200, 120, 120), Position = UDim2.fromOffset(-10, 0), Size = UDim2.fromOffset(10, 8), Parent = pencil })

	--------------------------------------------------------------------
	-- Header
	--------------------------------------------------------------------
	local _, hs = UI.paper(root, { pos = UDim2.fromOffset(24, 18), size = UDim2.fromOffset(540, 70), rot = -0.6, color = C.paperWhite, age = false })
	UI.text({ Text = "CASE FILES: VECUPE BUREAU", FontFace = F.type, TextSize = 22, Position = UDim2.fromOffset(18, 8), Size = UDim2.new(1, -36, 0, 28), Parent = hs })
	local sub = UI.text({ Text = "Pick a case.", FontFace = F.hand, TextSize = 16, TextColor3 = C.blue,
		Position = UDim2.fromOffset(18, 38), Size = UDim2.new(1, -36, 0, 24), Parent = hs })

	-- Rank card (an ID card)
	local rankHolder, rankCard = UI.paper(root, { pos = UDim2.fromOffset(600, 42), size = UDim2.fromOffset(330, 76), rot = 1.2, color = C.card, age = false })
	UI.tape(rankHolder, UDim2.new(0.1, 0, 0, 0), -6, 60)
	UI.polaroid(rankCard, { pos = UDim2.fromOffset(10, 6), size = UDim2.fromOffset(50, 64), rot = -3, look = { "hood" } })
	UI.text({ Text = "DETECTIVE RANK", FontFace = F.type, TextSize = 12, TextColor3 = C.inkFaint, Position = UDim2.fromOffset(74, 6), Size = UDim2.fromOffset(240, 16), Parent = rankCard })
	local rankName = UI.text({ Text = "…", FontFace = F.type, TextSize = 21, TextColor3 = C.ink, Position = UDim2.fromOffset(74, 22), Size = UDim2.fromOffset(246, 26),
		TextScaled = true, Parent = rankCard })
	UI.new("UITextSizeConstraint", { MaxTextSize = 21, MinTextSize = 14, Parent = rankName })
	local rankLine = UI.text({ Text = "", FontFace = F.hand, TextSize = 14, TextColor3 = C.blue, Position = UDim2.fromOffset(74, 48), Size = UDim2.fromOffset(246, 24),
		TextScaled = true, Parent = rankCard })
	UI.new("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 12, Parent = rankLine })
	UI.text({ Text = "record ›", FontFace = F.hand, TextSize = 17, TextColor3 = C.blue, TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.new(1, -94, 0, 4), Size = UDim2.fromOffset(80, 18), Parent = rankCard })
	-- the whole ID card opens the detective record
	local rankHit = UI.hit({ ZIndex = 20, Parent = rankHolder })
	rankHit.MouseEnter:Connect(function() UI.tween(rankHolder, 0.1, { Rotation = 0 }) end)
	rankHit.MouseLeave:Connect(function() UI.tween(rankHolder, 0.1, { Rotation = 1.2 }) end)
	rankHit.Activated:Connect(function()
		if Progress.isReady() then Record.open(app) end
	end)

	UI.button(root, "← Back", { style = "paper", pos = UDim2.fromOffset(24, 486), size = UDim2.fromOffset(130, 40), textSize = 15,
		onClick = function() app:go("Title") end })

	local area = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 120), Size = UDim2.fromOffset(960, 360), Parent = root })
	local loading = UI.text({ Text = "Opening the files…", FontFace = F.hand, TextSize = 20, TextColor3 = C.paperShade, TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(0, 150), Size = UDim2.new(1, 0, 0, 30), Parent = area })

	--------------------------------------------------------------------
	-- Starting / continuing
	--------------------------------------------------------------------
	local function start(item)
		Progress.clearCase(item.case.id)
		if app:startCase(item.module) then
			app:go("Briefing")
		else
			app:toast("This case file could not be opened.", C.red)
		end
	end

	local function resumeCase(item, rec)
		local ok, restored = app:startCase(item.module, rec.snapshot)
		if not ok then
			app:toast("This case file could not be opened.", C.red)
			return
		end
		if restored then
			app:go(Progress.resumeScreen(rec))
			app:toast(("Welcome back. It is %s, %s."):format(app.state:dayName(), string.lower(app.state:slotName())))
		else
			app:go("Briefing")
			app:toast("Your saved notes could not be read. Starting the case again.", C.red)
		end
	end

	local function confirmRestart(item)
		app:openModal(function(m, close)
			local h, s = UI.indexCard(m, { pos = UDim2.fromOffset(480, 270), anchor = Vector2.new(0.5, 0.5), size = UDim2.fromOffset(460, 220), rot = -1, lineTop = 50, lineGap = 26 })
			UI.pin(h, UDim2.new(0.5, 0, 0, 8))
			UI.text({ Text = "START AGAIN?", FontFace = F.type, TextSize = 19, Position = UDim2.fromOffset(20, 16), Size = UDim2.new(1, -40, 0, 26), Parent = s })
			UI.text({ Text = "Your notes from this case will be thrown away. Solved cases and your rank stay.",
				FontFace = F.hand, TextSize = 18, TextColor3 = C.blue, Position = UDim2.fromOffset(20, 52), Size = UDim2.new(1, -40, 0, 70), Parent = s })
			UI.button(s, "Start again", { pos = UDim2.new(1, -20, 1, -16), anchor = Vector2.new(1, 1), size = UDim2.fromOffset(190, 42), textSize = 15,
				onClick = function()
					close()
					start(item)
				end })
			UI.button(s, "Keep my notes", { style = "paper", pos = UDim2.new(0, 20, 1, -16), anchor = Vector2.new(0, 1), size = UDim2.fromOffset(170, 42), onClick = close })
		end, { closeOnDim = true })
	end

	--------------------------------------------------------------------
	-- Folders
	--------------------------------------------------------------------
	local function buildFolders()
		if not alive then return end
		loading:Destroy()
		local rank, _, solvedCount, total = Progress.rank()
		rankName.Text = UI.upper(rank)
		local points, maxPoints, scored = Progress.totals()
		if scored > 0 then
			rankLine.Text = ("%d of %d cases solved. Score: %d of %d."):format(solvedCount, total, points, maxPoints)
		else
			rankLine.Text = ("%d of %d cases solved."):format(solvedCount, total)
		end
		if Progress.isOnline() then
			sub.Text = "Pick a case. Your progress is saved."
		else
			sub.Text = "Pick a case. Progress is kept until you leave the game."
		end

		local items = CaseList.load(app.casesFolder)
		if #items == 0 then
			UI.text({ Text = "The cabinet is empty.", FontFace = F.hand, TextSize = 20, TextColor3 = C.paperShade, TextXAlignment = Enum.TextXAlignment.Center,
				Position = UDim2.fromOffset(0, 150), Size = UDim2.new(1, 0, 0, 30), Parent = area })
			return
		end
		local solvedIds = {}
		for _, item in items do
			if Progress.solved(item.case.id) then solvedIds[item.case.id] = true end
		end

		local n = #items
		local gap = 28
		local w = math.min(420, math.floor((912 - gap * (n - 1)) / n))
		local x0 = math.floor((960 - (n * w + (n - 1) * gap)) / 2)
		for i, item in items do
			local case = item.case
			local rec = Progress.inProgress(case.id)
			local solved = Progress.solved(case.id)
			local after = item.entry.unlockAfter
			local locked = CaseList.LOCKED and after ~= nil and not solvedIds[after]

			local holder, folder = UI.paper(area, { pos = UDim2.fromOffset(x0 + (i - 1) * (w + gap), 14), size = UDim2.fromOffset(w, 336),
				rot = (i % 2 == 0) and 1.2 or -1.2, color = C.manila })
			local tab = UI.frame({ BackgroundColor3 = C.manila, Position = UDim2.fromOffset(18, -20), Size = UDim2.fromOffset(130, 24), Parent = holder })
			UI.corner(4).Parent = tab
			UI.text({ Text = "CASE No. " .. tostring(case.number or i), FontFace = F.type, TextSize = 13, Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -10, 1, -4), Parent = tab })

			local title = UI.text({ Text = UI.upper(case.title or "Untitled"), FontFace = F.type, TextSize = 26, Position = UDim2.fromOffset(20, 16), Size = UDim2.new(1, -40, 0, 34),
				TextScaled = true, Parent = folder })
			UI.new("UITextSizeConstraint", { MaxTextSize = 26, MinTextSize = 16, Parent = title })
			local q = UI.text({ Text = case.question or "", FontFace = F.hand, TextSize = 18, TextColor3 = C.red, Position = UDim2.fromOffset(20, 52), Size = UDim2.new(1, -40, 0, 44),
				Rotation = -1, TextScaled = true, Parent = folder })
			UI.new("UITextSizeConstraint", { MaxTextSize = 18, MinTextSize = 13, Parent = q })
			local mins = minutesText(case)
			if mins then
				UI.text({ Text = mins, FontFace = F.type, TextSize = 12, TextColor3 = C.inkSoft, Position = UDim2.fromOffset(20, 100), Size = UDim2.new(1, -40, 0, 16), Parent = folder })
			end
			local blurb = UI.text({ Text = case.blurb or "", FontFace = F.serif, TextSize = 14, TextColor3 = C.ink, Position = UDim2.fromOffset(20, 120), Size = UDim2.new(1, -40, 0, 64),
				TextScaled = true, Parent = folder })
			UI.new("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 12, Parent = blurb })

			-- status slip
			local _, slip = UI.paper(folder, { pos = UDim2.fromOffset(16, 192), size = UDim2.new(1, -32, 0, 66), rot = 0.6, color = C.paperWhite, age = false, shadowY = 3 })
			local statusTitle, statusText
			if rec then
				statusTitle = "IN PROGRESS"
				statusText = ("Saved on %s, %s. Clues found: %d."):format(tostring(rec.dayName or "?"), string.lower(tostring(rec.slotName or "?")), tonumber(rec.clues) or 0)
			elseif solved then
				statusTitle = "SOLVED"
				local plays = tonumber(solved.plays) or 1
				local bestRun = type(solved.bestRun) == "table" and solved.bestRun or nil
				if bestRun then
					statusText = ("Best score %d of 100 (%s)%s."):format(tonumber(bestRun.points) or 0, tostring(bestRun.grade or "?"),
						plays > 1 and (", played %d times"):format(plays) or "")
				else
					statusText = plays > 1 and ("Played %d times. Best result:"):format(plays) or "Best result:"
				end
			else
				statusTitle = "NEW CASE"
				statusText = locked and "Solve the earlier case first." or "Not opened yet."
			end
			UI.text({ Text = statusTitle, FontFace = F.type, TextSize = 14, TextColor3 = rec and C.blue or (solved and C.green or C.inkSoft),
				Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 18), Parent = slip })
			local st = UI.text({ Text = statusText, FontFace = F.hand, TextSize = 17, TextColor3 = C.inkSoft, Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -24, 0, 36),
				TextScaled = true, Parent = slip })
			UI.new("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 12, Parent = st })
			if solved then
				st.Size = UDim2.new(0.55, -12, 0, 36)
			end
			if solved then
				-- the best ending as a small stamp
				UI.stamp(slip, tostring(solved.ending or "Solved"), { pos = UDim2.new(1, -12, 0, 10), anchor = Vector2.new(1, 0), rot = -6, size = 14, animate = false,
					color = solved.best and Color3.fromRGB(34, 110, 58) or C.red, z = 5 })
			end
			if after and not solved and not solvedIds[after] and not rec then
				local afterNum = "the first case"
				for _, other in items do
					if other.case.id == after then afterNum = "Case " .. tostring(other.case.number) end
				end
				UI.text({ Text = (locked and "Opens after " or "Best played after ") .. afterNum .. ".", FontFace = F.hand, TextSize = 14, TextColor3 = C.inkSoft,
					Position = UDim2.fromOffset(20, 262), Size = UDim2.new(1, -40, 0, 18), Parent = folder })
			end

			-- buttons
			local bw = math.floor((w - 52) / 2)
			if rec then
				UI.button(folder, "Continue", { pos = UDim2.new(0, 20, 1, -58), size = UDim2.fromOffset(bw, 44), textSize = 16,
					onClick = function() resumeCase(item, rec) end })
				UI.button(folder, "Start again", { style = "paper", pos = UDim2.new(1, -20, 1, -58), anchor = Vector2.new(1, 0), size = UDim2.fromOffset(bw, 44), textSize = 15,
					onClick = function() confirmRestart(item) end })
			else
				UI.button(folder, solved and "Start again" or "Start", { pos = UDim2.new(0, 20, 1, -58), size = UDim2.fromOffset(bw, 44), textSize = 16,
					disabled = locked, onClick = function()
						if locked then return end
						start(item)
					end })
			end
		end
	end

	if Progress.isReady() then
		buildFolders()
	else
		local c = Progress.onReady(function()
			if alive then buildFolders() end
		end)
		if c then table.insert(conns, c) end
	end

	return function()
		alive = false
		for _, c in conns do c:Disconnect() end
	end
end

return CaseSelect
