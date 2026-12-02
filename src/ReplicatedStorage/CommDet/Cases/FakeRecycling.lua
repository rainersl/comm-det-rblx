-- Case 02: Up in Smoke (fake recycling)
-- All case content lives here; it runs on the same screens as Case 01.
-- The only case-specific code is the hands-on tracker (Screens/Tracker + Art/YardScene,
-- Art/RouteMap, Art/QuarryScene), which reads Case.tracker at the bottom of this file.
--
-- Text parts: plain text = string; tappable phrase = { "text", clue = "id" }
-- or { "text", decoy = "id" } (looks suspicious, but is not a problem).
-- Every clue, decision and outcome is tagged with the UN SDG targets it supports
-- (internal only: never shown in the game).

local Case = {}

Case.id = "fake_recycling"
Case.number = "02"
Case.title = "Up in Smoke"
Case.town = "Vecupe"
Case.river = "Dzirnupe"
Case.question = "Where does Vecupe's sorted plastic really go?"

-- Case-select card, clock, field-work counter and map help (Contract 1)
Case.minutes = 15
Case.blurb = "Vecupe sorts every bottle, and the recycling company says it recycles them all. So why do some mornings smell of burnt plastic? Hide a tracker and find out."
Case.time = {
	days = 2,
	slots = { "Morning", "Afternoon", "Evening", "Night" },
	dayNames = { "Wednesday", "Thursday" },
	deadline = "Council vote: Friday, 10:00",
	timeUpToast = "Friday, 9:00. The council meets in one hour.",
	reportHeader = "FRIDAY, 9:00. SEND YOUR REPORT",
}
Case.kits = { count = 2, label = "TRACKERS" }
Case.mapNote = "Tap a place to visit it. The round dots are field work: hide a tracker at the sorting yard, then read its signal at the Bureau. A tracker reports only after its bundle has moved."
Case.mapTutorial = "The newspaper and the town chat are already on your case board. And remember: a tracker needs a night."

------------------------------------------------------------------------
-- UN Sustainable Development Goals used in this case (official target wording).
-- Three goals: SDG 3, 12 and 16. Shown nowhere in the game itself.
------------------------------------------------------------------------
Case.sdgs = {
	["3.9"] = { goal = "Good Health and Well-being", text = "Substantially reduce the number of deaths and illnesses from hazardous chemicals and air, water and soil pollution and contamination." },
	["12.5"] = { goal = "Responsible Consumption and Production", text = "Substantially reduce waste generation through prevention, reduction, recycling and reuse." },
	["12.6"] = { goal = "Responsible Consumption and Production", text = "Encourage companies to adopt sustainable practices and to integrate sustainability information into their reporting." },
	["12.8"] = { goal = "Responsible Consumption and Production", text = "Ensure that people everywhere have the relevant information and awareness for sustainable development." },
	["16.3"] = { goal = "Peace, Justice and Strong Institutions", text = "Promote the rule of law and ensure equal access to justice for all." },
	["16.5"] = { goal = "Peace, Justice and Strong Institutions", text = "Substantially reduce corruption and bribery in all their forms." },
	["16.6"] = { goal = "Peace, Justice and Strong Institutions", text = "Develop effective, accountable and transparent institutions at all levels." },
	["16.7"] = { goal = "Peace, Justice and Strong Institutions", text = "Ensure responsive, inclusive, participatory and representative decision-making at all levels." },
	["16.10"] = { goal = "Peace, Justice and Strong Institutions", text = "Ensure public access to information and protect fundamental freedoms." },
}
Case.sdgOrder = { "3.9", "12.5", "12.6", "12.8", "16.3", "16.5", "16.6", "16.7", "16.10" }

------------------------------------------------------------------------
-- Characters (look = silhouette details on the polaroid)
------------------------------------------------------------------------
Case.characters = {
	chief = { name = "Chief Dūmiņš", full = "Chief Inspector Dūmiņš", role = "Head of the Bureau", look = { "fedora" } },
	gundars = { name = "Mr Vītols", full = "Gundars Vītols", role = "Director, SIA Eko Aprite", look = { "tie" } },
	oskars = { name = "Oskars", full = "Oskars Liepiņš", role = "Forklift driver at the sorting point", look = { "cap", "headphones" } },
	ilmars = { name = "Mr Krauklis", full = "Ilmārs Krauklis", role = "Head of Town Services, town hall", look = { "glasses", "tie" } },
	sanita = { name = "Sanita", full = "Sanita Kalēja", role = "School nurse, Vecupe Primary School", look = { "bun" } },
	lawyer = { name = "Mr Krūmiņš", full = "Kārlis Krūmiņš", role = "Lawyer for Eko Aprite", look = { "glasses", "tie" } },
	chair = { name = "The Chair", full = "Daina Lāce, council chair", role = "Chair of Vecupe town council", look = { "bun", "glasses" } },
}

------------------------------------------------------------------------
-- Briefing
------------------------------------------------------------------------
Case.briefing = {
	{ who = "narr", text = "March. The snow had gone, and Vecupe had a new habit: washing its yoghurt cups." },
	{ who = "narr", text = "Since the river case, the whole town sorts. Green bins on every corner. Green trucks every morning." },
	{ who = "chief", text = "Cadet. On Friday the council renews the waste contract with Eko Aprite. Five more years." },
	{ who = "chief", text = "The company says every piece of sorted plastic is recycled. The nurse at the primary school says some mornings her corridor smells of burnt plastic." },
	{ who = "chief", text = "Both can't be true. Find out where the plastic really goes." },
	{ who = "chief", text = "You have two days and two trackers. A tracker needs a night to tell its story, so hide it on Wednesday. On Thursday it's too late." },
	{ who = "chief", text = "Same rule as in the autumn: facts, not rumours." },
}

------------------------------------------------------------------------
-- Town map (coordinates inside the 690 x 516 map; the same Vecupe as in Case 01)
-- open = time slots when the place is open (1 Morning, 2 Afternoon, 3 Evening, 4 Night)
------------------------------------------------------------------------
Case.riverPath = {
	Vector2.new(165, -10), Vector2.new(185, 70), Vector2.new(235, 145), Vector2.new(325, 200),
	Vector2.new(430, 218), Vector2.new(520, 262), Vector2.new(600, 300), Vector2.new(700, 318),
}

