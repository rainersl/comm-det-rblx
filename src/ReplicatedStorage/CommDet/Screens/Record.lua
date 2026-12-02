-- Detective record: the player's rank, total score and, for every case, the best and the last result.
-- Opened from the rank card on the case files screen.
local CaseList = require(script.Parent.Parent.CaseList)
local Progress = require(script.Parent.Parent.Systems.Progress)
local Score = require(script.Parent.Parent.Systems.Score)

local Record = {}

local function gradeColor(C, grade)
	if grade == "A" or grade == "B" then return C.green end
	if grade == "C" then return Color3.fromRGB(176, 120, 30) end
	return C.red
end

function Record.open(app)
	local UI = app.UI
	local C, F = UI.C, UI.F
	app:openModal(function(m, close)
		local rank, _, solvedCount, total = Progress.rank()
		local points, maxPoints = Progress.totals()

		UI.text({ Text = "DETECTIVE RECORD", FontFace = F.type, TextSize = 26, TextColor3 = C.paper, Position = UDim2.fromOffset(60, 24), Size = UDim2.fromOffset(600, 32), Parent = m })
		UI.text({ Text = ("Rank: %s. Cases solved: %d of %d. Total score: %d of %d."):format(rank, solvedCount, total, points, maxPoints),
			FontFace = F.hand, TextSize = 20, TextColor3 = C.paperShade, Position = UDim2.fromOffset(60, 60), Size = UDim2.fromOffset(840, 28), Parent = m })

		local items = CaseList.load(app.casesFolder)
		local n = math.max(#items, 1)
		local gap = 24
		local w = math.min(410, math.floor((840 - gap * (n - 1)) / n))
		local x0 = math.floor((960 - (n * w + (n - 1) * gap)) / 2)
		for i, item in items do
			local case = item.case
			local rec = Progress.solved(case.id)
			local best = rec and type(rec.bestRun) == "table" and rec.bestRun or nil
			local last = rec and type(rec.lastRun) == "table" and rec.lastRun or nil
			local _, s = UI.indexCard(m, { pos = UDim2.fromOffset(x0 + (i - 1) * (w + gap), 104), size = UDim2.fromOffset(w, 324),
				rot = (i % 2 == 0) and 0.8 or -0.8, lineTop = 46, lineGap = 30 })
			local title = UI.text({ Text = ("CASE No. %s: %s"):format(tostring(case.number or i), UI.upper(case.title or "Untitled")), FontFace = F.type, TextSize = 17,
				Position = UDim2.fromOffset(20, 16), Size = UDim2.new(1, -40, 0, 24), TextScaled = true, Parent = s })
			UI.new("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 12, Parent = title })

			local lines = {}
			if best then
				local col = gradeColor(C, best.grade)
				UI.text({ Text = "BEST SCORE", FontFace = F.type, TextSize = 12, TextColor3 = C.inkFaint, Position = UDim2.fromOffset(20, 52), Size = UDim2.fromOffset(160, 16), Parent = s })
				local num = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 68), Size = UDim2.fromOffset(200, 44), Parent = s })
				UI.list(Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Bottom).Parent = num
				UI.text({ Text = tostring(tonumber(best.points) or 0), FontFace = F.type, TextSize = 42, TextColor3 = C.ink, TextWrapped = false,
					TextYAlignment = Enum.TextYAlignment.Bottom, Size = UDim2.fromOffset(0, 44), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 1, Parent = num })
				UI.text({ Text = "/ 100", FontFace = F.type, TextSize = 17, TextColor3 = C.inkSoft, TextWrapped = false,
					TextYAlignment = Enum.TextYAlignment.Bottom, Size = UDim2.fromOffset(0, 38), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, Parent = num })
				local ring = UI.frame({ BackgroundTransparency = 1, Position = UDim2.new(1, -78, 0, 56), Size = UDim2.fromOffset(56, 56), Rotation = -6, Parent = s })
				UI.corner(UDim.new(0.5, 0)).Parent = ring
				UI.stroke(col, 3, 0.05).Parent = ring
				UI.text({ Text = tostring(best.grade or Score.grade(best.points)), FontFace = F.type, TextSize = 32, TextColor3 = col,
					TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center, Size = UDim2.fromScale(1, 1), Parent = ring })

				local notes = Score.notes(best)
				table.insert(lines, "Best ending: " .. tostring(rec.ending or best.ending or "?"))
				table.insert(lines, (notes.outcomes:gsub("^%l", string.upper)) .. ".")
				table.insert(lines, (notes.clean:gsub("^%l", string.upper)) .. ".")
				local plays = tonumber(rec.plays) or 1
				if last and plays > 1 then
					table.insert(lines, ("Played %d times. Last score: %d (%s)."):format(plays, tonumber(last.points) or 0, tostring(last.grade or Score.grade(last.points))))
				else
					table.insert(lines, plays > 1 and ("Played %d times."):format(plays) or "Played once.")
				end
			elseif rec then
				table.insert(lines, "Solved before case scores were added. Play it again to get a score.")
				table.insert(lines, "Best ending: " .. tostring(rec.ending or "?"))
				local plays = tonumber(rec.plays) or 1
				table.insert(lines, plays > 1 and ("Played %d times."):format(plays) or "Played once.")
			else
				table.insert(lines, "Not solved yet.")
				table.insert(lines, "Finish the case to get a score.")
			end

			local list = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(20, best and 124 or 60), Size = UDim2.new(1, -40, 0, 190), Parent = s })
			UI.list(nil, 6).Parent = list
			for k, line in lines do
				local t = UI.text({ Text = line, FontFace = k == 1 and F.serifBold or F.serif, TextSize = 16, TextColor3 = C.ink, LayoutOrder = k,
					Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LineHeight = 1.05, Parent = list })
				if not best and not rec then t.TextColor3 = C.inkSoft end
			end
		end

		UI.text({ Text = Score.HOW, FontFace = F.hand, TextSize = 20, TextColor3 = C.paperShade, Position = UDim2.fromOffset(60, 436), Size = UDim2.fromOffset(716, 60), Parent = m })
		UI.button(m, "Close", { style = "paper", pos = UDim2.fromOffset(790, 480), size = UDim2.fromOffset(130, 42), textSize = 15, onClick = close })
	end, { closeOnDim = true, dim = 0.1 })
end

return Record
