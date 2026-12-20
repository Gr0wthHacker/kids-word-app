# Letterlark

A free Android app that teaches children ages 3 to 6 to read: letters, letter sounds, blending, spelling, sight words and simple sentences, through 18 game types guided by Lark the bird.

No ads, no in-app purchases, no accounts, no analytics and no network access. Progress stays on the device.

## Layout

- `lib/` the Flutter app (Dart)
  - `content/` word bank models and queries
  - `learning/` curriculum, lesson builder, mastery and spaced review, progress
  - `games/` the 18 games
  - `ui/` screens, the Lark mascot, effects, scenes
- `assets/content/` generated JSON (do not edit by hand)
- `assets/pictures/` Noto Emoji pictures (Apache 2.0) as WebP
- `assets/audio/` voice clips (Kokoro, Apache 2.0), synthesized effects and music
- `tools/content/` curated word lists and the content build
- `tools/audio/` voice generation and effect synthesis
- `tools/audit/` content and policy audits run in CI

## Commands

```
python3 tools/content/build_content.py         # rebuild content JSON and the audio manifest
python3 tools/audio/generate_voice.py MODEL VOICES   # synthesize any missing voice clips
python3 tools/audio/make_sfx.py                 # rebuild sound effects and music
python3 tools/audit/audit_assets.py             # content audit
python3 tools/audit/policy_check.py             # Families and privacy policy checks
flutter test                                    # unit and widget tests
flutter test integration_test                   # on a device or emulator
flutter build appbundle --release               # with android/key.properties for signing
```
