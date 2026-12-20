# Mestra Air

These original interface sounds use smooth pitch contours, short fades and
quiet, overlapping harmonics. No Apple recordings or external samples are
included. Each file is 24 kHz mono 16-bit PCM with a 44-byte WAV header.
Speech uses a separate player.

| Feedback | Length (ms) | Role |
|---|---:|---|
| correct | 256 | Two soft ascending tones |
| wrong | 193 | Single falling contour |
| tap | 46 | Selection |
| pair | 118 | Intermediate match only |
| warning | 110 | Last three seconds |
| complete | 374 | Lesson completion |
| mastery | 462 | Mastery |
| chest | 345 | Reward reveal |
| streak | 298 | Streak activation |
| stat | 63 | Summary detail |

Correct, wrong and stat each have three closely related variants. Suppress
incidental sounds during foreground feedback and discard obsolete pending
requests if a newer answer arrives while the asset is loading.
