extends NpcScript

#
func OnStart():
	var questState : int = GetQuest(ProgressCommons.Quest.TUTORIAL)
	if questState < ProgressCommons.TUTORIAL.ELANORE_DONE:
		OnSendToElanore()
	elif questState < ProgressCommons.TUTORIAL.KAEL_DONE:
		OnSendToKael()
	elif questState < ProgressCommons.TUTORIAL.EKINU_DONE:
		OnKaelReport()
	else:
		OnComplete()

#
func OnSendToElanore():
	Mes("You are already up?")
	LookAtNpc("Elanore")
	Mes("Be sure to talk to Elanore, she took care of you while you were passed out after we found you.")
	ResetCamera()

func OnSendToKael():
	Mes("Have you seen the maggots we have to deal with?")
	Mes("Disgusting creatures. They say that in the past they used to be smaller.")
	Mes("Our cactus farmers are the most affected by them. The recent increase in the maggots' population has caused a lot of damage to their crops.")
	LookAtNpc("Kael")
	Mes("Watchman Kael is stationed east of here, by one of the cactus farms.")
	ResetCamera()
	Mes("If you want to be useful and repay the debt you owe us you should help Kael clear out some maggots.")

# Skip Tutorial
func OnSkipTutorial():
	Mes("Where do you think you are going?")
	Choice("I lost myself.", OnStart)
	Choice("I would like to leave this place.", OnForceHelpWithExpedition)

func OnForceHelpWithExpedition():
	Mes("Mmh... I see.")
	Mes("To repay your debt toward the city and if you really want to leave this place I will enlist you to an expedition outside the city.")
	OnExpedition()

# Kael's report
func OnKaelReport():
	Mes("Did you take care of those maggots?")
	Choice("Yes, Kael said I did well. He thinks I could help with your expedition.", OnHelpWithExpedition)

func OnHelpWithExpedition():
	Mes("Mmh... He's right.")
	OnExpedition()

func OnExpedition():
	Mes("We do need one more fighter and I was worried about taking too many guards away from their posts here in the city.")
	Mes("You're going to be heading South, towards the Sandstorm Mines.")
	Mes("They're called that for a reason, you know? That area of the desert is prone to strong winds and the swirling sands tend to make it difficult to get to.")
	Mes("This particular storm is different though. It's unusually intense, hot and long-lasting. I wonder if something out there is causing it...")
	Choice("Why are you heading that way?", OnWhyExpedition)
	Choice("What should I do?", OnJobExplanation)

func OnWhyExpedition():
	Mes("The mines used to be a rich source of Iron Ore, very lucrative business for the Red Queen since the whole area is her private property.")
	Mes("They've been abandoned for a few years now as the sandstorm intensified, that area got more dangerous to traverse and miners were dying either to the sand storms or to the angry creatures that wander the desert.")
	Mes("It seems that our hopeless royalty is running low on funds now. She has ordered the mines to be reopened at all costs.")
	Mes("As usual she didn't even consider the danger it poses to the people she wants to send there to work.")
	Choice("What should I do?", OnJobExplanation)

func OnJobExplanation():
	Mes("Your job will be to scout the area and make sure the old cave system is clear of major dangers. If all is well, we will start bringing in miners and restart the whole operation.")

	var tutorialState : int = GetQuest(ProgressCommons.Quest.TUTORIAL)
	if tutorialState < ProgressCommons.TUTORIAL.EKINU_DONE:
		var desertBootsID : int = DB.GetCellHash("Desert Boots")
		var desertGogglesID : int = DB.GetCellHash("Desert Goggles")
		Mes("But before you go, you can't cross the desert barefoot and half-blind.")
		Mes("Take these goggles and boots. The sand will burn your feet and get in your eyes out there!")
		SetQuest(ProgressCommons.Quest.TUTORIAL, ProgressCommons.TUTORIAL.EKINU_DONE)
		AddItem(desertBootsID)
		AddItem(desertGogglesID)
		AddExp(20)

		if tutorialState < ProgressCommons.TUTORIAL.KAEL_MET:
			var shortSwordID : int = DB.GetCellHash("Short Sword")
			Mes("You haven't even got a weapon, have you?")
			Mes("Here, take this sword. Better than walking out there empty-handed.")
			AddItem(shortSwordID)

		Mes("With proper boots you will also move a lot faster than on your bare feet.")
		Mes("And if you are in danger, remember to run away, there is no pride in being dead.")

		DisplayActions(["gp_run"])
		Narrate("Hold Run to sprint and cover ground faster or flee a battle.")
		Narrate("Sprinting drains stamina, so use it when you need it.")
		Narrate("Drain it completely and you will be too exhausted to sprint until you catch your breath.")

		Mes("You should be all set now.")
		LookAtNpc("Gilgames")
		Mes("But one more thing. Before you leave the city, have a word with Gilgames over there. He is guarding the gate and is always willing to speak with new recruits.")
		ResetCamera()

	Mes("Some other guards have already gone ahead. Ask Watchman Dausen outside of the gates and he will tell you where to go.")
	if GetQuest(ProgressCommons.Quest.MINE_EXPLORATION) < ProgressCommons.MINE_EXPLORATION.STARTED:
		SetQuest(ProgressCommons.Quest.MINE_EXPLORATION, ProgressCommons.MINE_EXPLORATION.STARTED)

	OnMainChoice()

