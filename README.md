# HomeCheck Ultimate

A comprehensive raid cooldown tracker for World of Warcraft: Wrath of the Lich King (3.3.5a) featuring:
- Most of the in-game spells available for tracking.
- High degree of UI customization.
- Cooldown pinging to the group or whispered to the user.
- A spell cast announcer for raid leaders and assists.
- Capable to communicate with most similar addons for maximum accuracy.
- Optimized and bugfixed to the bone.
- Localized in English, French, German, Spanish and Russian.

It is based on a heavily modified version of [Homerocker's original HomeCheck](https://github.com/Homerocker/HomeCheck). 

## Interface
<p align="center">
  <a href="images/cd-bars.png"><img src="images/cd-bars.png" height="320" alt="Cooldown bars"></a>
  <a href="images/config-menu.png"><img src="images/config-menu.png" height="320" alt="Options window"></a>
  <br>
  <a href="images/announcer.png"><img src="images/announcer.png" alt="Announcements in raid chat"></a>
</p>

## Features

- **Cooldown bars** for tracked spells of every party/raid member, with the spell's target shown on the bar.
- **Spell groups and priorities:** sort tracked spells into separate frames and order them as you like.
- **Customizable appearance:** bar textures, fonts, colors, sizes, icon and timer positions, title bars, and settings inherited between groups.
- **Announcements:** leaders and assistants can have spell uses announced in party/raid chat. Several HomeCheck users in one group agree on a single announcer, so each cast is announced only once.
- **Range awareness:** grey out or ungroup the spells of players who are out of range.
- **Works with other addons:** reads cooldown messages from oRA, oRA3, BLT Raid Cooldowns, CTRA, RaidCooldowns and FatCooldowns, so players outside your range without HomeCheck are tracked too.
- **Profiles** to keep different setups per character or role.
- **Test Mode** to preview the layout with sample bars.

## Installation

1. Download the addon and extract it.
2. Place the `HomeCheck` folder in `World of Warcraft\Interface\AddOns\`. The folder must be named `HomeCheck`.
3. Restart the game (or run it), and make sure **HomeCheck Ultimate** is enabled in the AddOns list on the character screen.

## Configuration

Open the options with `/hck` or `/homecheck` commands, or from Interface -> AddOns -> HomeCheck Ultimate.

- **Spells:** choose which spells are tracked from the Spells tab. Each tracked spell can be assigned to a spell group and given a priority in the list. Leaders and assistants can set spells to be announced to the group when they are used.
- **Appearance:** customize the look of the cooldown bars in the Groups tab. You can also grey out or ungroup the spells of out of range players.
- **Profiles:** create and manage configuration profiles from the Profiles tab.
- **Comms:** choose which other cooldown tracking addons' messages are read. Only change this if you have specific issues.

## Usage

- **Positioning:** move frames by dragging them from the top side or the title bar. The spell list grows downward as more spells are added.
- **Pinging:** Shift-Click a tracked spell to ping its cooldown in party/raid chat. Ctrl-Click to whisper it to the player.

## Announcements

Announcing requires raid leader or assistant (party leader in a party). In arenas anyone can announce. In battlegrounds only the leader can announce.

When several HomeCheck users are in the group, they elect one announcer per cast: the caster if they can announce it, otherwise the highest ranked eligible player. If the announcer is unavailable, for example in a loading screen, the next eligible players act as backups.

You can use `/hck announcestatus` to list your announce status and that of the other HomeCheck users in the group, for troubleshooting announcements.

## Addon Limitations

Although this addon takes the player's combat log as the main source of truth, abilities cast by teammates outside the player's range are at the mercy of how accurate their addons are in reporting them.

## Credits

- **NinjaReborn:** main developer
- **Homerocker:** original HomeCheck
- **AdelSehic:** contributor
- **arkrosclou:** contributor

## License

HomeCheck Ultimate is a modified version of Homerocker's HomeCheck and, like the original, is released under the [GNU General Public License v3.0](LICENSE).

Bundled libraries keep their own licenses: Ace3 (BSD-style), LibGroupTalents (GPL v3), LibSharedMedia and LibTalentQuery (LGPL v2.1), and LibRangeCheck (public domain).