Case.landmarks = {
	{ kind = "plant", x = 312, y = 96, label = "Zaļā Druva plant" },
	{ kind = "yard", x = 352, y = 296, w = 96, h = 52 },
	{ kind = "school", x = 250, y = 416 },
	{ kind = "quarry", x = 92, y = 396, label = "old sand quarry" },
	{ kind = "label", x = 636, y = 420, label = "to Rudzava →", size = 14 },
}

Case.locations = {
	{ id = "office", name = "Bureau office", x = 628, y = 462, open = { 1, 2, 3, 4 },
		desc = "Your desk and the case board. The tracker app runs on the laptop." },
	{ id = "company", name = "Eko Aprite office", x = 286, y = 318, open = { 1, 2 }, witness = "gundars",
		desc = "A container office at the sorting point. The director is in during office hours." },
	{ id = "bay", name = "Loading area", x = 428, y = 318, open = { 2, 3, 4 }, witness = "oskars",
		desc = "Behind the sheds, where the forklift loads the trucks. Oskars works the late shifts." },
	{ id = "hall", name = "Town hall", x = 410, y = 418, open = { 1, 2 }, witness = "ilmars",
		desc = "The Town Services Department checks the waste contract. Mr Krauklis signs the monthly reports." },
	{ id = "school", name = "Vecupe Primary School", x = 250, y = 440, open = { 1, 2 }, witness = "sanita",
		desc = "The school at the edge of the pine forest. The nurse keeps a log of every cough." },
}

-- Field work (opens Screens/Tracker). The engine adds { site, night, slot, day } to args.
Case.fieldSites = {
	{ id = "bales", name = "Sorting yard", title = "Sorting yard: hide a tracker", x = 352, y = 296,
		desc = "Bundles of sorted waste wait here for the trucks. A tracker hidden inside a bundle shows where it really goes.",
		action = "Hide a tracker in a bundle", screen = "Tracker", cost = 1, uses = "kits", args = { mode = "plant" } },
	{ id = "signal", name = "Tracker signal", title = "Tracker signal: your desk", x = 566, y = 462,
		desc = "The tracker app on your laptop. A hidden tracker reports its route once its bundle has moved.",
		action = "Read the tracker signal", screen = "Tracker", cost = 0, args = { mode = "trace" } },
}

------------------------------------------------------------------------
-- Clues. kind: "fact", "problem" or "rumour". sdg = targets the clue relates to.
-- link = draws a red thread on the case board between two items.
------------------------------------------------------------------------
Case.clues = {
	-- E1 newspaper
	c_100 = { kind = "problem", sdg = { "12.6" }, title = "\"100% of plastic is recycled\"",
		note = "A big round number from the company itself. Who counted, and where?",
		learn = "Greenwashing: making a company look more environmentally friendly than it really is, using big claims that nobody has checked." },

	-- E2 town chat
	c_smell = { kind = "problem", sdg = { "3.9" }, title = "Burnt plastic smell at school",
		note = "Third smoky morning this month, right where the children are.", link = { "E2", "sanita" } },
	c_night_truck = { kind = "problem", sdg = { "12.5" }, title = "Night truck on the forest road",
		note = "After eleven, on the forest road. The recycling plant is the other way.", link = { "E2", "oskars" } },
	c_rumour = { kind = "rumour", sdg = { "16.3" }, title = "Rumour: \"it's the caretaker\"",
		note = "Unproven. Blaming the school caretaker could hurt an innocent man. Find evidence or drop it.",
		learn = "An accusation without evidence is not a fact. Fair justice means checking before blaming." },

	-- E3 company leaflet
	c_label = { kind = "problem", sdg = { "12.6", "12.8" }, title = "The eco-label is home-made",
		note = "\"Aprite 100\" was created and awarded by Eko Aprite itself. Nobody independent ever checked it.", link = { "E3", "gundars" },
		learn = "Eco-label: a mark that says a product or service is better for the environment. A real one is checked by an independent body, not by the company that wears it." },

	-- E4 acceptance report
	c_gap = { kind = "problem", sdg = { "12.5" }, title = "72 tonnes of plastic missing",
		note = "86 tonnes collected in February, 14 delivered to the recycling plant. Where is the rest?", link = { "E4", "gundars" },
		learn = "Mass balance: what goes in must come out somewhere. If 86 tonnes are collected and only 14 arrive, 72 tonnes went somewhere else." },
	c_novisit = { kind = "problem", sdg = { "16.6" }, title = "Signed without a single visit",
		note = "The town's own report: site visits this month, none. Who checks the checker?", link = { "E4", "ilmars" } },

	-- E5 night crew chat (from Oskars)
	c_usual = { kind = "problem", sdg = { "12.5" }, title = "Boss: \"Not to Rudzava\"",
		note = "The director's own words to the night crew about pile 2.", link = { "E5", "E6" } },
	c_envelope = { kind = "problem", sdg = { "16.5" }, title = "\"Envelope as usual, €800\"",
		note = "Krauklis signs the report on Friday, and an envelope is waiting for him.", link = { "E5", "ilmars" },
		learn = "Bribery: paying an official to do, or not to do, their job. Here: money for a signature without a check." },

	-- Tracker (Screens/Tracker)
	c_night_run = { kind = "problem", sdg = { "12.5" }, title = "The plastic leaves at 23:10",
		note = "Five hours after the gate is locked, the bundle starts to move. Daytime work does not hide in the dark.", link = { "E6", "oskars" } },
	c_quarry = { kind = "problem", sdg = { "12.5", "3.9" }, title = "The bundle ended in the quarry",
		note = "It turned off the Rudzava road into the forest and stopped at the old sand quarry. Last signal 01:32, at 74 °C.", link = { "E6", "gundars" },
		learn = "Burning plastic in the open releases soot and toxic gases. Sorted waste only helps if someone checks where it ends up." },
	c_paper_ok = { kind = "fact", sdg = { "16.3" }, title = "Cardboard really is recycled",
		note = "The control tracker went straight to the cardboard mill. Blame stays where the evidence is." },

	-- Interviews
	c_cough = { kind = "problem", sdg = { "3.9" }, title = "Children cough on smoky days",
		note = "Sanita's log: eleven children coughing last Tuesday, three needed their inhalers.", link = { "sanita", "E6" } },
	c_burn = { kind = "problem", sdg = { "12.5", "3.9" }, title = "Worker: it burns in the quarry",
		note = "Oskars: two or three nights a week pile 2 goes to the old sand quarry. They burn what burns and bury the rest.", link = { "oskars", "E6" } },
	c_admit = { kind = "problem", sdg = { "12.6" }, title = "Director: \"some go elsewhere\"",
		note = "Not 100% after all. He calls it a tiny share. The numbers call it 72 tonnes.", link = { "gundars", "E4" } },

	-- Phone
	c_bribe = { kind = "problem", sdg = { "16.5" }, title = "A prize for looking away",
		note = "A \"Green Partner\" award and €1,500 if the Bureau stops digging. Saved as evidence.", link = { "gundars", "E3" } },
}

