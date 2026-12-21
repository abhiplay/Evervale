# Oliver, realistic-proportion standing poses (unwired alternative)

Eight standing poses cut from the owner's unlabelled sheet `docs/oliver_turnaround_reference_2.webp` (sheet B, realistic
proportions), keyed from the baked checker background, scaled so the front pose is 495 px tall and anchored like the walk
frames (300 x 667, feet on row 640, torso centre on x 150): `idle_<direction>.png`.

Nothing loads these. To use them instead of the chibi poses in `../idle/`, change the `idle_file` entries in
`data/oliver_animations.json` to `res://assets/characters/oliver/alt_realistic_idle/idle_<direction>.png`. They are a
different style from the chibi walk (taller, slimmer), so they match the walk only if the realistic walk is used too.
