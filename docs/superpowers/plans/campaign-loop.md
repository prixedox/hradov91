# Campaign loop: progress log

The self-paced loop that turns HRADOV '91 into a finished game with a story campaign. Story:
`docs/superpowers/specs/2026-10-29-campaign-story.md`. Branch: `campaign` (from `gfx-sa2`).

## Order of work

1. Story bible (done).
2. Mission framework:
   - a mission is data (steps with objectives) and a `MissionRunner` drives it;
   - objectives: reach a place, enter a car, deliver a car, beat or kill a target, escape the
     wanted level, survive or wait;
   - a 3D marker and radar blip, HUD objective text, failure and retry, and progress saved in
     the save game.
3. Dialogue and cutscenes: letterboxed scenes with speaker names and subtitles, camera shots,
   skippable.
4. Story NPCs: named characters with fixed looks (Brko, Bureš, Lenka, Mareš and others) built
   on BodyMesh.
5. Act I missions 1–4 in Družba (they need only the mechanics that exist).
6. The buffet frame scenes, and chapter title cards.
7. M7 districts (old town, industrial zone), then Act II and III missions as their locations
   arrive.
8. New mechanics as missions need them: talk prompts, timers, escort, follow, fire, stealth.
9. Polish passes on graphics between missions.

## Log

- 2026-10-29: Wrote the story bible: frame, characters, places and 14 missions across three
  acts plus an epilogue. Fiction grounded in research on early-1990s Czech crime and
  privatisation; no real people.
- 2026-10-29: Mission framework done:
  - `MissionStep` (go_to, enter_car, drive_to, lose_wanted, wait), `MissionRunner`, a beacon
    marker, the HUD objective line and a radar diamond;
  - `Campaign`, which places start beacons and saves progress as the `story` field;
  - dying or arrest fails a mission, and saving is refused mid-mission.

  Next: the dialogue and cutscene system, then story NPCs and mission 1.
- 2026-10-29: Cutscenes added: letterbox, coloured speaker names, fixed shots, skip with E, no
  HUD, and a centred title card. Merged the realistic people pass.
- 2026-10-29: Story characters added (`MissionActors`: spawn, spawn_car, defeat, board, leave)
  and mission 1, **Poslední směna**, is playable with a playthrough test and render-checked.

- 2026-10-29: Mission 2, **Výběrčí**, is playable:
  - new steps: meet (E), give, pay, wanted;
  - playthrough test and render check;
  - mission 1's pub stop moved to the shop fronts.

  Known: the camera can slip under shop awnings, which have no collision.

- 2026-10-29: Mission 3, **Zahraniční objednávka**, is playable (night, three cars to order,
  a patrol).
  - Refactor: `MissionContext`, which refuses a step the game cannot serve.
  - New steps: time and exit_car.
  - Night cutscenes get a key light.