Case.decoys = {
	d_sorting = { note = "Good news, not a clue. The people of Vecupe are doing their part." },
	d_wash = { note = "Ieva does everything right. Whether the company does is another question." },
	d_containers = { note = "A plain number that anyone can count. Nothing wrong here." },
	d_green = { note = "Green paint is not a crime. Claims are what you check." },
	d_cardboard = { note = "41 tonnes in, 40 tonnes out. The cardboard numbers match." },
	d_coffee = { note = "Just coffee. Night shifts need it too." },
}

------------------------------------------------------------------------
-- Evidence documents (kinds used: news, chat, doc)
------------------------------------------------------------------------
Case.evidence = {
	{
		id = "E1", kind = "news", label = "Vecupes Ziņas", short = "News",
		board = { x = 22, y = 74, w = 150, h = 112, rot = -3 },
		masthead = "VECUPE NEWS, Wednesday, 10 March",
		headline = "Vecupe sorts, Eko Aprite recycles",
		paragraphs = {
			{ "Five months after the river scandal, Vecupe has turned green. Residents say ", { "sorting has doubled since the autumn", decoy = "d_sorting" }, "." },
			{ "Waste contractor SIA Eko Aprite says that ", { "100% of Vecupe's sorted plastic is recycled", clue = "c_100" }, ". The town pays the company €95 for every tonne it collects." },
			{ "On Friday the council votes on renewing the contract for five years. The meeting is open to the public." },
		},
	},
	{
		id = "E2", kind = "chat", label = "Town chat", short = "Chat",
		board = { x = 196, y = 40, w = 138, h = 160, rot = 2 },
		chatTitle = "Vecupe Neighbours", chatSub = "431 members", dayLabel = "Tuesday, 9 March",
		messages = {
			{ from = "Dace", time = { "06.48" }, parts = { "That ", { "burnt plastic smell by the school", clue = "c_smell" }, " again. Third morning this month." } },
			{ from = "Māris", time = { "07.05" }, parts = { "A ", { "heavy truck on the forest road after eleven", clue = "c_night_truck" }, " last night. Who drives into the forest at night?" } },
			{ from = "Ieva", time = { "07.20" }, parts = { "At least our plastic gets recycled now. ", { "I wash every yoghurt cup!", decoy = "d_wash" } } },
			{ from = "Guntis", time = { "07.31" }, parts = { "Everybody knows ", { "the school caretaker burns rubbish", clue = "c_rumour" }, " in the boiler." } },
		},
	},
	{
		id = "E3", kind = "doc", label = "Eko Aprite leaflet", short = "Leaflet", hidden = true,
		board = { x = 362, y = 70, w = 138, h = 118, rot = -2 },
		paperColor = Color3.fromRGB(220, 236, 216),
		docTitle = "EKO APRITE: YOUR BOTTLE COMES BACK",
		paragraphs = {
			{ "You sort it, we close the circle. ", { "Our 212 containers", decoy = "d_containers" }, " and ", { "our green trucks", decoy = "d_green" }, " serve every street in Vecupe." },
			{ "Every truck proudly carries the Aprite 100 eco-label: one hundred per cent recycled, zero per cent wasted." },
			{ "Small print: the Aprite 100 mark is ", { "created and awarded by SIA Eko Aprite", clue = "c_label" }, "." },
		},
	},
	{
		id = "E4", kind = "doc", label = "Monthly check report", short = "Report", hidden = true,
		board = { x = 526, y = 40, w = 118, h = 108, rot = 3 },
		docTitle = "VECUPE TOWN SERVICES: MONTHLY CHECK REPORT, FEBRUARY 2027",
		header = { { "Contract:", "Waste collection, SIA Eko Aprite" }, { "Signed:", "I. Krauklis, head of department" } },
		paragraphs = {
			{ "Sorted plastic collected in Vecupe: 86 tonnes. Delivered to the recycling plant in Rudzava: ", { "14 tonnes", clue = "c_gap" }, "." },
			{ "Cardboard collected: 41 tonnes. ", { "Delivered to the cardboard mill: 40 tonnes", decoy = "d_cardboard" }, "." },
			{ "Site visits by the department this month: ", { "none", clue = "c_novisit" }, ". Result: service delivered in full. Payment approved." },
		},
	},
	{
		id = "E5", kind = "chat", label = "Night crew chat", short = "Night chat", hidden = true,
		board = { x = 24, y = 206, w = 140, h = 150, rot = 2 },
		chatTitle = "EA Night Crew", chatSub = "SIA Eko Aprite, work chat", dayLabel = "Screenshot from a worker",
		messages = {
			{ from = "G. Vītols", time = { "16.02" }, parts = { "Pile 2 goes out tonight after 23. ", { "Not to Rudzava. The usual place.", clue = "c_usual" } } },
			{ from = "Aivars", time = { "16.05" }, parts = { "Understood. ", { "Bring coffee for the night shift.", decoy = "d_coffee" } } },
			{ from = "G. Vītols", time = { "16.09" }, parts = { "Krauklis signs on Friday. ", { "Envelope as usual, €800.", clue = "c_envelope" } } },
		},
	},
	{
		id = "E6", kind = "doc", label = "Tracker route log", short = "Route", hidden = true,
		board = { x = 396, y = 206, w = 128, h = 104, rot = -3 },
		paperColor = Color3.fromRGB(226, 232, 238),
		docTitle = "BUREAU TRACKER: ROUTE LOG",
		header = { { "Hidden in:", "plastic bundle EA-0417, pile 2" }, { "Sealed by:", "the investigator who hid it" } },
		paragraphs = {
			{ "23:10. ", { "The bundle leaves the yard", clue = "c_night_run" }, " on a truck, five hours after the gate was locked." },
			{ "23:27. At the Rudzava road the truck turns west, onto the forest road. Rudzava is to the east." },
			{ "23:48. ", { "It stops at the old sand quarry", clue = "c_quarry" }, " and does not move again. Last signal 01:32, tracker temperature 74 °C." },
		},
	},
}

