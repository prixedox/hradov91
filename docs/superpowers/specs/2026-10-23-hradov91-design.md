# HRADOV '91 — Design (free-roam foundation + first prototype)

Title: **HRADOV '91** (Czech subtitle: *Devadesátky*). An original open-world action game set in a fictional Czech/Slovak city in the
wild early 1990s ("divoká devadesátá"): the years after the Velvet Revolution, when state
property was being privatised, black-market money changers worked the streets, car theft and
racketeering boomed, and post-Soviet and Balkan gangs moved in.

## Intent

The user wants a game with the free-roam scale and feel of a PS2-era open-world crime game:
a large map, many weapons, cars to steal, police that chase you, and a low-poly look. There is
**no story for now**; free roam comes first. It must be **its own game**: no copied map, names,
characters, missions, music or assets from any existing title. Only genre mechanics are shared.

The setting is the differentiator. Nobody has made this game about post-1989 Czechoslovakia:
panel housing estates, two-stroke cars, kiosks and non-stop bars, ex-army surplus guns,
privatisation sharks in German luxury sedans.

## Goals

- A free-roam sandbox that, by the end of the roadmap, approaches a PS2-era open-world map in
  scale (target about 6 × 6 km, city plus countryside) and weapon count (target 30+).
- A low-poly, early-2000s look where **every texture is generated in code** (procedural
  `Image`s and shaders) and **every mesh is built in code** (primitive meshes and `ArrayMesh`).
  No imported models or texture files.
- Grow in small, playable milestones. Each milestone ends with something the user can play.

## Non-goals (for now)

- Story, cutscenes, voiced dialogue, missions with scripted plots.
- Multiplayer.
- Mobile or console builds (desktop PC first; the `fps` project's Android work can be reused
  later).
- Realistic or photographic graphics.

## Anti-goals (a failure even if it works)

- Anything recognisable as a copy of an existing game: its map layout, district or street
  names, gang names or colours, characters, logos, radio stations.
- Real people (real 1990s criminals, politicians, victims) as characters.
- Real trademarks used as names: car makes, gun manufacturers, shop chains. Everything uses
  fictional names that evoke the era.
- A prototype that is "big but empty": scale grows only after a small area feels alive.

## Setting research (what the period looked like)

Grounded in the research done for this design:

- **Crime:** car theft and organised prostitution were the most widespread mafia activities of
  the 1990s, with drugs joining by the mid-decade. Post-Soviet groups arrived right after 1990;
  Balkan groups were the first big syndicates in Slovakia. Turf wars between local, Ukrainian,
  Yugoslav and Russian gangs led to car bombings in the mid-90s. Police were inexperienced with
  organised crime. Sources: [advokatnidenik.cz](https://advokatnidenik.cz/2019/09/23/mafie-se-od-1989-posunuly-od-kradezi-aut-k-ekonomicke-kriminalite/),
  [OCCRP](https://www.occrp.org/en/unfinishedlives/how-the-mafia-came-to-slovakia),
  [SME/Reuters 1996](https://www.sme.sk/c/2047959/crime-wave-spurred-by-gang-wars-hits-slovakia.html).
- **Housing:** about a third of Czechs lived in prefab panel blocks (*paneláky*) grouped in
  large estates (*sídliště*). After 1989 the flats were sold cheaply to tenants.
  Source: [Wikipedia: Panelák](https://en.wikipedia.org/wiki/Panel%C3%A1k).
- **Cars:** high-mileage, rust-prone Eastern-bloc cars were the everyday fleet: rear-engine
  sedans, the new front-drive hatchback of 1987–95, two-stroke East German cars, Soviet sedans.
  Imported (often stolen) German luxury sedans were the gangster's status symbol.
  Source: [Wikipedia: Škoda Favorit](https://en.wikipedia.org/wiki/%C5%A0koda_Favorit).
- **Street details** (from general knowledge of the period): newspaper kiosks, corner shops,
  non-stop pubs, slot-machine halls (*herny*), currency changers (*veksláci*) outside hard-currency
  shops, rows of lock-up garages, carpet-beating frames and metal climbing frames between blocks,
  boiler-house chimneys, trams and articulated buses, tracksuits and mullets, early graffiti on
  grey concrete, the white-and-green police cars of the new police force.

## The world

- **City:** fictional *Hradov*, a mid-sized industrial city mixing Ostrava, Brno and Bratislava:
  a river, an old town, factories, estates, a railway yard and countryside towards a border.
- **First district (the prototype):** *Sídliště Družba*, a panel estate on the edge of town
  where the player "lives". About 400 × 400 m: four to six panel blocks of 8–12 floors, a
  ring road plus inner service roads, parking lots, a row of lock-up garages, a playground with
  climbing frames and carpet beaters, a corner shop (*večerka*), a kiosk, a non-stop pub, a
  slot-machine hall, a boiler house with a chimney, a tram stop with a stretch of track, scrubby
  grass and trees. It is original: laid out from what a real estate of the period contained,
  not from any game map.
- **Later districts** (roadmap): old town, industrial zone and steelworks, railway yard, river
  port, villa quarter (where the new rich live), city centre with hotels and a hard-currency
  shop, countryside, the border crossing.

## Look

- Low-poly geometry built in code: boxes, prisms and extruded shapes, around 300–1500
  triangles per car or character, PS2-era density.
- Procedural textures generated at load time into `ImageTexture`s or written as shaders:
  panel facades (grid of slabs, windows, balconies, stains, varied curtains), asphalt with
  cracks and paint, paving, brick, rust, grass, concrete, graffiti tags (random strokes), shop
  signs (rendered text), car paint with dirt. Generated textures are cached by seed.
- Low resolution on purpose (64–256 px), nearest or linear filtering, vertex colours for
  ambient occlusion, distance fog, a simple day/night cycle.

## Core free-roam systems (whole roadmap)

On foot (third-person), cars (steal, enter, drive, exit, damage), pedestrians, traffic,
weapons and combat, health and armour, wanted level and police response, shops (weapons, food,
clothes, garage), money, saving, map and minimap, radio (procedurally generated music, later),
day/night and weather, world streaming for scale.

## First prototype scope (Milestones M0–M5)

A single-district vertical slice in Sídliště Družba:

1. Walk around the estate in third person, with a camera that follows behind you.
2. Get into parked cars (steal them), drive with arcade-leaning handling, get out.
3. Pedestrians walk the pavements; a few cars drive the roads.
4. Fists, a baseball bat and one pistol; health; death and respawn at home.
5. Hitting people or stealing cars raises a wanted level (1–2 stars); police cars come and
   officers chase you; it wears off when you escape.
6. Day/night cycle, HUD (health, money, wanted, weapon/ammo), minimap, save/load.

## Decided (the "how")

- **Engine: Godot 4.7.2-stable with GDScript** *(builder's call: the user's `fps` project
  already uses it, with working bots, navigation, weapon data, deterministic GUT tests and a
  headless soak. Godot's vehicle physics and streaming suit a big open world better than the
  browser.)*
- **Tests: GUT 9.7.1**, vendored like in `fps`, run headless with `--fixed-fps 60`.
- **Procedural everything:** no `.glb`, `.png` or `.wav` files in `assets/`; content is code
  and data.
- **Fictional naming for every brand.**

## Left to the builder

Exact handling numbers, texture palettes, the estate's exact layout, AI parameters, and the
point at which world streaming must be introduced (no later than the second district).
