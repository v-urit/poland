# Private Android speech evaluation

The normal Mestra build uses the installed speech recognizer. The optional
Codemagic workflow **Mestra Offline Private Test (ARM64)** adds a local
recognizer for internal evaluation. Keep this APK private. The upstream library and
models are GPL-3.0-or-later. See https://github.com/dkaraush/tinyasr#license.
Do not publish the private build to Myket. No Mestra source license is changed.

Use a clean checkout for each build. The optional script places the library and
seven language packs plus VAD under the Android debug source set. These are
ignored by Git. A local checkout that has run the script continues to include
them in debug until those generated files are removed. A clean regular build
and its APK contents are checked in CI before the private flavor is assembled.

In a speaking lesson, select TinyASR, grant microphone permission, read the
prompt and tap stop. Partial words should animate. Repeat with airplane mode,
silence, a missing word and an unrelated phrase. Verify no heart is lost, the
exercise stays open and typing remains available. The phone engine is a
separate opt-in in the private build and may use a network service. Check
backgrounding, changing exercises and rapid start/stop on physical devices.

The Linux probe feeds synthetic 16 kHz audio and silence through the pinned
recognizer. It reports transcript differences. It does not exercise Android
microphones or measure pronunciation quality. Do not treat passing CI as a
speech accuracy guarantee.
