# Barista

Fill coffee orders against the clock. A small arcade game for Atari 8-bit computers, written in 6502 assembly. It runs on a stock 16K machine.

![Gameplay](docs/gameplay.png)

## How to play

- Push the joystick left or right to walk between stations: **CUPS, ESPR, MILK, SYRP, SERV**.
- Press **FIRE** to use a station.
- Grab a cup, add ingredients in the order shown on a ticket, then serve it.
  - Brown dot = espresso, white dot = milk, red dot = syrup.
- Pressing FIRE at CUPS while holding a cup throws it away, so you can start over.
- Each ticket has a timer bar that turns red when time is nearly up.
- A wrong order or a ticket that runs out costs a life. Lose all three and you're fired.

Orders get longer, arrive faster and give you less time as you serve more. Your score is the number of orders served.

![You're fired](docs/fired.png)

## Running it

Load `BARISTA.XEX` from DOS, or run it in Altirra or Atari800. Joystick in port 1.

## Building

Needs [cc65](https://cc65.github.io/) (ca65/ld65) and Python 3.

```
sh build.sh
```

`gen_art.py` turns the ASCII artwork (stations, tiles, sprites, text) into `art.inc`. Edit the pictures there and rebuild to change the graphics.

## Memory map

| Address | Contents |
|---|---|
| $2000-$2BFF | Code and data |
| $2C00-$2E8F | Display list and screen |
| $3000-$33FF | Character set (ROM text + game tiles) |
| $3400-$37FF | Player/missile graphics |

## Credits

Game design: Atari8guy