- 2026-10-29: Mission 4, **Kotel**, is playable, so Act I is complete.
  - Armed townspeople share `Combat.fire_at` with the police.
  - Fixed a timer leak that broke the streaming tests in the full run.

  Next: M7, the old town and industrial-zone districts that Act II needs (station square, the
  Eldorado, Prosperita's office, police HQ, the bazaar, the rail yard), then Act II missions 5–10.
- 2026-10-29: Title screen (aerial pass, Pokračovat / Nová hra / Konec), autosave after each
  won mission, and an awning collider.
- 2026-10-29: Mechanics for Act II and III:
  - step time limits with a HUD countdown;
  - protect;
  - story drivers: drive, flee, follow and stop_car;
  - shared `Car.steer_to` and `Car.pedals_for`.

  Running in parallel: M7 districts (world agent) and Act II weapons (shotgun, Vosa).
- 2026-10-29: Merged the Act II weapons (sawn-off shotgun, Vosa). Added missions 5 and 6:
  - **Inventura**: fire, an ignite step, and saving the cleaner against the clock;
  - **Kupónová knížka**: escorting and protecting Šustr, and the mother signs.

  Fixes: E talks before it takes a car, and the E that skips a scene's last line no longer
  reaches the car seat.

  Next, when M7 lands: Vekslák (station square), Pan kapitán (follow the witness out of
  town), Lázeňská brigáda (chase the Doctor), Svatba.
- 2026-10-30: Merged M7 (the old town and the industrial zone, with named places). The whole
  story is now playable, with a playthrough test for every mission:
  - Act II town chapters: Vekslák, Pan kapitán, Lázeňská brigáda, Svatba;
  - Act III: Prosperita (stealth: patrol, watch, interact), Vlčí důl (set piece: the
    steelworks settling tank), Starý, Svědek;
  - the epilogue Bufet, after which the KONEC card shows and the city stays open to roam.

  Fixes: town positions follow each place's facing; a story car arrives within 35 m; a
  previous scene's hand-back no longer frees the car seat mid-scene.

  Next: polish passes (pacing, difficulty, a mission-retry prompt, the remembered choices in
  the epilogue, a chapter menu), then graphics passes.
- 2026-10-30: Polish:
  - quick retry after a failure ([E] puts Pavel back on the beacon);
  - a ground-hugging haze so aerial views stay clear;
  - the title's aerial pass flies the whole city with streaming following it;
  - a chapter select (Kapitoly) for every chapter the save has reached.

  Procedural audio is being built in parallel.
- 2026-10-30: Merged the procedural audio:
  - synthesised shots, blows, crashes, doors and footsteps by surface;
  - car engines that follow a simulated gearbox, and a two-tone siren;
  - ambience beds that follow the clock and the weather;
  - a volume slider in the pause menu.

  Suites after the merge: unit 278/278, integration 272/272. The README's Story section now
  covers the whole campaign.

  Gaps: no music; a reload sound runs on after switching weapons; no Doppler.
- 2026-10-30: Story choices, as the bible planned:
  - Inventura: pull the cleaner out, or let the clock run out and leave her;
  - Pan kapitán: pay the witness off, or kill him.

  Both are saved and change one line each in the Bufet epilogue. New mission machinery:
  - `when`, `record` and `lapse` on any step;
  - choice conditions on talk lines;
  - the `either` and `kill` steps.

  Suites: unit 281/281, integration 276/276.
- 2026-10-30: Merged the procedural music:
  - a D-minor title theme (27 s loop) and a tension cue under running missions (18 s loop);
  - 1.5 s crossfades, and the music ducks during cutscenes;
  - its own bus and a "Hudba" slider.

  The branch already held the campaign head, so its suites stand: unit 288/288,
  integration 278/278.

  Weak spots, checked only by measurement: the tension cue is bass-heavy, and the in-game
  levels are guesses.
- 2026-10-30: Graphics: removed the grey veil.
  - The ground fog layer (height density 0.02) hazed everything past a few metres. It is
    now 0.002, which keeps the distance haze and the overcast mist.
  - Daytime shade takes half its ambient from a neutral fill (`DAY_FILL`), so shadows are
    no longer sky blue. Night is unchanged.

  Checked on stills at noon, morning, dusk, night and overcast. Suites: unit 288/288,
  integration 278/278.

  Next for graphics: the squares and the estate lawns look empty (market stalls, kiosks,
  parked cars, people).
- 2026-10-30: Graphics: a street market on the old town square.
  - Ten stalls in two facing rows, each with a striped awning in red, blue or green over a
    counter of fruit and vegetable crates (`market_stall` prop).
  - The square no longer reads as an empty plaza.

  Suites: unit 288/288, integration 278/278.
- 2026-10-30: A seller stands behind every market stall, facing the aisle, and runs at
  the first gunshot. Suites: unit 288/288, integration 279/279.
- 2026-10-30: Washing lines (`washing_line` prop) with sheets and shirts on the lawn
  behind every Družba block. Suites: unit 288/288, integration 279/279.
- 2026-10-30: The steelworks at night:
  - two sheds in three have their high glazing lit warm for the night shift;
  - the blast furnace has a molten glow round its hearth, day and night.

  Suites: unit 289/289, integration 279/279.
- 2026-10-30: Fixed the title menu hanging from mid-screen. At 1280×720 "Kapitoly" was cut
  off and "Konec" was off screen; the menu is now centred. Suites: unit 289/289,
  integration 280/280.
- 2026-10-30: Pause menu:
  - the buttons are in Czech (Pokračovat, Konec), not English;
  - the box is properly centred;
  - the header uses the title's cream lettering.

  Suites: unit 289/289, integration 280/280.
- 2026-10-30: Lanterns on the old town square: a ring just inside its edge and pairs along
  the central walk, so the square is no longer a black pit at night. Suites: unit 290/290,
  integration 280/280.
- 2026-10-30: Weather:
  - paving darkens and turns glossy in the rain (`Wetness`, registered by GroundBuilder);
  - sun shadows fade to 30 % under full cloud.

  Suites: unit 293/293, integration 280/280.
- 2026-10-30: Readable nights: the moon at 0.35 (was 0.18) and a lighter blue fill
  (`5a6c9c`), so Pavel's black tracksuit, walls and lawns read after dark. Suites: unit
  293/293, integration 280/280.
- 2026-10-30: The first thing to spend money on: Bureš's paint shop (`Respray`).
  - Drive onto the striped pad in front of the chop shop while wanted: 500 Kčs repaints
    the car and the police lose you. One visit buys one respray.
  - The radar shows the shop in pink while the player is wanted.

  Suites: unit 293/293, integration 282/282.
- 2026-10-30: A gun dealer (`GunDealer`) past the west end of the Družba garages.
  - Two mats: rounds for the gun in hand (150 Kčs, four magazines) and a vest (300 Kčs,
    +50 armour).
  - E on a mat buys, and is never taken for getting into a car.
  - The dealer refuses rounds for fists, sales without the money, and a vest when armour
    is full.

  Suites: unit 293/293, integration 286/286.
- 2026-10-30: The Večerka's window sells a snack (`SnackCounter`): 40 Kčs for +50 health,
  refused at full health or without the money. Suites: unit 293/293, integration 288/288.
- 2026-10-30: The radar marks the gun dealer and the Večerka mat with small white squares
  when they are in range. Suites: unit 293/293, integration 288/288.
- 2026-10-30: Taxi fares (`TaxiFares`).
  - A car taken from the station rank gets one generated fare after another while the
    player stays at the wheel: pick up a kerbside passenger, drive them 200–600 m, and get
    paid by the distance.
  - The campaign now ignores missions that are not its chapters, so a fare never advances
    the story or offers a story retry.

  Suites: unit 293/293, integration 290/290.
- 2026-10-30: The taxi rank is on the radar, and the roadmap records M9 as built except the
  clothes shop. Suites: unit 293/293, integration 290/290.
- 2026-10-30: Closing cards after KONEC: everyone in the story is fictional, the
  resemblance to the 1990s is not accidental, and a thank-you.
  - Skipped the clothes shop: outfits share the face's seed, and swapping Pavel's body
    mid-game is risky for a cosmetic feature.

  Suites: unit 293/293, integration 290/290.
- 2026-10-30: The title menu has an "Ovládání" panel listing the keys. Suites: unit
  293/293, integration 291/291.
- 2026-10-30: Townspeople more than 220 m from the player are moved, one every 2 s, to a
  pavement 70–150 m away behind the camera.
  - With the player standing in the old town, those within 150 m went from 9 to 22 of 32
    in 40 s.

  Suites: unit 293/293, integration 292/292.
- 2026-10-30: Traffic more than 300 m from the player is moved onto a lane 120–220 m away,
  behind the camera.
  - Respawns (stuck traffic too) now pick any inner lane point, not only lane midpoints.
  - Cars within 250 m went from 5 to 8 of 9 in a minute.

  Suites: unit 293/293, integration 293/293.
- 2026-10-31: Fix: recycling cars and people near the player could box in the police.
  - The police-reach test failed now and then, including on the commit before this one.
  - Recycling now waits while the player is wanted.

  Suites: unit 293/293, integration 295/295.
- 2026-10-31: A synthesised cash-register "till" sound plays on every purchase, respray
  and taxi fare. Suites: unit 293/293, integration 295/295.
- 2026-10-31: Money changes flash under the total for 2.5 s ("+312 Kčs" green, "−40 Kčs"
  red). Suites: unit 293/293, integration 296/296.
- 2026-11-15: A fullscreen toggle in the pause menu, saved in `settings.cfg` under
  `[display]`. Export presets for Linux and Windows and `tools/export.sh`, which builds
  both into the git-ignored `export/`; the Linux build boots headless without errors.
  Suites: unit 294/294, integration 297/297.
- 2026-11-15: Two more weapons: the nůž (a knife: 30 damage, 1.1 m reach, a stab) between
  the market stalls on the main square, and the Samopal 58 army rifle (automatic, 24 damage,
  120 m, a 30-round magazine) behind the rail yard's hut. Long guns share the sawn-off's
  two-handed stance through `WeaponSpecs.is_two_handed`; keys 1–7 pick weapons. Suites:
  unit 296/296, integration 299/299.
- 2026-11-15: Thrown weapons (`Throwable`).
  - The zápalná láhev bursts where it lands into a burning patch: 30 damage a second within
    1.8 m, for 8 s.
  - The granát bounces and explodes after 2.2 s: up to 140 damage within 6 m, behind no
    wall. It floors people close up and wrecks cars near it.
  - Three come with each pickup: bottles by the station square's bins, grenades behind the
    steelworks' guard hut. The next one comes out of the pocket after each throw.
  - Explosion and shattering-glass sounds; the bang is heard twice as far as a shot.
  Suites: unit 297/297, integration 301/301.
- 2026-11-15: A car radio (`CarRadio`). Two synthesised stations: Rádio Kupón 101,1 (a
  126 bpm dance hit, Am F C G with an octave bass and a hook) and Dechovka Hradov (an
  oom-pah polka in B flat with a trumpet tune). It plays whenever the player drives, in
  missions too, over the score. Q turns the dial through both stations and off, and the
  setting stays with the player from car to car. Synthesis adds about 0.65 s on the music
  worker at boot.
  Suites: unit 298/298, integration 302/302.
- 2026-11-15: Next work picked from research on what players like and dislike in the genre
  (GTA threads on Reddit). Liked: free-roam side activities (rampages, gang wars), a world
  to mess about in. Disliked: being trapped in cars, sluggish controls, missions too strict.
  On-foot control was already quick (acceleration 30 m/s², turn rate 12), so it was left alone.
  - Fixed the reload sound playing on after a weapon switch (`Sfx.stop`).
  - E at speed dives out of the car: health lost by the speed, a tumble on the road, and
    the empty car runs on (`CarSeat._bail`, `Player.tumble`).
  - Racketeer crews (`TurfFights`): red beacons behind the Družba boiler house, at the
    steelworks gate and in the rail yard, off the story's places. Stepping in on foot starts a
    fight (standing there when a mission ends does not); put the crew down within
    150 s for 400, 600 or 900 Kčs; a cleared spot stays quiet for 10 minutes (not saved).
    `MissionMarker` takes a colour.
  Suites: unit 298/298, integration 307/307.
- 2026-11-17: Vigilante chases (`VigilanteJobs`), the genre's other loved side job.
  - A patrol car is parked at the avenue kerb outside the police station. Taking it is a
    crime; once the stars are gone, any police car the player drives gets radio calls.
  - Each call spawns a thief's car 90–220 m away on a clear lane, fleeing (`flee`); wreck
    it or stop it within 120 s (`stop_car`). Catch n in a row pays n × 150 Kčs; a miss
    resets the run, and so does leaving the car between calls.
  Suites: unit 298/298, integration 308/308.
- 2026-11-17: Stunt jumps (`StuntJumps`, prop `ramp`): four plank ramps on brick stacks,
  added to the layout by `Hradov.build`, two in Družba, one on an old-town square, one by
  the industrial avenue.
  - Leaving the ground within 4.5 m of a lip at 11 m/s or more slows time to 0.45 until
    the car lands; landing intact 12 m or more from the lip pays 300 Kčs, once per ramp.
  - Paid ramps are saved as `jumps`.
  - A test floods open ground from each run-up to a road, so no ramp sits in a closed
    courtyard (the first old-town pick did).
  Suites: unit 298/298, integration 311/311.
- 2026-11-17: Weapon groups and three more weapons (twelve in all).
  - Keys 1–6 pick a group (`WeaponSpecs.GROUPS`): hand to hand, pistols, shotgun, the Vosa,
    rifles, thrown. Pressing a group's key again steps to the next owned weapon in it.
    The nine-key limit no longer caps the roster.
  - Páčidlo (crowbar): melee, 30 damage, 1.5 m, slower than the bat; borrows the bat's
    sounds (`sounds` in the spec, `WeaponSpecs.sound_id`). By the Družba garages.
  - Pistole Sokol: 34 damage, eight rounds, more kick. Among the scrap behind the chop shop.
  - Opakovačka: a bolt-action rifle, 120 damage (one round drops a man), five rounds,
    1.3 s between shots, 220 m range, 0.12° spread when aimed standing still. By the main
    square's phone booth.
  Suites: unit 299/299, integration 314/314.
- 2026-11-17: Research round three ("what makes a world feel alive", r/gaming): things
  happening without the player, above all "random crimes going on", and the world reacting
  to what the player does. First answer: street muggings (`StreetEvents`).
  - Every 70–130 s of free roam (no mission, no stars) a mugger jumps a townsperson
    25–70 m away, hits them for 2.5 s, then runs from the player.
  - A blinking red dot on the radar (`Minimap.alerts`). Beat him below 60 health or kill
    him and the wallet (80–260 Kčs) is Pavel's; hurting a mugger is no crime. Past 140 m
    or 45 s he is gone. A tough victim may fight back on their own.
  Suites: unit 299/299, integration 316/316.
- 2026-11-17: Police chases in town, the other half of "random crimes and the police
  responding". Street events now pick a mugging or a chase at even odds.
  - A stolen car starts on a clear lane 60–160 m away and flees (`StoryDriver.flee`); a
    patrol car with its siren on starts 22 m behind and chases it (new `StoryDriver.chase`,
    rerouting to the quarry every 3 s). The stolen car is on the radar.
  - Wreck the stolen car: the police pay 300 Kčs. Past 260 m or after 90 s both cars go.
  - `LaneGraph.open_spots` finds clear lane spots for this and for the vigilante jobs.
  - Getting into a car with a scripted driver now takes the wheel from them (`CarSeat`),
    as carjacking traffic always did.
  Suites: unit 299/299, integration 318/318.
- 2026-11-17: Research round four (Vice City asset threads): owning businesses that pay
  is a loved money sink, but grinding for the price is not. Answer, fitting 1991:
  privatisation (`Businesses`).
  - Herna Eso 1500/150 a day, Hospoda U Kotle 2500/250, Trafika na náměstí 1000/100: a
    gold mat by each door (gold squares on the radar), E to buy.
  - At 06:00 every game day (24 real minutes) the takings of everything owned come in.
  - Owned businesses are saved as `businesses`.
  Suites: unit 299/299, integration 320/320.
- 2026-11-22: Speeding tickets (`TrafficStops`), the "world reacting to the player" item
  from research round three, and a small risk to fast driving that is not a shootout.
  - One of the nine traffic cars (a lidovka slot, so the mix of kinds is unchanged) is a
    police patrol with an officer at the wheel.
  - Over 22 m/s (about 80 km/h) within 30 m of it: siren on. Stopped (under 1 m/s) within
    8 s: a 100 Kčs fine. Still moving, or out of the car: new crime `EVADING`, one star.
  - After a stop the patrol leaves Pavel alone for 60 s; it ignores him while wanted, on a
    mission, or once the patrol car is stolen or wrecked.
  - Fixed on the way: the first round of a Samopal or Vosa burst carried the recoil of a
    round not yet fired, so an aimed burst could miss at 25 m; and the bolt-rifle test's
    target stood inside a climbing frame. Both made the arsenal tests flaky.
  Suites: unit 299/299, integration 323/323.
- 2026-11-23: After moving to the shared engine, the soak test found the traffic patrol
  stuck for 30 s behind a pedestrian who stood at its bumper. The walker counted the car it
  only grazed as a blocker while the car waited for the walker. Fixed in the engine
  (`Pedestrian._blocked` waits only for what the walk heads into) and pulled in; a new
  pedestrian test brushes past a stopped car's bumper.
  Suites: unit 103/103, integration 313/313.
- 2026-11-23: Research round five (GTA pedestrian discussions): players single out
  passers-by who react out loud to what the player does. Townspeople remarks (`Remarks`).
  - Bumped into, aimed at with a gun (a tough one answers back), passed at speed in a car,
    or stared at from close by for 2 s: the person says a 1991 Czech line, shown over their
    head for 2.8 s.
  - Each person speaks at most every 20 s and the town at most every 3 s, so it stays rare.
  - Suites ran together with the brawls below.
- 2026-11-23: Street brawls, the "a fight" street event from round three; street events
  now pick a mugging, a police chase or a brawl at even odds.
  - A drunk turns up 3 m along the pavement from a passer-by and goes for him; the
    passer-by stands and hits back. People within 15 m stop and watch, and every few
    seconds one of them shouts (`Remarks.Cause.BRAWL`). On the radar while it lasts.
  - Put the drunk down: the man he went for pays 120 Kčs. Left alone, it ends when one is
    beaten or after 25 s, and the watchers walk on.
  - Fixed on the way: a mugger (and now the drunk) appeared on the walk node under the
    victim's feet before being moved beside him, which lifted the victim onto his head and
    carried him along; both are now placed before they enter the world.
  Suites (remarks and brawls together): unit 103/103, integration 317/318. The miss was the
  soak: a traffic car stood still 31 s about 480 s in (blocked by nothing). Five reruns of
  the soak passed, so it is intermittent; not yet traced.
- 2026-11-23: First-person view from the engine (addon d89eee6), wired in `Main`: V on foot
  switches between Pavel's eyes and over the shoulder. A drive is always seen from behind
  the car, and the chosen on-foot view comes back on getting out. Listed in the README
  controls and on the title's help panel.
  Suites: unit 103/103, integration 320/320.
- 2026-11-23: Engine addon 55b1121 pulled (stuck-pose recovery, planted feet, first-person
  polish). Suites: unit 103/103, integration 319/320: the stunt-jump test hits an engine
  error in foot planting (an axis not normalised in `BodyMesh._reach`), reported to the
  engine session for a fix.
- 2026-11-23: Research round six (GTA small details players love): a different line of
  dialogue when a mission is retried. `Campaign.retold`: a retried mission skips its
  opening briefing (the talks before the first thing the player does; a talk that records
  a choice stays) and whoever gave it says one short line instead. The journalist, when the
  briefing is the frame story, has her own line. Two new runner tests; the runner file
  passes 11/11.
- 2026-11-23: Engine addon 85569ad pulled (the foot-planting fix, registries for sounds,
  textures and cars, lock-on camera, graphics quality setting). Nothing in the game used
  the removed `CarBuilder.SHAPES` or `CarParts.STYLES`.
  Suites: unit 103/103, integration 322/322 (the retry change included).
- 2026-11-23: Research round seven (GTA "world feels alive" threads and the Comes Alive
  mod): overheard pedestrian chatter. `Remarks` now starts a chat about every 25 s: two
  free walkers within 3 m of each other and 25 m of Pavel stop, face each other and trade
  one of six 1991 small-talk exchanges, then walk on. A brawl that claims either of them
  takes precedence. One new remarks test.
- 2026-11-23: Engine addon 68755e8 pulled: in first person Pavel's own arms hold the weapon.
  Suites (with the chats): unit 103/103, integration 323/323.
- 2026-11-23: Engine addon 0ac26fb pulled: finger bones, so hands close on what they hold
  and make fists in a fight. Suites: unit 103/103, integration 323/323.
- 2026-11-23: Breakdowns, the road incident the Comes Alive mod and its players ask for, and
  a fix: brawls were never in the event picker (only tests started them), so the README's
  "even odds" was wrong. `StreetEvents.events()` now lists all four and the timer picks one.
  - A car stops in its lane 30–90 m away with smoke from the engine; its driver waits by
    it, on the radar, and asks for help when Pavel comes near.
  - Stand at the engine for 3 s: 80 Kčs, the smoke stops and the car drives off. Take the
    car instead and the driver reports it as a carjacking. Gone after 90 s or 260 m.
  - Three new street-event tests (the picker, the fix, the theft).
  Suites: unit 103/103, integration 326/326.
- 2026-11-23: Task A1 (soak stall) done. Six debug soaks all failed on an engine error,
  "Trying to cast a freed object" in `TrafficDriver._blocking_loop`. The deadlock check
  followed other drivers' `blocked_by` to a car freed since their last frame (street
  events clear their cars). The error aborted that car's whole physics tick, which froze
  it: the "standing still, blocked by nothing" failure. engine-9b fixed it in addon
  fb29486, with a unit test reproducing the error. After the pull, the soak passed 10 runs
  out of 10 with no car standing over 25 s.
  Suites: unit 103/103, integration 326/326.
