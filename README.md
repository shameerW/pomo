<div align="center">

<img src="docs/icon.png" width="112" alt="The Pomo mark: an hourglass drawn in one line, with a single golden grain">

# Pomo

*Twenty-five minutes. One thing that matters.*

</div>

https://github.com/user-attachments/assets/46d76969-c805-48f1-a878-a3674842d472

<p align="center"><a href="#install">Install</a> &nbsp;·&nbsp; <a href="docs/GUIDE.md">Guide</a></p>

<br>

## Focus

Name your one thing, press one button, and the sand begins to fall.

<p align="center"><img src="docs/hero.jpg" width="860" alt="The brass hourglass and bonsai beside the Pomo window: 14:30 left, how to reach the Moon"></p>

It floats above your work, so you see time pass without checking a clock.

<p align="center"><img src="docs/macbook.jpg" width="860" alt="A MacBook with notes open and the small brass hourglass standing in the corner of the screen, 14:30 left"></p>

## Or less

When even brass is too much, keep only the line and the grain that is falling. The time sits small beneath it, and grows when you point at it.

<p align="center"><img src="docs/minimal.png" width="860" alt="Minimal mode: one line and a golden grain, in cream for focus, green for rest, and with 0:45 below it in the last minute"></p>

## Rest

A gong ends the block and the room turns green. A cup of tea appears on the table, and for five minutes the work is not yours to do. Then a singing bowl calls you back.

<p align="center"><img src="docs/rest.jpg" width="860" alt="Rest: a cup of tea steams on the table beside the hourglass, and the window has turned green with 3:30 left"></p>

## Grow

Each finished block feeds a small bonsai beside the glass. After sixty, it blossoms. Stay away and it sleeps, bare as in winter, until you come back. It never dies.

<p align="center"><img src="docs/plant-stages.png" width="860" alt="The bonsai from sprout to blossom"></p>

## Why twenty-five minutes

In the late 1980s a student named Francesco Cirillo couldn't focus, so he wound up a kitchen timer shaped like a tomato. *Pomodoro* is Italian for tomato. The [technique](https://en.wikipedia.org/wiki/Pomodoro_Technique) is still that simple: twenty-five minutes on one thing, five minutes of rest, then again. It is short enough to begin, and the rest is already promised.

The technique also helps you get into [flow](https://en.wikipedia.org/wiki/Flow_(psychology)), the state the psychologist Mihaly Csikszentmihalyi described, when you are so absorbed that time slips away. Flow needs a clear goal and room to concentrate, and the technique gives you both: one thing to do, and twenty-five minutes that belong only to it. Pomo asks for your one thing and watches the clock, so you can forget the time. And if the sand runs out while you are in flow, five more minutes are one click away.

<br>

## Install

You need macOS 14 or later and Apple's command line tools (`xcode-select --install`).

```bash
git clone https://github.com/shameerW/pomo.git
cd pomo && ./build.sh
```

That builds Pomo on your Mac, puts it in `~/Applications` and opens it.

## From the terminal

```console
$ ./pomo start "how to reach the Moon"
$ ./pomo +5                # still in it? five more minutes
$ ./pomo status
```

## Make it yours

Choose your own wood, metal, stone and sand. Add ragas, rain or talks, silence notifications while you work, or change the length of everything. It's all in the [**guide**](docs/GUIDE.md).

<p align="center"><img src="docs/styles.png" width="860" alt="Brass on walnut, silver on slate, cream on cream, ebony on marble"></p>

## Private

No accounts, no analytics. Your history stays on your Mac. Music and talks come from YouTube; switch them off and Pomo never touches the network. [How that works](docs/GUIDE.md#about-the-youtube-integration) · [Security](SECURITY.md)

<br>

<div align="center">

The voice in the film is President John F. Kennedy at Rice University, 12 September 1962 (NASA, public domain).<br>
The Pomodoro Technique® is a registered trademark of Francesco Cirillo; Pomo is not affiliated with him.<br>
[MIT License](LICENSE)

</div>