------------------------------------------------------------------------
-- Witnesses. topics: questions. claim: a statement you can disprove with evidence.
-- gives = clue; reveal = evidence id; requires = clue that must be found first
------------------------------------------------------------------------
Case.witnessOrder = { "gundars", "oskars", "ilmars", "sanita" }

Case.witnesses = {
	gundars = {
		intro = "A container office at the sorting point. Green carpet, green mugs, a green glass trophy on the shelf.",
		opening = "The Bureau! Fine work on the river last autumn. Sit, sit. We are on the same side, you and I: the planet's.",
		topics = {
			{ ask = "How much of Vecupe's plastic is recycled?", lines = {
				"All of it. One hundred per cent. It says so on every truck.",
				{ who = "narr", text = "He pushed a glossy leaflet across the desk." },
			}, reveal = "E3" },
			{ ask = "Where do the plastic bundles go?", claim = {
				text = "To the recycling plant in Rudzava. Every bundle. Every single one.",
				accepts = { "c_quarry", "c_gap" },
				success = {
					{ who = "narr", text = "I put it in front of him. He read it slowly, like a bill." },
					"…Some loads are too dirty to recycle. Now and then they go… elsewhere. It's a tiny share.",
					{ who = "narr", text = "A tiny share. I thought about seventy-two tonnes." },
				},
				gives = "c_admit",
				fail = "Yard gossip? Bring me something real.",
			} },
			{ ask = "Do your trucks drive at night?", claim = {
				text = "Never. Our drivers finish at six. Ask anyone.",
				accepts = { "c_night_truck", "c_night_run", "c_quarry" },
				success = {
					{ who = "narr", text = "I showed him. He straightened the trophy on the shelf." },
					"…A late delivery, once in a while. Rudzava has a night gate.",
					{ who = "narr", text = "Rudzava is to the east. The forest road goes west." },
				},
				fail = "That has nothing to do with my trucks.",
			} },
		},
	},
	oskars = {
		intro = "The loading area behind the sheds. A forklift ticks as it cools. Oskars wipes his hands and looks over my shoulder, not at me.",
		opening = "I just load what they tell me to load. Bundles on, bundles off.",
		topics = {
			{ ask = "Which bundles go where?", lines = {
				"Pile 1 is cardboard. The mill truck comes every morning at ten.",
				"Pile 2 is plastic. That one goes… when the boss says.",
			} },
			{ ask = "Is there a night shift?", claim = {
				text = "No. No night shift. We lock the gate at six.",
				accepts = { "c_night_truck", "c_night_run", "c_quarry" },
				success = {
					{ who = "narr", text = "He read it twice. Then he checked that the shed door was shut." },
					"All right. Two, three nights a week. A truck takes pile 2 into the forest, to the old sand quarry. They burn what burns and bury the rest.",
					"My little sister goes to that school. I can't keep loading it.",
				},
				gives = "c_burn",
				fail = "That proves nothing. I told you, we lock up at six.",
			} },
			{ ask = "Can you prove it?", requires = { "c_burn" }, lines = {
				"I took a screenshot of the night crew chat. If they learn it was me, I'm finished here.",
				{ who = "narr", text = "He sent me the picture, then deleted it from his phone." },
				"And if you want to see it with your own eyes: put a tracker in a bundle from pile 2 before tonight. Push it in deep, or the forklift clamp squeezes it out.",
			}, reveal = "E5", trigger = "whistle" },
		},
	},
	ilmars = {
		intro = "Third floor of the town hall. A tidy desk, a rubber stamp, a stack of reports that are all the same thickness.",
		opening = "The waste contract? The best-run contract in town. I sign the reports myself.",
		topics = {
			{ ask = "May I see the latest monthly check report?", lines = {
				"A public document. Here: February. Everything in order, as always.",
				{ who = "narr", text = "He did not look at the page as he handed it over." },
			}, reveal = "E4" },
			{ ask = "How do you check the company's work?", claim = {
				text = "I inspect the sorting point every month before I sign. Personally.",
				accepts = { "c_novisit" },
				success = {
					{ who = "narr", text = "I pointed at his own report. Site visits this month: none." },
					"…The numbers come from the company. They are professionals. Why would I drive out there every month?",
					{ who = "narr", text = "Because that is the job, I thought. I didn't say it." },
				},
				fail = "I don't see what that has to do with my inspections.",
			} },
			{ ask = "Do you get anything from Eko Aprite?", claim = {
				text = "Nothing. Not a cent. I am a public servant.",
				accepts = { "c_envelope" },
				success = {
					{ who = "narr", text = "I read him one line from the night crew chat. Envelope as usual." },
					"…That is a private joke between colleagues. You can't prove what was in any envelope.",
					{ who = "narr", text = "He didn't ask which envelope. He already knew." },
				},
				fail = "I told you. Nothing.",
			} },
		},
	},
	sanita = {
		intro = "The nurse's room at Vecupe Primary School. A row of small chairs, a box of inhalers with names on them.",
		opening = "You're the river people. Good. Maybe you can tell me why my corridor is full of coughing children.",
		topics = {
			{ ask = "What is happening to the children?", lines = {
				"Some mornings the yard smells like a melted bucket. By ten o'clock I have a queue at my door.",
				"Last Tuesday: eleven children coughing, three needed their inhalers. I write it all down.",
			}, gives = "c_cough" },
			{ ask = "Where does the smoke come from?", claim = {
				text = "Garden fires, I think. People burn leaves every spring. It must be the neighbours.",
				accepts = { "c_quarry", "c_burn" },
				success = {
					{ who = "narr", text = "I showed her where the night truck goes." },
					"The old quarry? That is six hundred metres from our sports field. When the wind comes from the forest…",
					"Then it isn't leaves. Leaves don't make children reach for inhalers.",
				},
				fail = "I don't see how that explains the smoke.",
			} },
			{ ask = "What would help the parents?", lines = {
				"A straight answer. Is the air safe or not? What do we do on a smoky morning?",
				"And put it on paper, on the school door. Not every grandparent reads the town chat.",
			} },
		},
	},
}