- 2026-11-23: Task A2 (headless material noise) done. A wrecked car was burnt through
  `material_override` on a body mesh whose one surface has no material, and freeing it made
  the renderer query that null material: 19 errors per run, one in each test that frees a
  wreck. engine-9b moved the burn to a surface override in addon 835aaa3 (with an engine
  test); `test_car.gd` now checks the surface override. Integration runs print no material
  errors.
  Suites: unit 103/103, integration 326/326.
- 2026-11-23: Task A3 (title-screen orphans) done.
  - The chapter list and the controls panel were built up front but entered the tree only
    when opened, so a title that never opened them leaked both. They are now added hidden
    in `_build_menu`.
  - The world cells that entering the game unloads were queued for freeing when the test
    ended. The two tests that start a game wait one frame at the end.
  - `test_title_screen.gd` reports 0 orphans. Two other tests still leave some (task A7).
  Suites: unit 103/103, integration 326/326.
- 2026-11-23: Task A4 (fictional-names audit) done.
  - Listed every capitalised word in the game's strings and grepped for about 40 real
    brands, people and places. The only finds besides the three remarks fixed earlier were
    offstage places in the story (Vienna, Cyprus, Prague, Crimea).
  - Martin's ruling: keep them. Distant real geography may be named in dialogue as offstage
    places only. Recorded in the story spec and the README rule.
  - New `tests/unit/test_fictional_names.gd`: it fails on any denied name in a string in
    `scripts/`, and checks that its pattern catches names with Czech endings. A `\b` would
    never have matched a leading "š".
  Suites: unit 105/105, integration 326/326.
