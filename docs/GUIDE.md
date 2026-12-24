# The Pomo guide

Everything Pomo does, in detail. For the short version, see the [README](../README.md).

## A tour

### ⏳ An hourglass on your desk

<img align="right" src="hourglass.gif" width="300" alt="The hourglass draining, flipping over and starting a break">

A desk ornament floats above every app and Space. It's a polished-brass hourglass on a walnut plinth, and **the sand is the timer**. The top bulb empties into a funnel, grains fall through the neck, and a cone builds up below.

When a phase ends, the hourglass **lifts off the table and flips over** to start the next one. Click the glass to start a block, or to end a break early.

Brass fittings on the plinth hold the controls:

- an engraved plate showing the time, and whether this is focus or rest
- a knob for music
- a knob for pause
- a **⟳5** knob that adds five more minutes

A parchment slip underneath shows the current quote.

**Minimal mode** keeps only the line and its falling grain. Right-click the glass and choose **Minimal**, or use Settings › Desk › **Hourglass › Line**, or `pomo minimal on`. The time sits small beneath it, and grows when you point at it, when it's paused, and in the last minute. Right-click the line for everything else, including the way back to brass.

You can drag it anywhere and resize it from 70% to 180%. When you're about to present, press **⌃⌥P** to hide it. The timer and music keep running.

<br clear="right">

### 🌳 A bonsai that grows with your focus

<p align="center"><img src="plant-stages.png" width="860" alt="The desk bonsai from sprout to flowering"></p>

A small tree in a glazed pot stands beside the hourglass. Every finished focus block helps it grow, from **sprout** to **sapling** to **young tree** to **bonsai**. After 60 blocks it **blossoms**.

It never dies. While the Mac is awake with no session running, it slowly yellows and drops its leaves, over about eight hours, until it stands bare as in winter. It keeps every block you gave it, and the next one you finish wakes it. Sleep and a closed lid don't count, and full breaks do it good. Hover over it to see its stage, how far it is from the next one, and its health.

### 🎵 Sound that follows the clock

- **🔔 Gong and singing bowl.** A deep gong ends each focus block and a singing bowl calls you back from the break. Both are synthesized from scratch.
- **🎶 Focus music.** When a block starts, Pomo plays a long track or DJ set from YouTube. The music sinks to silence over the last half minute, so the gong lands in quiet, and each block starts something new.
- **📣 Motivational talks in breaks.** Each break plays a different 3–15 minute talk on discipline, running or mindset. The focus music returns when the next block starts.

| Mood | Plays things like… |
|---|---|
| **Raga of the hour** | Bansuri ragas chosen by Hindustani time theory: **Bhairav** at dawn, **Todi** in the morning, **Bhimpalasi** in the afternoon, **Marwa** at sunset, **Yaman** in the evening, **Malkauns** late at night |
| **Nature** | Flowing streams, ocean waves, forest and rain ambience |
| **Bansuri & flute** | Indian classical flute, Hariprasad Chaurasia |
| **Classical** | Mozart and Beethoven piano sonatas and symphonies, Bach cello suites, Chopin nocturnes |
| **Shamanic** | Drum-and-flute journeys, handpan |
| **Sunset sets** | Melodic house, melodic techno, progressive psytrance |

To use the music:

