# RG's Simple Quest Items

A lightweight World of Warcraft Classic Forever addon in **RG's Simple Suite** that identifies old or unneeded quest items in your bags and flags items tied to quests more than **5 levels** below your character's current level.

## Features

- **Smart Quest Item Status**
  - **NEEDED** (green Q): Actively needed for a quest in your quest log within your level range.
  - **LOW LEVEL** (amber LOW): Active quest is more than 5 levels below your character (threshold configurable in Options).
  - **OLD / UNNEEDED** (red OLD): Tied to completed quests, old leftover items not in your quest log, or quest starters far below your level.
  - **STARTS QUEST** (gold !): Starts an uncompleted quest within your level range.
  - **QUEST ITEM** (gray ?): Identified as a quest item by the game with no active quest link.
- **Bag Badges:** Crisp top-left corner badges in both combined bags and classic individual bags (never overlaps RG's Simple Gear Compare top-right badges).
- **Rich Tooltips:** Shows quest status, reason, quest level, and how many levels below you each linked quest is.
- **Full Database Integration:** Automatically uses **RG's Simple Quests** (`rg-quests`) when installed for exact lookups across 4,800+ Classic quests. Still works standalone using the game's quest log and item metadata.

## Commands

- `/rqi` - Open settings (Options -> AddOns -> RG's Simple Suite -> Simple Quest Items)
- `/rqi scan` - Print a bag report of old, unneeded, and low-level quest items
- `/rqi all` - Print a report of all quest items in your bags, including currently needed ones

## License

MIT License - Resting Gryphon