- 2026-11-24: Task A5 (camera under awnings) done.
  - Shop awnings already had a camera collider in the engine's `BuildingBuilder`. The
    market-stall canopy did not: the spring arm passed through it, and the canopy hid
    Pavel. engine-9b added a box over it in addon ac2caac (pulled as b32ee18, with
    cheaper crowds). A render check shows the camera now stays under the canopy.
  - The first full run on that engine failed the soak test: a traffic car stood behind
    the breakdown event's driver. He waited in the lane, so a car that overtook the
    broken car stopped for him when it pulled back in. He now waits 2.6 m to the kerb
    side (`StreetEvents.waiting_point`), and the breakdown test checks that he is clear of
    the lane.
  Suites: unit 105/105, integration 326/326; four extra soaks passed.
- 2026-11-24: Task A6 (teleport resumed after the player was freed) done. `Player.teleport`
  waits two physics frames before making the player solid again. Two tests ended inside
  that wait (`test_respawn_loads_home_first`, `test_exit_puts_player_left`) and freed the
  player under it. The game never frees the player mid-play, so the engine is unchanged,
  and both tests now wait the teleport out.
  Suites: unit 105/105, integration 326/326, no "Resumed function" errors.
- 2026-11-24: Task A7 (remaining orphans) done, and with it area A.
  - Both leftovers were nodes already queued for freeing when the test ended, not leaks:
    `test_unload_then_reload_same_nodes` (5143: world cells after `unload_all`) and
    `test_an_ally_rides_along_and_gets_out` (1: the PhysicalBoneSimulator3D of Brko's
    seated body, freed when he gets out). Each test waits one frame at the end.
  - Area A's bar is met. The integration run reports no orphans, and its only `ERROR`
    lines are the 7 that tests provoke on purpose (bad layout, bad save, malformed
    mission, an invalid weapon). The soak has passed 14 runs in a row since the traffic
    fix.
  Suites: unit 105/105, integration 326/326.
