---
name: bevy-game
description: Use when building, testing, styling or recording a Rust/Bevy 3D game, procedural textures or particle effects, game UI, synthesized audio or a gameplay trailer.
---

# Bevy game development

- **Headless views for verification**: give the game a `--screenshot PATH --view room|inspect|... [--job ID] [--module NAME --step N] [--window WxH]` mode that builds the real view without input, saves a PNG and exits. Screenshot, demo and record modes set `persist = false` and never write judgments, sidecars, audio or posts.
- **See the frames**: run the game, open the PNGs as images at 1280x800 and 1920x1080 and look for cropped headers, clipped buttons, overlapping labels and unreadable text. OCR and pixel statistics are no substitute; a model without image input must hand this check to a vision model or the user. Check controls stay inside the window when panels grow (long summaries, wrapped labels, smaller windows). Fit images with aspect-ratio letterboxing and test the inverse mapping for drag marks.
- **Input edges**: handle actions with `just_pressed`/`any_just_pressed`, never `any_pressed`, else a held `E` closes the window it just opened and a held answer key skips questions. Held keys are only for continuous movement. Test real systems in a Bevy `App` with `ButtonInput` held across frames.
- **Rules outside the engine**: put state machines, scoring, parsing, mapping and formatting in a plain crate without the engine dependency; the engine only renders and dispatches. Derive product rules once; the game and exports must not disagree.
- **Procedural assets**: synthesize textures, particles, fonts and audio in code (or bundle a font with its licence); never download assets. Use mipmaps, low-frequency noise and soft additive billboards for fire; opaque balls read as lamps. Provide a flag to switch looks and measure frame time at 1080p (`--benchmark`); stay well above 60 fps.
- **Audio**: build a sample buffer with unit tests for peak/RMS, loop seams and durations; randomize pitch for repeated effects, duck music while reading, persist mute/volume, never crash without an audio device, and offer WAV export so a human can listen.
- **Trailer**: record deterministic fixed-timestep frames through the real UI (cursor clicks, selected states, held payoff shots) and mix the soundtrack with ffmpeg (`libopenh264`, `aac`, `yuv420p`, `faststart`). Fade or cross-fade every boundary, caption only what the frames prove, do not cover the evidence with captions, and extract frames around each cut and effect to check numerically and visually.
- **Tests and data**: keep test logic near pure functions, use boundary cases for layout math, never write real player data in tests and back up before refreshing real data directories.
- **Delivery**: for a shareable exposé and trailer video follow the `project-expose-video` skill.
