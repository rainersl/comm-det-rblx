-- Case score (0..100), shown at the end of a case and kept in the detective record.
--   What changed in town: up to 50, for the town outcomes reached
--   How the town is doing: up to 30, from the average of the case's meters
--   Clean investigating:   up to 20, minus hints, wrong objections, unfair links and failed claims
local Score = {}

Score.MAX = 100
Score.PARTS = {
	{ key = "outcomes", label = "What changed in town", max = 50 },
	{ key = "town", label = "How the town is doing", max = 30 },
	{ key = "clean", label = "Clean investigating", max = 20 },
}
Score.HOW = "Up to 50 points for what changed in town, 30 for how the town is doing three months later, "
	.. "and 20 for clean work: every hint, wrong objection or unfair link costs a few."

local function n(v) return tonumber(v) or 0 end

function Score.grade(points)
	points = n(points)
	if points >= 85 then return "A" end
	if points >= 70 then return "B" end
	if points >= 50 then return "C" end
	return "D"
end

-- state: CaseState; out: case.outcome(state); reached / total: town outcomes
function Score.compute(state, out, reached, total)
	local sum, count = 0, 0
	for _, v in (out and out.meters) or {} do
		if type(v) == "number" then
			sum += math.clamp(v, 0, 100)
			count += 1
		end
	end
	local avg = count > 0 and sum / count or 0
	local hints = n(state and state.hintsUsed)
	local wrong = n(state and state.wrongObjections)
	local links = n(state and state.falseLinks)
	local claims = n(state and state.claimFails)

	local parts = {
		outcomes = total > 0 and math.floor(50 * reached / total + 0.5) or 0,
		town = math.floor(avg * 0.3 + 0.5),
		clean = math.max(0, 20 - 3 * hints - 4 * wrong - 3 * links - 2 * claims),
	}
	local points = math.clamp(parts.outcomes + parts.town + parts.clean, 0, Score.MAX)
	return {
		points = points,
		grade = Score.grade(points),
		parts = parts,
		reached = reached,
		total = total,
		hints = hints,
		wrongObjections = wrong,
		falseLinks = links,
		claimFails = claims,
	}
end

-- One line for each part, for the breakdown card
function Score.notes(run)
	local mistakes = {}
	local function add(count, one, many)
		if count > 0 then table.insert(mistakes, count == 1 and one or (count .. " " .. many)) end
	end
	add(n(run.hints), "1 hint", "hints")
	add(n(run.wrongObjections), "1 wrong objection", "wrong objections")
	add(n(run.falseLinks), "1 unfair link", "unfair links")
	add(n(run.claimFails), "1 wrong clue in an interview", "wrong clues in interviews")
	return {
		outcomes = ("%d of %d outcomes reached"):format(n(run.reached), n(run.total)),
		town = "average of the town meters",
		clean = #mistakes == 0 and "no hints, no mistakes" or table.concat(mistakes, ", "),
	}
end

return Score