- 2026-11-28: Engine addon 3312efe pulled (03840c8). Merged props keep every part: the
  Marian column has its steps and pedestal again (render-checked). The camera snaps along
  with a teleported player instead of gliding across the city. `FollowCamera.punch` is new
  and not wired; it belongs to area C.
- 2026-11-28: Task A8 (act two failed after act three) done.
  - In the police-captain mission Mareš's car spawned on the roof of the patrol car that
    `main.gd` parks for the vigilante jobs. Both stood at `(hq.x + 8, AVENUE_Z + 2.5)`,
    although the parking comment said "the other side of the door". Whether his car landed
    on the roof or shoved it aside hung on tiny timing differences, so tests run earlier
    in the process tipped it.
  - The patrol car now parks 18 m west of the door (`Main.PATROL_PARK_X`). A new vigilante
    test checks that every story car spawns more than 6 m from it; on the old spot it fails
    with a gap of 0 m.
  - A first guess, moving traffic off story spawn spots, was reverted, since its own test
    showed it was not the cause.
  Act three then act two passes 12/12. Suites: unit 105/105, integration 327/327, no
  orphans, only the 7 provoked errors. Area A is done.
- **2026-11-28, full-scale plan.** Martin asked for a game the size of the big 2000s crime
  sandboxes. `2026-11-28-full-scale.md` orders areas C–I into phases S1–S6 and adds the
  rest (region, towns, vehicles, a long story). Area B no longer blocks the code work.
