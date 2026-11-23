# HRADOV '91

Open-world free roam in a fictional Czech/Slovak city in the wild early 1990s.
Godot **4.7.2-stable** (standard build) · GDScript · GUT **9.7.1** (vendored in `addons/gut/`).

Every texture, mesh and sound is generated in code: there are no image, model or sound files.

## Run

```bash
godot --path .        # play: the title screen, then Nová hra or Pokračovat
# frame-time bench: drives the avenue across the city for 60 s (--tiles=n: n x n copies of Družba)
godot --path . --resolution 1600x900 -s tools/bench_streaming.gd
tools/export.sh       # release builds: export/linux/hradov91.x86_64 and export/windows/hradov91.exe
```

The world is cut into 256 m cells. Cells within 300 m of the camera are built a few items per
frame and freed again beyond 360 m. Past 250 m each panel block is drawn as a single box that
keeps its lit windows, and street furniture fades out from 120 m. Grass tufts, litter and
other ground detail stream in 32 m chunks and fade out within 75 m.

## Test

```bash
tools/test.sh                          # unit tests
tools/test.sh res://tests/integration  # scene-level tests
```

## Controls

On foot: WASD move · Shift sprint · Alt walk · Space jump · mouse look (click the game to capture it) ·
V first / third person (cars are always driven from behind)

Fighting: LMB hit / shoot (hold for the Vosa and the Samopal) · RMB aim over the shoulder ·
R reload · mouse wheel, or 1–6 to pick a group (press again for the next weapon in it):
1 hand to hand: pěst (fists), nůž (a knife), pálka (bat), páčidlo (a crowbar, slower and harder);
2 pistols: Pistole P91, Pistole Sokol (eight heavier rounds); 3 the upilovaná brokovnice (a
sawn-off, two shells that knock people over up close); 4 the Vosa machine pistol; 5 rifles: the
Samopal 58 army rifle, the Opakovačka (a five-round bolt-action, dead on when aimed standing
still); 6 thrown: the zápalná láhev (a petrol bomb that sets the ground alight for 8 s) and the
granát (it bounces, and goes off 2.2 s after the throw, flooring anyone close). Walk over pickups to take them: the bat
by the garages, the sawn-off at the far end of the garage row, the pistol behind the herna, the
Vosa behind the pub, the crowbar by the garages next to the bat, ammo (for the gun in hand) at the boiler house, armour by the playground,
the knife between the market stalls on the main square, the Samopal behind the rail yard's
hut, the Sokol among the scrap behind the chop shop, the Opakovačka by the main square's phone
booth, petrol bombs by the station square's bins and grenades behind the steelworks' guard hut.
The dealer and ammo boxes restock guns only. Past the west end of the garage row a dealer sells rounds for the gun
in hand (150 Kčs) and vests (300 Kčs): stand on a mat and press E. The mat at the Večerka's
window sells a roll and a lemonade for 40 Kčs, which puts back half your health.

Short of money? Take a car from the taxi rank beside the station: fares come one after another
while you stay at the wheel. Pick the passenger up at the beacon, drive them across town and
get paid by the distance. Racketeer crews wait under red beacons (red squares on the radar)
behind the Družba boiler house, inside the steelworks gate and in the rail yard: walk in on foot
and put the whole crew down within 2:30 for their takings (400, 600 and 900 Kčs). A cleared
spot stays quiet for ten minutes. A patrol car stands outside the police station: take it, lose
the stars that earns you, and the radio sends car thieves fleeing nearby. Wreck the car or stop
it with yours alongside within two minutes; each catch in a row pays 150 Kčs more, a miss
starts the run again. Four plank ramps stand round town (two in Družba, one on an old-town
square, one by the avenue in the industrial zone): hit one fast and time slows in the air,
and the first clean landing of 12 m or more off each pays 300 Kčs. Now and then a mugger jumps somebody near you and runs with the wallet (a
blinking red dot on the radar): beat him or shoot him before he gets away and the cash is
yours. Sometimes a patrol car with its siren on chases a stolen car past you: wreck the
thief's car and the police pay 300 Kčs. Or a drunk picks a fight with a passer-by while people stop to
watch and egg them on: put the drunk down and the man he went for gives you 120 Kčs. Or a car breaks down
in its lane, smoking: stand at the engine three seconds to mend it for 80 Kčs (take it
instead and the driver calls it theft).

Privatisation: three small businesses are for sale, each with a gold mat by its door (gold
squares on the radar): Herna Eso (1500 Kčs, 150 a day) and Hospoda U Kotle (2500 Kčs, 250 a
day) in Družba, and the Trafika on the old town square (1000 Kčs, 100 a day). Stand on the mat
and press E to buy; every morning at six the takings of all you own come in.

One of the cars in the traffic is a police patrol on its rounds. Race past it at over 80 km/h
and it puts the siren on: stop within eight seconds and pay a 100 Kčs fine, or drive on (or
get out and run) and the police want you.

