# Mestra interface audio

Six practice cues use the original 48 kHz WAV files from [Better SFX](https://github.com/devhims/better-sfx). See the [Better SFX license](assets/feedback/BETTER-SFX-LICENSE.txt). These files match the listening preview byte for byte.

|Event|Asset|Better SFX file|
|---|---|---|
|Correct answer|correct.wav|notify-chime-up.wav|
|Wrong answer|wrong.wav|soft-error.wav|
|Near miss|wrong1.wav|soft-close.wav|
|Time expired|wrong2.wav|notify-chime-down.wav|
|Pair matched|pair.wav|confirm.wav|
|Vocabulary saved|correct1.wav|soft-send.wav|

The other ten offline cues come from [Wyzowl SFX Kit](https://github.com/wyzowl/sfx-kit), Git tree 92780e7ab0cdfb557497a988089c47f46e8c7412. See the bundled [CC0 dedication](assets/feedback/LICENSE.txt).

Mestra converts the supplied WAVs to 24 kHz mono PCM16, adjusts gain and fades the edges. Shorter tails keep repeated interactions brief. Speed and pitch are unchanged.

|Event|Asset|Wyzowl file|
|---|---|---|
|Purchase|correct2.wav|notification-success-warm.wav|
|Lesson or review complete|complete.wav|notification-success-fanfare.wav|
|Mastery|mastery.wav|notification-success-chime.wav|
|Chest opened|chest.wav|notification-success-sparkle.wav|
|Streak|streak.wav|notification-success-flourish.wav|
|Tap|tap.wav|click-tap-soft.wav|
|First stat|stat1.wav|pop-large-in.wav|
|Second stat|stat.wav|pop-medium-in.wav|
|Third stat|stat2.wav|pop-small-in.wav|
|Countdown|warning.wav|click-button-soft.wav|