------------------------------------------------------------------------
-- Phone messages: arrive when you return to the map. Each choice has consequences.
-- when(state) decides when the message arrives.
------------------------------------------------------------------------
Case.phone = {
	{
		id = "bribe", from = "gundars", sdg = { "16.5" },
		when = function(s) return s.visited.gundars == true end,
		text = "A pleasure today. Eko Aprite wants to give your Bureau our Green Partner award at Friday's meeting, with a €1,500 prize. Partners trust each other, of course. No need to dig through our bundles.",
		choices = {
			{ text = "Accept the award.", effect = { decision = "accepted" } },
			{ text = "No, thank you.", effect = { decision = "declined", justice = 5 } },
			{ text = "No. And I'm keeping this message as evidence.", effect = { decision = "saved", justice = 15, clue = "c_bribe" } },
		},
		timeout = { decision = "ignored" },
	},
	{
		id = "whistle", from = "oskars", sdg = { "16.10" },
		when = function(s) return s.revealed.E5 == true end,
		text = "The boss is asking who talked to the Bureau. If my name comes out, I lose my job. What will you do with the screenshot?",
		choices = {
			{ text = "You stay anonymous. It goes through the official whistleblower channel.", effect = { decision = "protected", trust = 10 } },
			{ text = "People should know your name. You're a hero!", effect = { decision = "exposed", trust = -10 } },
			{ text = "Sorry, without your name nobody will believe it.", effect = { decision = "exposed", trust = -10 } },
		},
		timeout = { decision = "ignored" },
	},
	{
		id = "school", from = "sanita", sdg = { "3.9" },
		when = function(s) return s:timeIndex() >= 5 end,
		text = "It's Sanita, the school nurse. The yard smells of burnt plastic again this morning. Sports day starts at eleven, outside. What do I tell the head teacher?",
		choices = {
			{ text = "Move it indoors and keep the windows shut until the air is checked.", effect = { decision = "warned", safety = 25 } },
			{ text = "It's probably nothing. Let them run.", effect = { decision = "reassured", safety = -25 } },
			{ text = "That's a question for the council, not for me.", effect = { decision = "deflected", safety = -5 } },
		},
		timeout = { decision = "ignored", safety = -10 },
	},
}

------------------------------------------------------------------------
-- Report: key evidence and which institutions receive it
------------------------------------------------------------------------
Case.reportKey = {
	{ id = "c_quarry", label = "Where the plastic really goes" },
	{ id = "c_gap", label = "The missing tonnes" },
	{ id = "c_night_run", label = "Why nobody saw it", any = { "c_night_run", "c_night_truck", "c_burn" } },
	{ id = "c_cough", label = "Harm to people", any = { "c_cough", "c_smell" } },
	{ id = "c_novisit", label = "Who signed without looking" },
	{ id = "c_envelope", label = "Who was paid to look away" },
	{ id = "c_label", label = "The company's green claims", any = { "c_label", "c_100" } },
	{ id = "c_paper_ok", label = "A fair check: the control" },
}
Case.reportEnough = 6

Case.institutions = {
	{ id = "vvd", name = "State Environmental Service (VVD)", does = "Investigates illegal dumping and burning of waste.", good = true, sdg = { "12.5" } },
	{ id = "knab", name = "Corruption Prevention and Combating Bureau (KNAB)", does = "Investigates bribery of public officials.", good = true, needs = "c_envelope", sdg = { "16.5" } },
	{ id = "health", name = "Health Inspectorate", does = "Can measure the air by the school and warn the public.", good = true, sdg = { "3.9" } },
	{ id = "ptac", name = "Consumer Rights Protection Centre (PTAC)", does = "Acts against misleading green claims and fake eco-labels.", good = true, needs = "c_label", sdg = { "12.6" } },
	{ id = "hotline", name = "Eko Aprite's own Green Hotline", does = "The company reads it first, and has time to tidy up.", good = false },
}

-- Statement to residents at the hearing (text blocks)
Case.notice = {
	tab = "Statement to residents",
	template = "{found} {action} {who} {where}",
	slots = {
		{ id = "found", label = "What we found", fact = true, options = {
			{ text = "A tracker hidden in a bundle of sorted plastic went to the old sand quarry at night, not to the recycling plant.", q = "clear", requires = { "c_quarry" } },
			{ text = "Of 86 tonnes of sorted plastic collected in February, only 14 reached the recycling plant.", q = "clear", requires = { "c_gap" } },
			{ text = "Eko Aprite is poisoning our children!", q = "panic", why = "Loud, but not precise. Panic makes people stop listening." },
			{ text = "Something may be wrong with the recycling.", q = "vague", why = "Residents can already smell that. What did you find?" },
		} },
		{ id = "action", label = "What to do now", fact = true, options = {
			{ text = "On a morning that smells of smoke, keep children indoors with the windows shut. And please keep sorting: it still matters.", q = "clear", requires = { "c_cough" } },
			{ text = "Take care, everyone.", q = "vague", why = "Care how? People need a concrete action." },
			{ text = "There is no point in sorting your waste any more.", q = "wrong", why = "Sorting still matters. The cardboard is recycled, and the plastic can be too, once somebody checks." },
		} },
		{ id = "who", label = "Who is acting", fact = true, options = {
			{ text = "Our evidence has gone to the institutions that can inspect, measure and investigate.", q = "clear" },
			{ text = "Mr Vītols and Mr Krauklis belong in prison.", q = "accusation", why = "Only a court can decide that. Unproven verdicts hurt your case." },
			{ text = "We'll see what happens.", q = "vague", why = "Nobody trusts a plan with no owner." },
		} },
		{ id = "where", label = "Where to get updates", options = {
			{ text = "Updates every Friday on the council website, the library notice board and the school door.", q = "clear" },
			{ text = "Follow the Bureau online for updates.", q = "exclusive", why = "Not every grandparent at the school gate is online. Information must reach everyone." },
			{ text = "Check the town chat.", q = "vague", why = "The town chat is where the caretaker rumour started." },
		} },
	},
}

