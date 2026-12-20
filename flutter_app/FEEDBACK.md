# Mestra interface audio

The 16 offline cues come from [Wyzowl SFX Kit](https://github.com/wyzowl/sfx-kit), Git tree 92780e7ab0cdfb557497a988089c47f46e8c7412. See the bundled [CC0 dedication](assets/feedback/LICENSE.txt).

Mestra converts the supplied WAVs to 24 kHz mono PCM16, adjusts gain and fades the edges. Shorter tails keep repeated interactions brief. Speed and pitch are unchanged.

|Event|Asset|Wyzowl file|
|---|---|---|
|Correct answer|correct.wav|notification-success-ding-ding.wav|
|Wrong answer|wrong.wav|notification-failure-fall.wav|
|Near miss|wrong1.wav|notification-error-soft.wav|
|Time expired|wrong2.wav|notification-failure-low.wav|
|Vocabulary saved|correct1.wav|notification-success-soft.wav|
|Purchase|correct2.wav|notification-success-warm.wav|
|Lesson or review complete|complete.wav|notification-success-fanfare.wav|
|Mastery|mastery.wav|notification-success-chime.wav|
|Chest opened|chest.wav|notification-success-sparkle.wav|
|Streak|streak.wav|notification-success-flourish.wav|
|Pair matched|pair.wav|notification-success-pluck.wav|
|Tap|tap.wav|click-tap-soft.wav|
|First stat|stat1.wav|pop-large-in.wav|
|Second stat|stat.wav|pop-medium-in.wav|
|Third stat|stat2.wav|pop-small-in.wav|
|Countdown|warning.wav|click-button-soft.wav|
