# S2.5 Hradov grown

Step plan for S2.5 of `2026-11-28-full-scale.md`. The region note asks for a city of about
2.0 × 1.6 km; today it is 1.2 × 0.4 km. North is the main line at z 14. Growing north would
move every city coordinate the game uses, so the city grows south and east instead. The
region note's names follow the direction: the new estate is **Jih** (south), not Sever.

## Sub-steps, in order

| Step | District | Where (city coordinates) | Engine needs |
|---|---|---|---|
| S2.5a | Sídliště Jih: towers and slabs, the rougher estate | x 0–600, z 420–1000 | none |
| S2.5b | Allotments and the works' football stadium | x 600–1200, z 420–1000 | a stadium (stands, pitch) |
| S2.5c | River front: the Hradůvka, an embankment, two bridges, a weir, the mill disco | z 1000–1150, full width | water |
| S2.5d | Station quarter east: bus station, cheap hotels, pawnshop, tram terminus | x 1200–2000, z 0–600 | none |
| S2.5e | Hospital and the emptied militia barracks | x 1200–2000, z 600–1000 | none |
| S2.5f | The grown city moves into the region at `Region.HRADOV_AT` | | S2.3 merged |

Each sub-step:
- grows `Hradov.SIZE` to cover it;
- connects its roads to the existing ones, so the lane graph stays strongly connected;
- adds its density to `Hradov.density`;
- has a test file that the layout validates, its cells keep to `FrameBudget`, and the
  district has what the region note lists.

## S2.5a Sídliště Jih

- **Roads:** Družba's west ring (x 20) and the old town's street at x 520 run south across
  the tram line. A ring closes at z 980, with a service road through the middle at z 700.
- **Buildings:**
  - four 13-storey towers;
  - long eight-storey slabs along the ring;
  - a shopping centre (`shop` and `pub`) by the middle road;
  - garages on the south edge.
- **Grounds:** a playground, benches, parking lots, trees and lamps on the new roads.
- **Density:** 0.8, as Družba.
- **Tests (`tests/integration/test_estate_jih.gd`):**
  - the layout validates;
  - four towers of 13 floors;
  - the lane graph is strongly connected;
  - a walker can walk from Družba's tram stop to a Jih tower entrance;
  - the densest Jih cell keeps to `FrameBudget`;
  - `Hradov.density` gives 0.8 inside Jih.