------------------------------------------------------------------------
-- Council hearing on the waste contract. counters = clue ids that disprove the statement.
-- truthful = true: objecting is a mistake (the statement is correct).
------------------------------------------------------------------------
Case.hearing = {
	start = 30,
	needed = 60,
	header = "VECUPE TOWN COUNCIL: WASTE CONTRACT",
	voteQuestion = "Renew the town's waste contract with SIA Eko Aprite for five years?",
	outcomeLabels = { stopped = "Contract suspended", passed = "Contract renewed" },
	voteSpeaker = "chair",
	savedAfter = "ilmars", -- the "saved" event is played after this speaker's statement
	noticeIntro = "Parents, grandparents and pupils fill the back rows. Build a statement they can act on.",
	statements = {
		{ who = "lawyer", text = "Every bundle of Vecupe's sorted plastic is delivered to the recycling plant in Rudzava.",
			counters = { "c_quarry", "c_gap", "c_usual", "c_admit", "c_burn" }, sdg = { "12.5" },
			win = "Most of it never reached Rudzava. It left the yard at night, for the old sand quarry." },
		{ who = "lawyer", text = "The town itself checks our work and signs for it every month.",
			counters = { "c_novisit", "c_envelope" }, sdg = { "16.6" },
			win = "Signed, yes. Checked, no. A signature without a visit is not an inspection." },
		{ who = "lawyer", text = "Eko Aprite delivers Vecupe's cardboard to the cardboard mill.", truthful = true,
			lose = "That is true: the cardboard numbers match. Objecting to facts makes you look unfair." },
		{ who = "lawyer", text = "Nobody has been harmed. A smell is not an illness.",
			counters = { "c_cough" }, sdg = { "3.9" },
			win = "The school nurse's log: eleven children coughing on one smoky morning, three of them on inhalers." },
		{ who = "ilmars", text = "I have never taken anything from Eko Aprite.",
			counters = { "c_envelope" }, sdg = { "16.5" },
			win = "The night crew chat: \"Krauklis signs on Friday. Envelope as usual, €800.\"" },
		{ who = "gundars", text = "Our Aprite 100 mark is a certified eco-label. It is on every truck.",
			counters = { "c_label" }, sdg = { "12.6" },
			win = "Certified by whom? The small print says the company created the label and awarded it to itself." },
	},
	-- Extra events depending on your phone decisions
	events = {
		accepted = { who = "lawyer", text = "Before we continue: this week the Bureau accepted our Green Partner award and its €1,500 prize. Here is the signed receipt.", trust = -45 },
		saved = { who = "you", text = "Eko Aprite offered our Bureau an award and €1,500 to stop looking at its bundles. Here is the message.", trust = 10 },
	},
}

------------------------------------------------------------------------
-- Ending screen (Contract 1): meters, illustration and the "What changed in Vecupe" list.
-- key = the outcome key in Case.outcome(...).reached (internal target ids, never shown in the game)
------------------------------------------------------------------------
Case.ending = {
	meters = {
		{ key = "air", label = "Air" },
		{ key = "justice", label = "Justice" },
		{ key = "safety", label = "Safety" },
		{ key = "trust", label = "Trust" },
	},
	art = "forest",
	best = "Clear Skies",
	outcomes = {
		{ key = "12.5", label = "Night runs to the quarry stopped", how = "Prove where the plastic goes with a tracker, send it to the State Environmental Service, and win the vote." },
		{ key = "12.5b", label = "Sorted plastic really recycled", how = "Find the missing tonnes in the monthly check report and stop the contract, so the town pays for what is recycled, not for what is collected." },
		{ key = "3.9", label = "Children breathe clean air", how = "Tell the school to keep children indoors on smoky mornings, and warn residents clearly." },
		{ key = "3.9b", label = "The smoke was measured", how = "Get the school nurse's numbers and send the case to the Health Inspectorate." },
		{ key = "12.6", label = "Home-made eco-label exposed", how = "Find who awarded the Aprite 100 label, and send it to the Consumer Rights Protection Centre." },
		{ key = "12.8", label = "Residents got clear information", how = "Tell residents what you found and what to do, calmly and precisely." },
		{ key = "16.5", label = "Bribe reported, award refused", how = "Find the envelope message, refuse the company's award and send the case to KNAB." },
		{ key = "16.6", label = "The town checks before it signs", how = "Show that the report was signed without a visit, with 72 tonnes missing." },
		{ key = "16.3", label = "Blame kept where the proof is", how = "Run a control: check that the cardboard really is recycled. And don't call anyone guilty before a court does." },
		{ key = "16.10", label = "The source stayed safe", how = "Use the night crew screenshot, and keep Oskars's name out of it." },
		{ key = "16.7", label = "The town decided together", how = "Win the room's trust at the hearing and make updates reach everyone." },
	},
}

------------------------------------------------------------------------
-- Outcome after three months: meters (0..100), stakeholder cards, targets reached
------------------------------------------------------------------------
local function clamp(v) return math.clamp(math.floor(v + 0.5), 0, 100) end

-- How carefully the plastic route was recorded (slips while hiding and tracing). nil = no route.
local function routeSlips(s)
	local tr = type(s.tracker) == "table" and s.tracker or {}
	local traced = type(tr.traced) == "table" and tr.traced.plastic or nil
	if type(traced) ~= "table" or not traced.done then return nil end
	local tag = type(tr.tags) == "table" and tr.tags.plastic or nil
	return (tonumber(traced.slips) or 0) + (type(tag) == "table" and tonumber(tag.slips) or 0)
end