Townspeople speak up: bump into someone, point a gun their way, tear past them in a car or
stand staring at them, and they tell you what they think (a line over their head). Now and then two of them stop near you for a chat about prices, kupóny and the neighbours. Dying costs 100 Kčs and every weapon but your fists; you wake up at
home.

In a car: E get in / out (from either door; at speed you dive out and roll) · W throttle · S brake, then reverse · A/D steer ·
Space handbrake · Q turns the radio dial: Rádio Kupón 101,1 (a dance hit), Dechovka Hradov
(a brass polka), off

Any time: Esc pause (with mouse sensitivity, volume and music sliders and a fullscreen toggle) · F12 screenshot (saved to `user://`, i.e. `~/.local/share/godot/app_userdata/Hradov 91/`)

## The city

Hradov is 1.2 km across. Sídliště Družba, the panel estate where the player lives, is in the
west. The avenue runs east from it through the old town: cobbled streets of plastered houses,
the main square with its plague column, the station square with the main-line station and its
buffet, the Eldorado gambling hall, Prosperita's office, the police headquarters and the bank.
Beyond lies the industrial zone: the rail yard, the steelworks with its furnace, stacks and
crane, and Bureš's car bazaar with the chop shop behind it. The tram runs from Družba along the
old town's south edge.

## Life in the city

32 townspeople walk the pavements and footpaths and cross at zebra crossings. Nine cars drive
right-hand lanes, take turns at junctions, and stop for anyone in the road. Press E beside a
traffic car that has stopped to pull its driver out and take it.
Pigeons peck round benches, stops and bins and scatter when anyone comes close.

## Police

Crimes earn wanted stars (★, up to two): firing a gun, hitting someone or carjacking gives one,
killing someone or attacking the police gives two. A white-and-green police car comes for every
star; at one star the officers try to arrest you, at two they shoot. Stay out of their sight for
30 s while they search and a star fades. Busted or dead, you wake at home 100 Kčs poorer, with
only your fists, and no longer wanted. Traffic pulls over for a police siren. Or drive onto the striped
pad of Bureš's paint shop behind the car bazaar (pink on the radar while you are wanted):
500 Kčs buys a new colour, and the police lose you.

## Story

The campaign *Kupóny* follows Pavel Konvička, a bus driver laid off in the summer of 1991,
into the crime family of a former black-market money changer. Walk into the golden column of
light to start the next mission; the radar's yellow diamond and the line at the bottom of the
screen say what to do next, and E talks to people or skips a line in a scene. Story progress is
saved at home with the rest, and the title screen's Kapitoly list replays any chapter the save
has reached. All three acts are playable: fourteen missions across Družba, the old town and
the industrial zone, and the Bufet epilogue. A failed mission can be retried with E at the
spot within 12 s; a retry skips the opening briefing for one line from whoever gave it. Everyone and everything in the story is fictional.

## Sound

Every sound is synthesised at boot (`scripts/audio/`: noise, oscillators, envelopes and
filters into 16-bit PCM, about 0.7 s on a laptop) and cached. Shots, blows, impacts,
crashes, doors and footsteps play from a pool of 24 positional voices and are culled by
distance; only the six nearest running car engines sound, their pitch following a
simulated gearbox. The ambience follows the clock and the weather: traffic hum, birds by
day, crickets and dogs at night, rain, the tram's bell and trains on the main line. The
music is synthesised the same way from note lists (`scripts/audio/music_gen.gd`, about
1.5 s on its own worker): a slow D minor theme of pad, bass and plucked string behind the
title, and a low pulsing cue under a running story mission, cross-faded and ducked under
cutscenes; free roam leaves the city to its ambience. At the wheel the car radio takes over:
two sixteen-bar stations, a 126 bpm dance hit in A minor and a brass polka in B flat. Buses (Master with a limiter, SFX,
Ambience, UI, Music) are set up in code; the volume and the music volume live in
`user://settings.cfg`.

## Day, night and saving

The estate keeps its own time: one real second is one game minute, so a day lasts 24 minutes and a
new game starts at 16:00. After dusk the windows and street lamps light up and cars run their lamps.
The HUD shows the clock, money and stars top right, the weapon and ammo bottom right, and health,
armour and a minimap bottom left.

Press E on the green mat at your front door to save (not while wanted, dead or in a car). The game
picks up from `user://save.json` next time, back at home. Settings live in `user://settings.cfg`.

## Rules

- **No asset files.** Textures come from `scripts/gfx/tex_gen.gd`, meshes from code. Do not add
  `.png`, `.glb`, `.wav` or similar files.
- **Everything fictional.** No real brands, places, people or other games' names, maps or characters.
  Distant real cities and countries may be named in dialogue as offstage places only.
  `tests/unit/test_fictional_names.gd` fails on the real names found so far.
- Design: `docs/superpowers/specs/2026-10-23-hradov91-design.md` · Roadmap:
  `docs/superpowers/plans/2026-10-23-hradov91-roadmap.md`
