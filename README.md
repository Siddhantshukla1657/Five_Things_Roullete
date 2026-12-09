<p align="center">
  <img src="assets/images/logo.png" alt="Five Things Roulette logo" width="320" />
</p>

# Five Things Roulette

Five Things Roulette is a local, offline Flutter party game for 2 to 20 players gathered around one phone. Add everyone's name, spin the fairground booth reels and 1–7 count drum, and let the stage pick who speaks, who they talk about, a randomized prompt phrase, and how many things to name—without ever repeating a `(speaker, target, prompt)` combination in a session.

---

## How to Play

1. **Add players:** Enter 2 to 20 unique names (up to 16 characters each). Each player receives a ticket color.
2. **Spin:** Tap **Spin** to start the two counter-rotating ticket reels (`Who's talking`, `Who it's about`) and the vertical `1–7` count drum (`How many`). Tap **Stop** (or tap the stage) mid-spin to settle smoothly onto the pre-decided result.
3. **Speak and count:** Read the result banner—for example, *"Aisha says 4 things they admire about Rohan"*—and tap the lamp dots as each item is said (long-press to undo an accidental tap).
4. **Finish and recap:** Play through all `P × (P − 1) × 8` unique `(speaker, target, prompt)` rounds or tap **End game** from the top menu to view session stats.

---

## Screenshots

<table>
  <tr>
    <td align="center"><strong>Player Setup</strong><br /><img src="screenshots/setup.png" alt="Player Setup screen" width="190" /></td>
    <td align="center"><strong>Mid-Spin Stage</strong><br /><img src="screenshots/spin.png" alt="Spinning booth stage" width="190" /></td>
    <td align="center"><strong>Result &amp; Count Dots</strong><br /><img src="screenshots/result.png" alt="Result banner and count dots" width="190" /></td>
    <td align="center"><strong>Session Recap</strong><br /><img src="screenshots/recap.png" alt="Session recap screen" width="190" /></td>
  </tr>
</table>

---

## Implemented Features

### Core Game Engine
- **No-repeat guarantee:** `RoundEngine` ensures `speaker != target`, a random count from `1` to `7`, and zero duplicate `(speakerId, targetId, promptPhrase)` combinations across an entire session (`16` rounds for 2 players up to `3,040` rounds for 20 players).
- **Engine-first architecture:** The pure Dart engine decides the round before animations start; reels and the count drum animate deterministically to the chosen target.
- **Randomized prompts:** Each round draws a prompt phrase from `RoundPrompts.all` (`they like about`, `they hate about`, `they'd like to steal from`, `they admire about`, `they appreciate about`, `they envy about`, `they love about`, `that remind them of`) while avoiding back-to-back repeats.

### Fairground Booth UI & Motion
- **Notched ticket reels & count drum:** Counter-rotating horizontal looping strips (repeating seamlessly even with 2 players) paired with a recessed `1–7` `ListWheelScrollView` drum.
- **Velocity-driven marquee frame:** Single-painter brass border with perimeter bulbs that chase proportionally to the fastest live reel speed, flash on landing, triple-flash with a `6 dp` shake on `7`, and blink a single bulb on `1`.
- **Reveal sequence & brass banner:** Tickets slide together, an animated arrow draws from speaker to target, the count badge pops in, and the brass plate displays the full prompt with interactive lamp dots.
- **Responsive layout:** Adapts across portrait phones, landscape screens, and centered tablet widths (up to `640 dp`).

### Polish, Persistence & Accessibility
- **Audio, haptics, and confetti:** Bundled offline `.wav` effects (`tick`, `land`, `drum_land`, `cheer`), throttled marker-crossing ticks (`<= 20/sec`), impact haptics, and round confetti bursts (amplified on `7`).
- **Session save & resume:** Automatically persists players, used keys, round history, and current state to local storage after rounds and when backgrounded; offers **Resume game** or **New game** (with confirmation over unfinished rounds) on launch, and recovers cleanly from corrupted data.
- **Session recap:** Computes total rounds played, who spoke the most, who was talked about the most, and the highest count pulled (with tie handling and zero-round empty states), plus a local three-level session rating.
- **Settings & accessibility:** Independent toggles for **Sound**, **Haptics**, **Reduced motion** (respecting system `disableAnimations` by default and replacing long spins with `250 ms` cross-fades), **Left-handed layout**, semantic live-region announcements, `48 dp` minimum touch targets, and offline text feedback export via the system share sheet.

---

## Architecture

```text
lib/
  app.dart                  App shell, routes, lifecycle background save
  main.dart                 Preloads saved session and settings into ProviderScope
  engine/
    round_engine.dart       Pure Dart round selection and no-repeat enforcement
  models/
    app_settings.dart       Sound, haptics, reduced motion, left-handed flags
    game_state.dart         Session state and RoundPhase lifecycle
    player.dart             Player ID, name, colorIndex, JSON serialization
    round.dart              Round record and combination key
    round_prompts.dart      Catalog of randomized prompt phrases
  screens/
    launch_screen.dart      Resume / New game gate when a saved session exists
    setup_screen.dart       Player roster entry, validation, rename, undo remove
    game_screen.dart        Main booth stage, confetti overlay, responsive controls
    recap_screen.dart       Session stats, ties, rating, Play again / New players
  services/
    feedback_service.dart   Throttled tick/landing/cheer audio and haptics
    storage_service.dart    Versioned SharedPreferences JSON persistence
  state/
    game_controller.dart    Riverpod Notifier owning session lifecycle
    settings_controller.dart Persisted settings Notifier
  theme/
    app_tokens.dart         Felt/Brass/Lamp/Ink palette, ticket colors, springs
    app_theme.dart          Material 3 dark booth theme
  widgets/
    arcade_spin_button.dart 96 dp depressed arcade Spin/Stop button
    brass_banner.dart       Result sentence plate and count dots host
    count_dots.dart         Tap-to-fill and long-press-undo lamp dots
    count_drum.dart         Looping 1–7 vertical wheel
    looping_reel.dart       Infinite looping ticket carousel with Kick overshoot
    marquee_frame.dart      CustomPainter brass bezel and chase bulbs
    reveal_sequence.dart    Slide-together, arrow draw, and count pop
    settings_sheet.dart     In-app preferences and local feedback export
    spin_stage.dart         Coordinates staggered reel/drum stops and lifecycle snap
    ticket_card.dart        Notched paper ticket painter and card widget
```

---

## Tech Stack

- **Framework:** Flutter (stable) and Dart
- **State management:** `flutter_riverpod`
- **UI & icons:** `material_ui`, `material_symbols_icons`, Flutter `CustomPainter` / `SpringSimulation`
- **Local storage:** `shared_preferences` (fully offline; no backend or network calls)
- **Media & sharing:** `audioplayers`, `confetti`, `share_plus`

---

## Getting Started

### Prerequisites
- Flutter SDK (tested with Flutter 3.50.2 / Dart 3.14.2)
- An Android emulator, iOS simulator, or physical device

### Commands

```bash
# Install dependencies
flutter pub get

# Run static analysis
flutter analyze

# Run unit and widget test suites
flutter test

# Launch on a connected device or emulator
flutter run
```