function Case.outcome(s)
	local d = s.decisions
	local inst = s.institutions
	local noticeQ = s.noticeQuality or {}
	local stopped = (s.hearingTrust or 0) >= Case.hearing.needed and d.bribe ~= "accepted"
	local slips = routeSlips(s)

	local air = 10
	if s:has("c_quarry") then air += 25 end
	if inst.vvd then air += 20 end
	if stopped then air += 30 end
	if s:has("c_burn") then air += 5 end
	if s:has("c_gap") then air += 5 end
	if inst.hotline then air -= 15 end
	if not stopped then air = math.min(air, 35) end

	local justice = 10 + (s.meterBonus.justice or 0)
	if s:has("c_envelope") then justice += 20 end
	if inst.knab and s:has("c_envelope") then justice += 20 end
	if inst.knab and not s:has("c_envelope") then justice -= 5 end
	if inst.ptac and s:has("c_label") then justice += 10 end
	if s:has("c_paper_ok") then justice += 5 end
	if slips and slips <= 1 then justice += 5 end
	if inst.hotline then justice -= 10 end
	if noticeQ.who == "accusation" then justice -= 15 end
	if d.bribe == "accepted" then justice = 0 end

	local safety = 25 + (s.meterBonus.safety or 0)
	if inst.health then safety += 15 end
	if noticeQ.action == "clear" then safety += 25 elseif noticeQ.action == "wrong" then safety -= 20 end
	if noticeQ.where == "clear" then safety += 10 end

	local trust = (s.hearingTrust or 0) + (s.meterBonus.trust or 0)
	if d.whistle == "exposed" then trust -= 10 end

	local m = { air = clamp(air), justice = clamp(justice), safety = clamp(safety), trust = clamp(trust) }

	-- Ending
	local ending
	if d.bribe == "accepted" then
		ending = { title = "Green Partner", text = "The receipt was read out at the meeting. The contract was renewed. The trophy looks nice on the Bureau's shelf, and on smoky mornings nobody calls you any more." }
	elseif stopped and m.air >= 80 and m.justice >= 60 and m.safety >= 60 then
		ending = { title = "Clear Skies", good = true, text = "The contract was suspended and the quarry was sealed. Vecupe's plastic now leaves in daylight, with a receipt for every tonne. In June, sports day was held outside." }
	elseif stopped then
		ending = { title = "Thinner Smoke", text = "The contract was suspended, but some questions were never answered. The mornings smell better. Not every morning." }
	else
		ending = { title = "Recycled Promises", text = "The contract was renewed for five years. The green trucks still come every morning, and some nights a truck still drives into the forest." }
	end

	-- What happened to the place and the people
	local cards = {}
	local function add(who, text, good, label) table.insert(cards, { who = who, text = text, good = good, label = label }) end
	if stopped and inst.vvd and s:has("c_quarry") and not inst.hotline then
		add("quarry", "VVD inspectors followed your route log to the quarry and sealed it. Young pines were planted on the burnt ground in May.", true, "Quarry")
	elseif inst.hotline then
		add("quarry", "The company read your report first. By the time inspectors came, the quarry was freshly covered with sand. Proving it now will take years.", false, "Quarry")
	elseif stopped then
		add("quarry", "The contract is suspended, but nobody was sent to the forest. The ash is still there, under a thin layer of sand.", false, "Quarry")
	else
		add("quarry", "Two or three nights a week the quarry still glows behind the pines.", false, "Quarry")
	end
	if m.safety >= 60 then
		add("sanita", "On smoky mornings the children stayed in, and after the vote the smoke stopped. Sanita's inhaler box is gathering dust.", true)
	else
		add("sanita", "Nobody told the school clearly what to do. Sanita's log kept growing until the summer holidays.", false)
	end
	if d.whistle == "protected" then
		add("oskars", "Oskars stayed anonymous and kept his job. He now loads plastic onto a truck that really goes to Rudzava.", true)
	elseif d.whistle == "exposed" then
		add("oskars", "Oskars's name was in the town chat by Saturday. He was fired on Monday, 'for other reasons'.", false)
	elseif s:has("c_burn") then
		add("oskars", "Oskars told you the truth and never heard what became of it. He still wonders if he should have kept quiet.", false)
	else
		add("oskars", "Oskars still loads pile 2 at night. Nobody ever asked him the right question.", false)
	end
	if s:has("c_envelope") and inst.knab and d.bribe ~= "accepted" then
		add("ilmars", "KNAB opened a case about the envelopes. Mr Krauklis was suspended, and reports are now signed at the yard, not at a desk.", true)
	elseif s:has("c_envelope") then
		add("ilmars", "You found the envelope message but sent it to nobody who could act. Mr Krauklis still signs the reports.", false)
	else
		add("ilmars", "Nobody looked at who signs the reports. Mr Krauklis approved the next payment in full.", false)
	end

	-- Targets reached (keys match Case.ending.outcomes)
	local reached = {
		["12.5"] = s:has("c_quarry") and inst.vvd == true and stopped,
		["12.5b"] = s:has("c_gap") and stopped,
		["3.9"] = m.safety >= 60,
		["3.9b"] = s:has("c_cough") and inst.health == true,
		["12.6"] = s:has("c_label") and inst.ptac == true,
		["12.8"] = noticeQ.found == "clear" and noticeQ.action == "clear",
		["16.5"] = s:has("c_envelope") and inst.knab == true and d.bribe ~= "accepted",
		["16.6"] = s:has("c_novisit") and s:has("c_gap"),
		["16.3"] = s:has("c_paper_ok") and noticeQ.who ~= "accusation",
		["16.10"] = s:has("c_envelope") and d.whistle == "protected",
		["16.7"] = (s.hearingTrust or 0) >= Case.hearing.needed and noticeQ.where == "clear",
	}
	return { meters = m, ending = ending, cards = cards, reached = reached, permitStopped = stopped }
end

------------------------------------------------------------------------
-- Hints (first one whose clue is still missing)
------------------------------------------------------------------------
Case.hints = {
	{ need = "c_night_truck", text = "Read the town chat on your case board. Somebody heard something at night." },
	{ need = "c_burn", text = "The forklift driver at the loading area says there is no night shift. The town chat says otherwise. Show him." },
	{ need = "c_quarry", text = "Hide a tracker in a plastic bundle on Wednesday, push it in deep, and read its signal at your desk on Thursday." },
	{ need = "c_gap", text = "Ask at the town hall for the monthly check report. Compare the tonnes collected with the tonnes delivered." },
	{ need = "c_envelope", text = "Once the forklift driver trusts you, ask him for proof. Read every line of what he sends." },
	{ need = "c_cough", text = "The school nurse writes everything down. Visit her before the school closes." },
	{ need = "c_label", text = "Take the director's leaflet and read the small print about the eco-label." },
	{ need = "c_paper_ok", text = "A fair investigator runs a control. Does the cardboard from pile 1 really reach the mill?" },
}
Case.hintFallback = "You have the key evidence. Prepare your report before Friday."

