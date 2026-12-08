-- @noindex
-- Render scenarios for dev/audio/render_harness.lua. Param indices are 0-based (slider N = index N-1):
-- 0 pitch,1 inharm,2 decay,3 tilt,4 body mix,5 bright,6 drive,7 punch,8 warmth,9 spread,10 strike pos,
-- 11 morph x,12 morph y,13-16 corners A-D,17 mallet,18 output,20 shimmer,21 tension,22 key track,
-- 23 shape (0 material, 1 bar, 2 plate, 3 shell, 4 drum, 5 tube), 24 size (%)
return {
  { name = "hits_wood", input = "hits.wav", len = 6, params = { [11] = 0, [12] = 0 } },
  { name = "hits_steel", input = "hits.wav", len = 6, params = { [11] = 1, [12] = 0 } },
  { name = "drums_glass", input = "drums.wav", len = 8, params = { [11] = 0, [12] = 1 } },
  { name = "drums_default", input = "drums.wav", len = 8 },
  { name = "tone_bell", input = "tone.wav", len = 5, params = { [13] = 9, [11] = 0, [12] = 0 } },
  { name = "morph_sweep", input = "hits_fast.wav", len = 8,
    env = { { param = 11, pts = { {0, 0}, {4, 1}, {8, 0} } }, { param = 12, pts = { {0, 0}, {2, 1}, {6, 0}, {8, 1} } } } },
  { name = "pitch_sweep", input = "hits_fast.wav", len = 8, params = { [11] = 1, [12] = 0 },
    env = { { param = 0, pts = { {0, -12}, {8, 12} } } } },
  { name = "decay_sweep", input = "hits_fast.wav", len = 8, env = { { param = 2, pts = { {0, 0.2}, {4, 6}, {8, 0.2} } } } },
  { name = "scrape_stone", input = "scrape.wav", len = 5, params = { [11] = 0, [12] = 1, [15] = 4 } },
  { name = "steps_wood", input = "steps.wav", len = 6, params = { [11] = 0, [12] = 0 } },
  { name = "midi_vel_steel", len = 7, params = { [11] = 1, [12] = 0 }, notes = { {t=0.100,pitch=60,vel=127},{t=0.470,pitch=60,vel=90},{t=0.840,pitch=60,vel=60},{t=1.210,pitch=60,vel=30},{t=1.580,pitch=60,vel=127},{t=1.950,pitch=60,vel=90},{t=2.320,pitch=60,vel=60},{t=2.690,pitch=60,vel=30},{t=3.060,pitch=60,vel=127},{t=3.430,pitch=60,vel=90},{t=3.800,pitch=60,vel=60},{t=4.170,pitch=60,vel=30},{t=4.540,pitch=60,vel=127},{t=4.910,pitch=60,vel=90},{t=5.280,pitch=60,vel=60},{t=5.650,pitch=60,vel=30} } },
  { name = "midi_keytrack_bell", len = 7, params = { [13] = 9, [11] = 0, [12] = 0, [21] = 40, [22] = 1 }, notes = { {t=0.10,pitch=48,vel=110},{t=0.50,pitch=52,vel=110},{t=0.90,pitch=55,vel=110},{t=1.30,pitch=60,vel=110},{t=1.70,pitch=64,vel=110},{t=2.10,pitch=67,vel=110},{t=2.50,pitch=72,vel=110},{t=2.90,pitch=60,vel=110},{t=3.30,pitch=55,vel=110},{t=3.70,pitch=48,vel=110},{t=4.10,pitch=60,vel=110},{t=4.50,pitch=72,vel=110},{t=4.90,pitch=48,vel=110} } },
  { name = "midi_tension_metal", len = 7, params = { [11] = 1, [12] = 0, [17] = 2, [20] = 60, [21] = 80 }, notes = { {t=0.10,pitch=60,vel=127},{t=1.20,pitch=60,vel=60},{t=2.30,pitch=60,vel=127},{t=3.40,pitch=60,vel=90},{t=4.50,pitch=60,vel=40},{t=5.60,pitch=60,vel=127} } },
  { name = "shape_sweep", input = "hits_fast.wav", len = 8, env = { { param = 23, pts = { {0, 0}, {4, 5}, {8, 0} } } } },
  { name = "size_sweep", input = "hits_fast.wav", len = 8, env = { { param = 24, pts = { {0, -100}, {4, 100}, {8, -100} } } } },
  { name = "drum_large", input = "hits.wav", len = 6, params = { [23] = 4, [24] = 60, [11] = 0, [12] = 0 } },
}
