class_name Dialogue
# Every line of the story. Edit the texts freely.
# Each line is [who speaks, what they say]. An empty name is the narrator.

const ROACH := "Eye-less Roach"
const LIVER := "Liver"
const ZETZ := "Zetz"

# Black screen, only voices.
const FALL_BEFORE: Array = [
	[ROACH, "Did you really think you could steal from me?"],
	[ROACH, "Where is it?"],
	[ZETZ, "I... I dropped it. When you grabbed me."],
	[LIVER, "Pockets are empty, boss."],
	[ROACH, "Then I'll take something of yours."],
]
# After the prosthesis is torn off.
const FALL_AFTER: Array = [
	[ROACH, "Look at that. Without it, you're just scrap."],
	[ROACH, "Leave him here. With the rest of it."],
	["", "Footsteps. Then nothing."],
]
const WAKE_UP: Array = [
	[ZETZ, "..."],
	[ZETZ, "My arm..."],
]

# Bolter comes closer with a gear.
const BOLTER_APPEARS: Array = [
	[ZETZ, "Who's there?"],
	["", "A small Scrapture stops and looks at you."],
	[ZETZ, "Go away. I have nothing left to take."],
]
const BOLTER_GIVES_GEAR: Array = [
	["", "It puts a rusty gear in front of you, and pushes it closer."],
	[ZETZ, "You want me to... put it on?"],
]
const AFTER_GEAR: Array = [
	[ZETZ, "That's not how it works."],
	["", "It looks at the gear. Then at you. Then it runs off."],
]
const BOLTER_GIVES_DOOR: Array = [
	[ZETZ, "Is that a car door?"],
	["", "It looks very proud."],
]
const AFTER_DOOR: Array = [
	[ZETZ, "Heh. Too heavy, little one."],
	[ZETZ, "But... thank you."],
	["", "Its ears go up. It runs off again."],
]
const BOLTER_GIVES_CORE: Array = [
	["", "This time it walks slowly. Something glows in its mouth."],
	[ZETZ, "That's the module. The one I dropped."],
	[ZETZ, "You went back for it?"],
]
const AFTER_CORE: Array = [
	["", "The core hums. Loose scrap pulls itself together around it."],
	[ZETZ, "It moves. It's crooked, and it moves."],
	["", "The Scrapture sits down next to you. It does not leave."],
	[ZETZ, "You keep bolting off. And you keep coming back."],
	[ZETZ, "Bolter. I'll call you Bolter."],
	["", "Bolter joined you!"],
]