- **Choose a mood.** Click the track name in the window, or right-click the note knob on the hourglass. Pick a mood, or **Mix** to draw from all of them. Pomo picks a track at random.
- **Change the track.** Press ⇄ beside the track name to play something else.
- **Add, edit or remove moods.** Click the track name › **Volume and player…**, then the mood menu there › **Edit moods…**. Each mood is a name plus YouTube searches, one per line. **Restore defaults** brings back the built-in list. From the terminal: `pomo mood add "Lo-fi" "lofi hip hop focus mix"`, `pomo mood remove "Shamanic"`, `pomo mood reset` ([Customise](#customise)).

### ⏱ Built for flow

<img align="right" src="window-light.png" width="290" alt="The Pomo window: the mark, the time, one thing and one button">

- **Intention.** Each block starts with *"What is the one thing?"* Your answer stays on screen while you work.
- **"Just a few more minutes."** Add time without breaking your stride:
  - **Where:** **+3 / +5 / +10** in the window during the last minute (or right-click the mark any time), the **⟳5** knob, **+5 min more** on the end-of-phase notification, or `pomo +5` in the terminal.
  - **Right after a block ends**, it steps you back into that block, and the extra minutes are logged.
- **Quotes.** More than 30 quotes with checked attributions, including Seneca, Marcus Aurelius, Hamming, Feynman, Knuth and Annie Dillard. None repeats until you've seen them all.
- **Daily summary.** Each evening a notification lists your blocks, minutes focused, what you worked on and your 7-day average. There are no streaks.
- **Silence (new).** Settings › Time › **Silence notifications** turns on Do Not Disturb for each focus block and off again for rests, pauses and when Pomo quits. macOS gives apps no direct switch for this, so you make two small shortcuts once, named exactly `Pomo Focus On` and `Pomo Focus Off`, and Settings shows you how. It has had little real-world testing yet: if Do Not Disturb ever stays on, switch it off in Control Center. It switches Do Not Disturb off after a block even if you had turned it on yourself.
- **Dock and ⌘-Tab.** Pomo behaves like any other app, and its Dock icon shows the minutes left.

<br clear="right">

### 🎨 Make it yours

In Settings you can choose:

- **Hourglass frame:** brass, silver, cream, oak, walnut, ebony or mahogany
- **Table:** walnut, cream, oak, ebony, mahogany, slate or marble
- **Sand:** golden, white, rose or obsidian
- **Window:** cream, dark, or the same as your Mac

<p align="center"><img src="styles.png" width="860" alt="Brass on walnut, silver on slate, cream on cream, ebony on marble"></p>

### ⌨️ Terminal first

Run it as `./pomo` from the repo, or link it into a folder on your `PATH` to type just `pomo`.

```console
$ pomo start "refactor the ingestion job"
▶ focus 25:00  — refactor the ingestion job   (today: 3 blocks, 75m)
   ♪ ▶ Raag Yaman · Hariprasad Chaurasia

$ pomo +5                   # five more minutes (or: pomo extend 3)
$ pomo pause | resume | skip | reset | status
$ pomo minimal on | off     # only the line, or the brass hourglass
$ pomo hide | show          # or ⌃⌥P from anywhere
$ pomo video on | off       # show or hide the YouTube video (sound keeps playing)
$ pomo size 140             # resize the hourglass (70–180%)
```

`pomo` talks to the app through the `pomo://` URL scheme, so anything that can open a URL can drive it: shell scripts, tmux panes, Raycast and Shortcuts.

---

## How the timer works

```mermaid
stateDiagram-v2
    direction LR
    [*] --> Focus
    Focus --> ShortBreak: gong · bonsai grows
    ShortBreak --> Focus: singing bowl
    Focus --> LongBreak: every 4th block
    LongBreak --> Focus: singing bowl
    note right of ShortBreak
        motivational talk plays
        a cup of tea steams beside the glass
        +5 just after the gong steps back into focus
    end note
```

## Customise

| What | Where |
|---|---|
| Durations, auto-start, silence, break talks, quotes, bonsai, hourglass style, frame, table and sand, window colour, summary time, launch at login, Dock icon, YouTube API key (stored in your Keychain) | the ⚙︎ gear in the window |
| Music on or off, and what plays | the note and the track name at the bottom of the window, or the note knob on the hourglass |
| Hourglass size | drag its bottom-right corner, or `pomo size 140` |
| Volume, video player on or off | track name › **Volume and player…** |
| Your own quotes | `~/Library/Application Support/Pomo/quotes.json`: `{"focus": [{"text": "…", "author": "…"}], "rest": [ … ]}` |
| Your own music moods | track name › **Volume and player…** › mood menu › **Edit moods…**, or `pomo mood list / add / remove / reset`. Saved to `~/Library/Application Support/Pomo/music.json`: `[{"name": "Lo-fi", "queries": ["lofi hip hop focus mix"]}]` |
| Your own break talks | the same place during a break › **Edit talk topics…**, or `pomo mood --talks …`. Saved to `talks.json`, same format, e.g. `[{"name": "Stoic", "queries": ["Ryan Holiday stoicism"]}]` |

## How it's built

Pomo is a small SwiftUI app with no dependencies, compiled straight with `swiftc` in Swift 6 language mode. There's no Xcode project and no package manager.

- **Graphics are code.** The hourglass and the bonsai are drawn with SwiftUI `Canvas`:
  - turned brass discs
  - glass with darkened edges and highlights
  - grainy sand that settles at its natural angle
  - a tree that grows branch by branch

  The woods and stones are textures generated from layered noise by [`tools/make_textures.py`](../tools/make_textures.py).
- **Sounds are code.** The gong and singing bowl are built by additive synthesis in [`tools/make_sounds.py`](../tools/make_sounds.py).
- **Generated assets are checked in.** The sounds, textures and icon are committed, so building needs nothing but `swiftc`. To regenerate them you need Python with numpy.
- **Light on resources.** The sand redraws once per second, and only the falling stream (and the steam, while you rest) animates, at 15 fps on the GPU. The bonsai redraws only when it changes. The hourglass itself costs almost nothing. With music on, most of the CPU goes to YouTube's player.
- **Time comes from the clock.** Pomo works out the time left from the end time rather than by counting ticks, so sleep and App Nap don't throw it off. Each phase schedules one notification in advance and cancels it on pause, skip or reset, so you never get duplicates.
- **Screenshots are code too.** The still images are rendered from the app's real views with demo data:

  ```bash
  build/Pomo.app/Contents/MacOS/Pomo --screenshots docs     # stills + GIF frames in docs/frames/
  ffmpeg -framerate 15 -i docs/frames/f%03d.png -vf "scale=360:-1:flags=lanczos,split[a][b];[a]palettegen[p];[b][p]paletteuse" -loop 0 docs/hourglass.gif
  ```

```
Sources/
├── PomoApp.swift      app entry, menu bar, window, notifications, URL scheme
├── Engine.swift       timer state machine, extend/step-back, history, daily summary, persistence
├── MiniTimer.swift    the floating hourglass, plinth and brass controls
├── LineTimer.swift    minimal mode: one line and a falling grain
├── Plant.swift        the desk bonsai: growth stages and health
├── Views.swift        main window and settings
├── Secrets.swift      Keychain storage for the optional API key
├── Music.swift        focus music and break talks: YouTube search (API or fallback) → visible embedded player
├── Raga.swift         raga-of-the-hour selection (Hindustani time theory)
├── Quotes.swift       quote library and no-repeat shuffle
├── Logo.swift         the one-line mark: menu bar, window and app icon
├── MoodEditor.swift   add, edit and remove moods
├── Quiet.swift        Do Not Disturb during focus blocks
├── HotKey.swift       ⌃⌥P global shortcut
└── Screenshots.swift  README image renderer
tools/                 texture, sound and app-icon generators
```

## Privacy

Pomo has no accounts, analytics or telemetry, and your settings and history stay on your Mac.

Its only network traffic is to YouTube (and to Google's API, if you add a key), and only while music or break talks are on. The player runs from `youtube-nocookie.com` with no cookies kept between launches, and YouTube's own privacy policy applies to it. Turn music and break talks off and Pomo makes no network calls at all.

## About the YouTube integration

Music and talks play through YouTube's official embedded player, set up the way YouTube's terms expect:

- **The video is visible by default.** A small player (356×200) floats in the corner of the screen while something plays. You can drag it anywhere.
- **Hiding it is your choice.** Use the eye button on the player, the ▶︎ button in the music panel or `pomo video off`. The sound keeps playing. Pomo never hides the video on its own.
- **Search can use the official API.** Add a free [YouTube Data API key](https://developers.google.com/youtube/v3/getting-started) in Settings and Pomo searches through it, embeddable videos only. With the cache, the free daily quota covers far more than a day of focus. Without a key, Pomo falls back to reading YouTube's public results page, which is a shortcut YouTube's terms don't cover.

For the setup that stays fully within YouTube's terms, add an API key and keep the video visible. Or switch music and break talks off, and Pomo makes no network calls at all.

