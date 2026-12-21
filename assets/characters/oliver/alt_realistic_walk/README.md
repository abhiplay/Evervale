# Oliver, realistic-proportion walk (unwired alternative)

Four-direction realistic adult Oliver walk (Figma node 401:36 "oliver walk"), 8 frames per direction, frames 480 x 667,
feet on row 640, frame 0 = passing pose. It was wired in on 2026-12-22 and replaced the same day by the owner's labelled
eight-direction chibi walk sheet (`docs/oliver_walk_sheet_reference.webp`), which matches Amelia and Evelyn.

Nothing in the game loads these files. This folder has a `.gdignore`, so Godot does not import it; delete `.gdignore` to
import the files, then point `data/oliver_animations.json` at them (only south, west, east, north exist; the diagonals
would have to reuse east and west, frame_width 480).
