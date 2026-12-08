-- Default scenario for ui_shots.lua: E exposes create/add/param/click/mouse/route/shot helpers.
return function(E)
  E.create(1, 1); E.shot("01_one_sample", "Phase Sampler")
  E.add(2, 6); E.shot("02_six_shuffle", "Phase Sampler")
  E.param(10, 5); E.sleep(0.3); E.shot("03_keymap_legacy", "Phase Sampler")
  E.click(876, 214); E.release(); E.sleep(0.2); E.shot("04_keymap_spread", "Phase Sampler")
  E.param(10, 4); E.sleep(0.3); E.shot("05_velocity", "Phase Sampler")
  E.route(2); E.shot("06_route", "Phase Sampler"); E.route(-1); E.release()
  E.param(5, 0); E.param(10, 0); E.sleep(0.3); E.shot("07_filter_off", "Phase Sampler")
  E.add(7, 16); E.param(30, 15); E.sleep(0.3); E.shot("08_sixteen", "Phase Sampler")
end
