<div align="center">

<img src="docs/icon.png" width="112" alt="The Pomo mark: an hourglass drawn in one line, with a single golden grain">

# Pomo

*Twenty-five minutes. One thing that matters.*

A brass hourglass on your Mac whose sand is your Pomodoro timer.

<a href="#the-film"><img src="docs/pomo.gif" width="860" alt="Notifications pile up until the screen shatters. In the dark, one hourglass. It turns, and there is flow."></a>

[**Watch the film, with sound**](#the-film) &nbsp;·&nbsp; [Install](#install) &nbsp;·&nbsp; [Guide](docs/GUIDE.md)

</div>

<br>

## The film

Fifty-one seconds. It starts muted, so click the speaker: it is made to be heard.

https://github.com/user-attachments/assets/46d76969-c805-48f1-a878-a3674842d472

## Focus

Turn the glass and the sand begins to fall. It floats above your work, so you see time pass without checking a clock. Name your one thing, press one button, and begin.

<p align="center"><img src="docs/hero.jpg" width="860" alt="The brass hourglass and bonsai beside the Pomo window: 14:30 left, how to reach the Moon"></p>

## Or less

When even brass is too much, keep only the line and the grain that is falling. The time sits small beneath it, and grows when you point at it.

<p align="center"><img src="docs/minimal.png" width="860" alt="Minimal mode: one line and a golden grain, in cream for focus, green for rest, and with 0:45 below it in the last minute"></p>

## Rest

A gong ends the block and the room turns green. A cup of tea appears on the table, and for five minutes the work is not yours to do. Then a singing bowl calls you back.

<p align="center"><img src="docs/rest.jpg" width="860" alt="Rest: a cup of tea steams on the table beside the hourglass, and the window has turned green with 3:30 left"></p>

## Grow

Each finished block feeds a small bonsai beside the glass. After sixty, it blossoms. Stay away and it sleeps, bare as in winter, until you come back. It never dies.

<p align="center"><img src="docs/plant-stages.png" width="860" alt="The bonsai from sprout to blossom"></p>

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

## Made by hand

The hourglass, the sand and the tree are drawn in Swift. The gong and the bowl are synthesized in Python. There are no packages to install and no Xcode project.

Choose your own wood, metal, stone and sand. Add ragas, rain or talks, silence notifications while you work (new, with a short setup), or change the length of everything. It's all in the [**guide**](docs/GUIDE.md).

<p align="center"><img src="docs/styles.png" width="860" alt="Brass on walnut, silver on slate, cream on cream, ebony on marble"></p>

## Private

No accounts, no analytics. Your history stays on your Mac. Music and talks come from YouTube; switch them off and Pomo never touches the network. [How that works](docs/GUIDE.md#about-the-youtube-integration) · [Security](SECURITY.md)

<br>

<div align="center">

The voice in the film is President John F. Kennedy at Rice University, 12 September 1962 (NASA, public domain).<br>
The Pomodoro Technique® is a registered trademark of Francesco Cirillo; Pomo is not affiliated with him.<br>
[MIT License](LICENSE)

</div>