# Main choice loop
func OnMainChoice():
	var isExplorationStarted : bool = GetQuest(ProgressCommons.Quest.MINE_EXPLORATION) == ProgressCommons.MINE_EXPLORATION.STARTED
	if isExplorationStarted:
		Choice("What should I do again?", OnJobExplanation)
	Choice("What can you tell me about the Red Queen?", OnRedQueen)
	Choice("What happens if I'm in danger?", OnStrangerDanger)
	if not isExplorationStarted:
		Choice("What happens if I'm lost?", OnMinimap)
	Choice("Alright, let's get moving.", Farewell)

# Map
func OnMinimap():
	Mes("Your map is your friend, do not hesitate to use it to know where you have to go.")
	HighlightUI(UICommons.UITarget.MINIMAP)
	Narrate("You can pinpoint any location on the map to move toward it in case you are lost.")
	HighlightUI(UICommons.UITarget.NONE)
	OnMainChoice()

# Attack and flee
func OnStrangerDanger():
	Mes("Strike first.")
	Mes("If your opponent is no match, run for your life. There is no pride in being dead.")
	DisplayActions(["gp_target"])
	DisplayActions(["gp_interact"])
	DisplayActions(["gp_run"])
	Narrate("Hold Run to sprint and cover ground faster or flee a battle.")
	Narrate("Sprinting drains stamina, so use it when you need it.")
	Narrate("Drain it completely and you will be too exhausted to sprint until you catch your breath.")
	OnMainChoice()

# Red Queen chain
func OnRedQueen():
	Mes("The \"Red Queen\", more formally known as Queen Karolina I, is the useless ruler of this city.")
	Mes("In fact, she claims to be Queen of Tonori. As if she could control anything beyond the city walls.")
	Mes("She claims to descend from the Platinum Dynasty, rulers of Tulimshar thousands of years ago. In reality we all know her father was a cactus farmer and she's only Queen because he was a very clever man.")
	Choice("It seems that you really dislike her.", OnDislikeQueen)
	Choice("Her father was a cactus farmer?", OnRedQueenFather)

func OnRedQueenFather():
	Mes("Yes. He managed to convince the old dying king that he was his bastard son.")
	Mes("The old man had no other kids and took a liking to him. Before dying he named him his heir. He was actually a very smart man and a good leader so the palace folk just went with it.")
	Mes("Now he's dead too and his useless daughter is making up stories about her supposed royal bloodline. The truth is that nobody likes her and she needs an excuse so that they let her keep wearing that crown.")
	Choice("It seems that you really dislike her.", OnDislikeQueen)

func OnDislikeQueen():
	Mes("That's an understatement!")
	Mes("I'd like to see her half-buried in the sands with scorpions poking at her corpse.")
	Mes("Don't go around saying I told you that, though.")
	Mes("She's a cold-hearted, uncaring and selfish person. She spends all her time tending to her garden within the Royal Palace.")
	Mes("She cares more for that silly garden of hers than she does for the lives of any of us.")
	Choice("We should get going before she gets angry then!", OnMainChoice)

# Expedition started
func Farewell():
	if randi() % 2:
		Chat("Stay sharp.")
	else:
		Chat("Come back in one piece.")

func OnComplete():
	var questState : int = GetQuest(ProgressCommons.Quest.MINE_EXPLORATION)
	if questState == ProgressCommons.MINE_EXPLORATION.STARTED:
		Mes("Report back to Watchman Dausen outside of the gates when you're ready to head out.")
	else:
		Mes("You've been lucky we found you before a goblin does but it's great to see you are doing better now.")

	OnMainChoice()
