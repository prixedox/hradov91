# H. Look and performance: detailed plan

**Goal:** steady frame rates on weak laptops and a few showpiece views. Area H in
`tasks.md`.

## H1. The M6 bench, again

1. Bench with `tools/bench_streaming.gd` on mains power with a cool machine: let it idle
   10 minutes first, and log the CPU temperature.
2. The gate: 3 × 3 cells at 90 % or more of the 1 × 1 fps, and no frame over 50 ms after
   the first second.
3. Run it at each `Settings.quality` level (C1). If LOW passes, the gate is met, provided
   the game picks LOW on weak GPUs (H2).
4. Record the results in the roadmap's M6 status.

## H2. Pick a quality level automatically

1. On first boot (no `settings.cfg`), run a 3-second bench at HIGH behind the title. If
   the average is under 40 fps, pick MEDIUM; under 25, pick LOW. Save the choice.
2. The player can still change it in the pause menu.
3. Test: with a forced low fps reading, the first boot picks LOW.

## H3. The industrial zone at night

1. Furnace glow: an emissive mouth with an OmniLight3D that flickers.
2. Sparks: CPU particles at the pour, at random intervals.
3. Lit crane cab and yard lamps on the rail yard. Use the existing `NightLights` pattern.
4. Render-check at 23:00 from the avenue and from the yard. Compare with day.

## H4. Remark labels at distance

The labels are world-size (pixel_size 0.006), so beyond about 15 m they are unreadable.

1. Scale the label with the distance to the camera, clamped so it never grows past twice
   its size, or fade it out past 20 m.
2. Render-check at 5 m, 15 m and 25 m.
