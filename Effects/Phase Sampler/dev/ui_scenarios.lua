-- Default scenario for ui_shots.lua: E exposes create/add/param/click/mouse/route/shot helpers.
return function(E)
  E.create(1, 1); E.shot("01_one_sample", "Variation Maker")
  E.add(2, 6); E.shot("02_six_shuffle", "Variation Maker")
  E.param(10, 5); E.sleep(0.3); E.shot("03_keymap_legacy", "Variation Maker")
  E.click(876, 214); E.release(); E.sleep(0.2); E.shot("04_keymap_spread", "Variation Maker")
  E.param(10, 4); E.sleep(0.3); E.shot("05_velocity", "Variation Maker")
  E.route(2); E.shot("06_route", "Variation Maker"); E.route(-1); E.release()
  E.param(5, 0); E.param(10, 0); E.sleep(0.3); E.shot("07_filter_off", "Variation Maker")
  E.add(7, 16); E.param(30, 15); E.sleep(0.3); E.shot("08_sixteen", "Variation Maker")
end