- **2026-11-28, C1 (S1.1): graphics quality in the pause menu.** A "Kvalita obrazu" list
  (Nízká / Střední / Vysoká) sets `Settings.quality` and calls `Main.apply_quality`, which
  runs `GraphicsQuality.apply` and turns glow off only on LOW (the night look needs it).
  A first boot, or an older settings file, starts at MEDIUM, because HIGH adds SSAO and SSIL.
  Render check: LOW has no sun shadows, HIGH has them. Suites: unit 105/105, integration
  328/328, no orphans, only the 7 provoked errors.
- **2026-11-28, C2: settings problems at boot.** When `Settings.load` lists bad values,
  the HUD shows "Nastavení: některé hodnoty byly neplatné, použity výchozí." for 6 s. The
  engine already warns each value with its key. Test: a non-numeric sensitivity keeps the
  default and shows the line. Suites: unit 105/105, integration 329/329, no orphans, only
  the 7 provoked errors.
- **2026-11-28, C3 skipped: lock-on aiming.** The game has no gamepad support, and the plan
  says to skip it then: players dislike lock-on forced on a mouse. Revisit with gamepad
  support.
- **2026-11-28, C4 dropped: chase camera for events.** Render check during a police chase:
  the wider framing (2.4 m up, 9.5 m back) shows a little more road but shrinks the cars
  being chased, so it reads no better than the normal car camera, which already widens its
  field of view with speed. `FollowCamera.chase` also takes mouse look away mid-drive.
  Kept the normal camera.
- **2026-11-28, S1.1 closed.** C5 (registries) waits for a sound task, as its plan says, and
  C6 waits for the engine's outfit registry, which has not landed. Next: S1.2, the engine
  traffic pull.
- **2026-11-28, S1.2: engine traffic pull (09338d4).** Crossings of road centre lines are
  now junctions (Hradov's lanes 68 to 100, junctions 25 to 33), with kerbside parking and
  smarter traffic drivers. `test_running_from_the_patrol_makes_you_wanted` failed because
  its helper put Pavel's car 6 m beside the patrol; with the patrol on a new lane that spot
  sank the car 1.5 m and tilted it, so he could not get out. The helper now starts him
  10 m behind the patrol on its own lane (3/3). Act two passed in the full run, which
  engine-50 had seen fail; watch it. Suites: unit 105/105, integration 329/329, no orphans,
  only the 7 provoked errors.
- **2026-11-28, S1.3: frame budget per cell (H1 in part, H2).** The bench takes
  `--quality=` and prints peak draw calls and triangles, which do not depend on machine load.
  With other sessions loading the CPU: LOW 27 fps and 539 draw calls, MEDIUM 15 fps and
  1210, HIGH 11 fps and 1359. `FrameBudget` sets 640 surfaces and 64 k triangles per
  256 m cell, against today's heaviest of 561 (the old-town market) and 53 k (the estate
  towers). A test builds every cell of the city and checks it, so new districts must fit.
  H2: `QualityProbe` times 3 s at HIGH on a first boot and picks HIGH (≥ 40 fps), MEDIUM
  (≥ 25) or LOW, then saves it. On this machine under load it picked LOW after 21 s. The H1
  fps gate on a cool machine is still owed. Suites: unit 106/106, integration 332/332, no
  orphans, only the 7 provoked errors.
- **2026-11-28, engine pull 6abf6bf.** Parked cars sleep frozen until something comes near,
  walkers out of view pose 15 times a second, and `WeaponSpecs.register` lets the game add
  weapons. Suites: unit 106/106, integration 332/332, no orphans, only the 7 provoked
  errors. S1.4 (Population for a large map) is asked of engine-50; S1.6 goes ahead meanwhile.
- **2026-11-28, S1.6: world map and a radar that scales.** `MapIndex` buckets the layout's
  map shapes by 256 m cell, so the radar draws only nearby shapes instead of walking the
  whole layout every frame. The radar eases from 160 m to 320 m across at driving speed. M
  opens `WorldMap`: the whole region on one screen, paused, showing the player, home, shops
  and the mission. A left click sets a waypoint, shown on the radar (on the rim when far);
  a right click or arriving within 20 m clears it. Render-checked. Suites: unit 108/108,
  integration 335/335, no orphans, only the 7 provoked errors.
- **2026-11-28, S2.1: region design note.** `specs/2026-11-28-region.md`: Hradovsko,
  6 × 6 km (576 cells). It has three towns: Hradov grown to 2 × 1.6 km, the spa and garrison
  town Lázně Kamenec, and the border town Hraničná. Between them lie villages, the
  cooperative farm, a reservoir, a forest ridge, an airfield and an unfinished motorway,
  with 25 km of road and 9 km of rail. Terrain keeps towns on flat pads at y = 0, so nothing
  in town changes; height lives only in the countryside, with roads graded. Hradov is moved
  by a layout offset once its absolute positions are made relative. The note also has
  densities for the Population request, the countryside cell budget (about 120 surfaces)
  and activities per place. Draft; three questions are open for Martin.