------------------------------------------------------------------------
-- The tracker (read only by Screens/Tracker and its art modules).
-- Two bays at the bale yard. A tracker hidden in a bale reports after the bale has moved:
--   leaves = the part of the day when that bay is collected (1 Morning ... 4 Night).
-- Routes run on a sketch map (560 x 330). points: t = minutes after route.from, at = map node.
-- Two points in a row at the same node = the truck is standing still.
-- pins: the player must stop the timeline between from and to; at = the exact minute shown in the log.
------------------------------------------------------------------------
Case.tracker = {
	names = { "T-1", "T-2" }, -- tracker names, in the order they are used
	bays = {
		{
			id = "cardboard", name = "Pile 1", material = "Cardboard", leaves = 1,
			bale = "EA-0388", wrongTags = { "EA-0338", "EA-0883", "EA-0398" },
			board = { "PILE 1: CARDBOARD", "Pick-up: every morning, 10:00", "To: cardboard mill", "Driver signs: daily" },
			waiting = "Bundle EA-0388 has not moved. The clipboard says the mill truck comes in the morning, at ten.",
			tooLate = "The next pick-up is after the council vote. This tracker will report too late.",
		},
		{
			id = "plastic", name = "Pile 2", material = "Plastic, mixed", leaves = 4,
			bale = "EA-0417", wrongTags = { "EA-0471", "EA-0147", "EA-0714" },
			board = { "PILE 2: PLASTIC, MIXED", "Pick-up: as arranged", "To:", "Driver signs:" },
			waiting = "Bundle EA-0417 has not moved. Nobody came for pile 2 in daylight. If it leaves, it leaves in the dark.",
			tooLate = "Pile 2 only moves at night, and tonight is the last night before the vote. This tracker will report too late.",
		},
	},
	map = {
		nodes = {
			yard = { x = 372, y = 70, label = "Sorting point", kind = "yard" },
			crossing = { x = 372, y = 128, label = "railway crossing", kind = "crossing" },
			junction = { x = 372, y = 196, label = "forest turn", kind = "dot" },
			f1 = { x = 300, y = 206 },
			f2 = { x = 228, y = 234 },
			f3 = { x = 166, y = 250 },
			quarry = { x = 108, y = 244, label = "old sand quarry", kind = "quarry" },
			east = { x = 470, y = 206 },
			mill = { x = 540, y = 212, label = "to Rudzava: recycling plant, cardboard mill", kind = "exit" },
			school = { x = 250, y = 296, label = "school", kind = "school" },
			town = { x = 410, y = 290, label = "VECUPE", kind = "town" },
		},
		roads = {
			{ name = "Rūpnīcas iela", path = { "yard", "crossing", "junction" } },
			{ name = "Rudzava road", path = { "junction", "east", "mill" } },
			{ name = "forest road", path = { "junction", "f1", "f2", "f3", "quarry" }, track = true },
			{ name = "", path = { "junction", "town" } },
			{ name = "", path = { "town", "school" } },
		},
		rail = { Vector2.new(150, 118), Vector2.new(560, 134) },
		river = { Vector2.new(0, 18), Vector2.new(190, 30), Vector2.new(380, 22), Vector2.new(560, 40) },
		forest = { { 10, 150, 250, 320 }, { 10, 60, 150, 150 } }, -- x1, y1, x2, y2
	},
	routes = {
		plastic = {
			title = "Plastic bundle EA-0417, pile 2",
			from = 22 * 60 + 30, length = 210, night = true,
			points = {
				{ t = 0, at = "yard" }, { t = 40, at = "yard" },
				{ t = 46, at = "crossing" }, { t = 50, at = "crossing" },
				{ t = 57, at = "junction" }, { t = 63, at = "f1" }, { t = 70, at = "f2" }, { t = 75, at = "f3" },
				{ t = 78, at = "quarry" }, { t = 182, at = "quarry" },
			},
			lost = 182, lostText = "No signal. The tracker went silent at 01:32. Its last reading: 74 °C.",
			places = { -- status line by time
				{ to = 40, text = "In pile 2 at the sorting point. Not moving." },
				{ to = 46, text = "On a truck, Rūpnīcas iela." },
				{ to = 50, text = "Standing at the railway crossing." },
				{ to = 57, text = "On a truck, Rūpnīcas iela." },
				{ to = 78, text = "On the forest road, heading west." },
				{ to = 182, text = "Standing at the old sand quarry." },
			},
			pins = {
				{ id = "leave", ask = "When does the bundle leave the yard?", short = "Leaves the yard",
					from = 38, to = 45, at = 40, clue = "c_night_run",
					done = "23:10. The gate was locked at six. The plastic leaves in the dark.",
					early = "The bundle is still in pile 2 here. Move forward to the minute it starts to move.",
					late = "It is already on the road here. Go back to the minute it starts to move." },
				{ id = "turn", ask = "Rudzava is to the east. Pin the moment the truck turns the other way.", short = "Turns away from Rudzava",
					from = 56, to = 66, at = 57,
					done = "23:27. At the Rudzava road it turns west, onto a sand track into the forest. Rudzava is the other way.",
					early = "It has not reached the Rudzava road yet. Follow it a little further.",
					late = "It is deep in the forest already. Go back to the place where it left the main road." },
				{ id = "end", ask = "Where does the bundle's journey end?", short = "End of the journey",
					from = 78, to = 182, at = 78, clue = "c_quarry",
					done = "23:48, the old sand quarry. It never moves again. At 01:32 the tracker reads 74 °C and goes silent.",
					early = "The truck is still driving here. Follow it until it stops for good.",
					late = "There is no signal here any more. Go back to the last place the tracker reported from." },
			},
			traps = {
				{ from = 46, to = 50, pin = "end", text = "Four minutes at the railway crossing: the barrier was down. A normal stop. Keep following." },
			},
			reveal = "E6",
			payoff = "quarry",
			stamp = "Caught on the log",
			summary = "The bundle you tagged left at 23:10, turned into the forest and ended in the old sand quarry, 600 metres from the school. The route log is on your case board.",
		},
		cardboard = {
			title = "Cardboard bundle EA-0388, pile 1",
			from = 9 * 60 + 30, length = 120, night = false,
			points = {
				{ t = 0, at = "yard" }, { t = 35, at = "yard" },
				{ t = 41, at = "crossing" }, { t = 48, at = "junction" },
				{ t = 60, at = "east" }, { t = 72, at = "mill" }, { t = 120, at = "mill" },
			},
			places = {
				{ to = 35, text = "In pile 1 at the sorting point. Not moving." },
				{ to = 48, text = "On a truck, Rūpnīcas iela." },
				{ to = 72, text = "On the Rudzava road, heading east." },
				{ to = 120, text = "Unloaded at the cardboard mill, Rudzava." },
			},
			pins = {
				{ id = "leave", ask = "When does the bundle leave the yard?", short = "Leaves the yard",
					from = 33, to = 40, at = 35,
					done = "10:05, in broad daylight, just as the clipboard says.",
					early = "The bundle is still in pile 1 here. Move forward to the minute it starts to move.",
					late = "It is already on the road here. Go back to the minute it starts to move." },
				{ id = "end", ask = "Where does the bundle's journey end?", short = "End of the journey",
					from = 72, to = 120, at = 72, clue = "c_paper_ok",
					done = "The cardboard mill in Rudzava. This bundle went exactly where the papers say.",
					early = "The truck is still driving here. Follow it until it stops for good." },
			},
			traps = {},
			stamp = "Checks out",
			summary = "The cardboard went straight to the mill. Whatever is wrong at Eko Aprite, it is not pile 1. A fair check makes the rest of your evidence stronger.",
		},
	},
}

return Case
