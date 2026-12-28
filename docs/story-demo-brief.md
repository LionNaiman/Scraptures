# Scraptures — Story & Demo Brief

> For Claude: this is a story idea to integrate into the existing game.
> Please read it, inspect the current project, and propose how to weave it
> into what already exists — scenes, systems, and scope — before writing
> code. Items marked **[DECIDED]** are settled; everything else is a
> proposal you may improve or challenge.

## The game in one line

Turn-based monster battles in a post-apocalyptic world. The player collects
robotic monsters (**Scraptures**) and rebuilds them from junk modules. A
robot's identity is what you installed on it: modules grant attacks and
abilities, limited by **capacity**, **electricity** (modules supply or
consume power; a hard budget), and **weight** (exceeding the chassis limit
slows the robot; a soft penalty). After a battle the player chooses:
**reboot** a wild Scrapture to capture it, or **dismantle** it for its
modules — never both. **Fusion** is permanent: two Scraptures merge into
one, sacrificing the other.

Current build: 2 chassis (fast, slow), modules, capacity limit (e.g. a
battery grants an electric attack). Weight + electricity are the next
system slice.

## The protagonist **[DECIDED]**

**Zetz** — a boy missing a hand, with a robotic prosthesis.

## Opening **[DECIDED]**

A local gang leader catches Zetz stealing a very valuable module. As
punishment, he drags Zetz to the scrapyard, **tears the prosthesis off his
arm**, and leaves him there.

Then a wandering Scrapture approaches. It brings him pieces of metal,
places them on his stump, and tries to help him.

**Why Zetz stole the module is deliberately not revealed to the player
yet.** Do not invent or hint at a motive in the demo; it is a mystery for
later. **[DECIDED]**

## Thematic core

Humans treat both the boy and the robots as scrap. The monster is the first
to treat Zetz as something worth repairing. Zetz rebuilds his own arm from
junk using the same building system as the monsters — the protagonist
himself is a build, not just his team. The rebuilt arm is improvised and
imperfect; it does not "fix" him.

## Demo shape (proposal)

The demo covers the beginning of the story and ends on a peak moment.

1. **The theft (playable).** The player controls Zetz, steals the module,
   flees — and is caught anyway. Losing after trying hurts more than a
   cutscene.
2. **The scrapyard.** One-handed and weak, Zetz is helped by the Scrapture,
   which brings parts — at first even wrong ones; it is trying to help and
   doesn't quite know how. The player **builds the new arm from junk**:
   this is the tutorial for the module system, performed on the hero's own
   body. The arm also becomes the interface through which Zetz connects
   with Scraptures.
3. **Survival and first battles.** The companion Scrapture joins; first
   turn-based battles in the yard; the first capture-or-dismantle choice.
4. **The gang returns.** Someone comes to collect the stolen module — or
   the companion, which turns out to be valuable. First boss: the leader's
   enforcer and their robot.
5. **The peak (below).**

## Demo peak **[DECIDED]**

In the boss fight, the companion Scrapture's core is damaged. The only
compatible part in the yard is the small core inside the arm Zetz just
built for himself.

Zetz **dismantles part of his own newly rebuilt arm to save it.**

Staging notes:
- The player performs it: press-and-hold the dismantle action and watch
  the arm come apart piece by piece. If the player hesitates, the
  Scrapture's lights keep fading. There is no real alternative — but there
  is an action, and that is the difference between watching a sacrifice
  and making one.
- The consequence is mechanical, not just cinematic: for the final phase
  of the fight, the arm is weaker, missing the ability it had.
- When the Scrapture wakes, it repeats its first gesture: it brings a part
  and places it on his stump — this time, a part of itself. The arm lights
  up again, changed, bearing its mark. This foreshadows fusion without
  explaining it.
- The mirror of the opening is the point: the leader tore the arm off as
  punishment, in front of everyone. Zetz takes it apart himself, alone and
  quietly, for someone else.

## What I want from you, Claude

1. Inspect the existing project and map this brief onto it: which scenes
   and systems already exist that these beats can reuse, and what is
   missing.
2. Propose a demo scope: the smallest version of these beats that is
   playable end-to-end (theft → scrapyard → arm building → first battles →
   boss → peak), in implementation order, with rough effort per piece.
3. Flag anything here that fights the existing architecture or the decided
   design (capacity/electricity/weight, capture-or-dismantle, permanent
   fusion), and suggest alternatives that keep the emotional beats.
4. Do not start implementing until I approve the plan. Do not commit.