- **2026-11-28, S2.5 prep: the city can be built at an offset.** `Hradov.origin` (zero for
  now) moves the whole built layout through `LayoutShift.move_by`, and every city position
  the game uses at runtime goes through `Hradov.at`, `xz`, `rect` or `avenue_z`: the gun
  dealer, the ramps' lips, the patrol's parking, the taxi rank, the title orbit, and
  absolute story spots in acts one to three. Tests:
  - built at (1024, 1536), every Vector3 in all 15 missions is the same plus the offset;
  - the game booted there puts the dealer, ramp and player spawn at the same plus offset;
  - a guard fails if the engine adds an `EstateLayout` field that `LayoutShift` does not know.
  Done ahead of S2.2–S2.4, which wait on the engine. Suites: unit 110/110, integration
  338/338, no orphans, only the 7 provoked errors.
- **2026-11-28, S3.1 (Hradov's part): forty car models.** `CarCatalogue` registers 40
  fictional models with `CarSpecs`, made from ten body classes (saloon, hatch, estate, coupé,
  van, pickup, off-roader, limousine, sports, minibus) in three eras (old Eastern chrome,
  80s black plastic, a 1991 Western import). Each model sets its length, power and
  two-stroke engine, plus how common it is. The bazaar, the station rank, street events and
  vigilante thieves use them; mission `spawn_car` accepts any registered kind. Special cars
  (ambulance, the general's limousine) never appear as passers-by.
  - Tests: every model validates, registers and is named once; every model stands upright
    and drives straight; the fictional-names test passes. Render-checked in two line-ups.
  - Traffic still uses the engine's three, since Population picks them; that is asked of
    engine-50.
  - Suites: unit 113/113, integration 339/339, no orphans, only the 7 provoked errors.
- **2026-11-28, S3.5: thirty weapons.** `WeaponCatalogue` registers 18 fictional weapons
  with `WeaponSpecs.register`, each drawn and heard as a built-in it resembles and sitting in
  that weapon's number-key group:
  - melee: knuckles, machete, pipe, shovel, hockey stick, chain;
  - pistols: a revolver, a pocket pistol, a target pistol;
  - shotguns: a double barrel, a pump;
  - machine pistols: two;
  - rifles: a carbine, a scoped hunting rifle, a light machine gun;
  - thrown: dynamite, firecrackers.
  The gun dealer has a third mat, the rack, which sells the cheapest gun not yet owned (seven
  guns, 100–1800 Kčs). The heavy ones wait for the garrison dealer in Kamenec. Saves and
  mission `give` steps accept any registered weapon. Layout pickups of the new weapons wait
  on the engine (`PICKUP_KINDS`); the real-sounding "Samopal 58" is raised with engine-50.
  Suites: unit 115/115, integration 340/340, no orphans, only the 7 provoked errors.
- **2026-11-28, D1 (S4.1): passers-by remember Pavel.** `Grudges` records whoever Pavel hits
  (`Arsenal.fired`) or aims at (a new `Remarks.spoke` signal with the GUN cause) for 5 game
  hours. When he comes within 10 m in their sight, they say a line. Then a tough one attacks
  him; anyone else backs away, and someone he hit calls the police (one star), but not during
  a mission. One reaction per grudge. Tests: a hit is remembered and answered with a call, a
  tough one fights, a grudge fades, a threat is remembered without a call. Suites: unit
  115/115, integration 344/344, no orphans, only the 7 provoked errors.
- **2026-11-29, S1.4 wiring on engine 83cc950 (Population for a large map, terrain).**
  - Main passes `Hradov.density`: old town 1.0, estate 0.8, works 0.45, outside town 0.02.
  - Main passes `CarCatalogue.pick`, so traffic drives all 43 models.
  - Any jump of over 60 m in a frame (respawn, retry, loaded save, chapter replay) now
    calls `refill_around`, so the streets there fill at once.
  - `test_far_traffic_comes_back_behind_the_camera` now runs with a pool of one car: with
    the rest about, the density is met and the far car is parked instead.
  - `LayoutShift` lists `terrain` as unmoved and refuses to move a layout that has terrain.
  - The refill exposed an engine bug: two walkers placed on one walk node flung each other
    to NaN and hung `test_vigilante`. Engine-50 found and fixed it (762bbae, spots kept
    1.5 m apart).
  - Before that fix: unit 117/117, integration 343/343 without `test_vigilante.gd`, no
    orphans, only the 7 provoked errors. S1.4 is ticked once the full suite passes on the
    fixed engine.
- **2026-11-29, S2.2 (Hradov's part, first cut): a test region with terrain.** `Region.build()`
  holds:
  - the city on its flat pad at the origin;
  - a 3.5 km country road east over a 45 m ridge to a raised empty pad;
  - a river cut along the south.
  `main.layout_factory = Region.build` boots it. Tests:
  - the city stays at height 0;
  - the ridge rises and the river cuts below;
  - the road never climbs steeper than 8 %;
  - a traffic car drives the country road over the ridge, upright and on the surface.
  Render check: the road runs through a cutting with near-vertical 30 m banks, and country
  roads get town pavements. Both are asked of engine-50 (a bank slope limit, a pavement-free
  country road). Not yet the game's world.
- **2026-11-29, S1.4 closed on engine e53280b.**
  - The walker NaN fix: refill spots are kept 1.5 m apart.
  - Pads win over roads, so the village is level.
  - Banks are never steeper than 1 : 1.5, so the cutting has slopes.
  - The country road takes a grass verge: no pavements, and nobody walks it.
  - `test_far_townspeople_come_back_behind_the_camera` turns the density off, because it
    tests recycling, not whether the street is full.
  - Render checks: sloped cutting; the village a street of family houses (too uniform, for
    S6).
  - Suites: unit 117/117, integration 350/350 with `test_vigilante`, no orphans, no NaN,
    only the 7 provoked errors.
- **2026-11-29, S2.2 and S2.4 in the test region (engine 262e74d, countryside).**
  - `Region` now has woods on the ridge and to the east, and the cooperative's fields
    (wheat, ploughed, rapeseed, meadow).
  - A poplar avenue lines the road out of town, with hedges between the fields.
  - `LayoutShift` moves forests, fields and hedges.
  - A test keeps a wooded cell and a field cell within `FrameBudget`.
  - Render check: the poplar avenue between ploughed land and wheat, and the wooded ridge on
    the skyline.
  - Suites: unit 117/117, integration 351/351, no orphans, no NaN, only the 7 provoked
    errors.
  - The region is not the game's world yet; that is S2.5.
- **2026-11-29, S1.5 measured, blocked on actor LOD.** Bench at LOW (Intel UHD 620, load
  about 4 from other sessions), avg fps by pool:
  - 32 walkers, 9 cars: 52.5;
  - 80 walkers, 9 cars: 30.9;
  - 32 walkers, 30 cars: 33.6;
  - 80 walkers, 30 cars: 14.1.
  Draw calls hardly change (501 to 565): the cost is CPU, about 0.4 ms per walker and
  0.8 ms per car. The pool stays at 32 and 9 (now `Main.PEDESTRIANS` and `Main.TRAFFIC`). Light
  movement for far walkers and cars (actor LOD) is asked of engine-50; the pool grows once
  it lands.
- **2026-11-29, D2 (S4.1): witnesses.** `Witnesses` sits between `CrimeLog` and `Wanted`.
  - A punch, killing or carjacking nobody saw goes unreported.
  - A witness (the nearest within 30 m who can see Pavel; a punched victim always knows) runs
    off and calls it in 8 s later, shown on the radar. Knocking them down or aiming at them
    stops the call.
  - A carjacked driver, and the broken-down car's owner, witness their own car (`call_in`).
  - Gunfire is heard: anyone within 60 m calls at once.
  - With stars already up, or an officer or patrol within 40 m, everything counts at once.
  - Story missions raise stars directly, so they are untouched.
  - Grudge calls go through the witness too.
  - A bug found on the way: a killed victim was picked as their own witness, since the
    killing is reported before the victim is marked dead. Witnesses now check health.
  - The crime, carjack, grudge and street-event tests now wait out the call.
  - Suites: unit 117/117, integration 356/356, no orphans, only the 7 provoked errors.
- **2026-11-29, D3 (S4.1): chats by hour and weather.** Small talk grows from 6 to 18
  exchanges, all fictional:
  - three more everyday ones;
  - morning ones (6–10: rolls, the packed tram, coffee);
  - evening ones (18–23: the pub, the lost match, walking home in the dark);
  - rain ones (rain over 0.5).
  `Remarks.chat_pool(minutes, rain)` picks what fits. Test: the morning pool has rolls and
  no pub talk, a wet evening has both evening and rain talk, and two o'clock has only the
  everyday. Suites: unit 118/118, integration 356/356, no orphans, only the 7 provoked
  errors.

- **S1.5 Densities raised; S3.1 closed.** The engine's actor LOD (8230ec6) runs far walkers
  and cars light. On LOW, 80 walkers and 30 cars went from 14.1 fps to 56.7. Past about 100
  walkers it drops again: 120/36 gives 38.1, and 150/40 gives 34.9. Main.PEDESTRIANS is now
  80 and Main.TRAFFIC 30. The bigger pool showed two stalls:
  - The broken-down car's driver waited at the kerb edge, where an angled car queued behind
    the wreck swept him with its sensor. He now waits mid-pavement, and the engine (6a38db6)
    no longer lets anyone on the pavement block a car.
  - A police car got stuck behind a car that had pulled over for its siren. This passes on
    6a38db6 and has been reported to engine-50 in case it comes back.
  Engine 21a2fb6 also refills nearer the player, so the streets are busy straight after a
  jump. Traffic has picked from CarCatalogue since S3.1, which closes S3.1. Suites: unit
  118/118, integration 356/356, no orphans, no NaN, only the 7 provoked errors.

- **S2.3 Regional roads: held on branch `s2-3-roads` (69a036a).** Region is now the region
  note's 6144 m square with Hradov at (2000, 2600):
  - state road 1 to Hraničná;
  - state road 2, a serpentine over the ridge to Kamenec;
  - the country road through Dolní Lhota and Dolany;
  - a motorway stub (one lane each way, as LaneGraph has) and a dam road.
  Corners are rounded on 20° arcs. The lane graph is strongly connected, the villages and
  town pads are level, the cells keep to budget, and a car drives the hairpins.
  One test fails: the engine's TerrainShape.grade makes a chain of short road pieces a
  staircase, up to 24% locally against the 8% grade, and sharp bends slope across where the
  legs' strips overlap. Engine-50 has a standalone repro. The branch is merged once the
  engine grades chains smoothly.

## Paused 2026-11-29: where things stand and how to resume

Resume with the same prompt:

```
/loop until game in size of gta san andreas.. with graphics, story, possibilities, pedestrians, number of cars, size of map, textures, etc.. write the plan first then go step by step
```

The work is on branch `s2-5-hradov`, which already merges `s2-3-roads` and `campaign`:
- S2.3 regional roads: green.
- S2.5a sídliště Jih, S2.5b the garden colony and S2.5d the station quarter: built.
- The remarks timer fix.
- Merge into `campaign` once both suites are green.

Last full run on the branch: unit 134/134, integration 358 passing and 3 failing:
- **test_police_gate**, spots (300, 150) and (210, 120): the police car stops a few metres
  short and waits there (v 0, nothing beside it within 10 m) until the star decays. Not
  traced further yet.
- **test_soak:** Traffic4 waits for Pedestrian39, who is standing in the road near Družba's
  west-ring zebra at (14, 66). This is probably the walker who cuts across the road, which
  engine-50 could not reproduce. Send them a dump of the walker (velocity, is_on_floor,
  process_mode, brain.previous/target, who last set it).

Waiting on engine-50: water (the S2.5c river front) and a stadium kind (S2.5b's ground).
Next after green: S2.5e hospital and militia barracks, then S2.5f moving the city to
Region.HRADOV_AT.
