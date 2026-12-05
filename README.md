# hype_admin

An admin menu for FiveM, built on the developer tooling of [`dolu_tool`](https://github.com/dolutattoo/dolu_tool).

## Status

Phase P0 of [`docs/PRD.md`](docs/PRD.md) is done. That phase is foundation work, not features.

What works today is the inherited developer tooling (world, interior, object spawner, locations, peds, vehicles, weapons, audio) plus a rank system that gates it.

What does not exist yet is the admin half. Player management, moderation, the ban system, reports, logging and the watchdog feed are specified in the PRD and scheduled for P1 to P4. A moderator rank sees almost nothing until those land.

## Requirements

| Resource | Why |
|---|---|
| [ox_lib](https://github.com/overextended/ox_lib) | Callbacks, notifications, dialogs, the `require` loader |
| [oxmysql](https://github.com/overextended/oxmysql) | Bans, punishments, logs, reports |
| [ox_inventory](https://github.com/overextended/ox_inventory) | Optional. Item and weapon giving |
| [ox_target](https://github.com/overextended/ox_target) | Optional. Copy a model hash from an entity |

## Setup

```sh
cd web
pnpm install
pnpm build
```

Permissions are closed by default. Nobody can open the menu until an ACE group from `config/server.lua` matches a player, so map your groups there first. `group.admin` is mapped out of the box.

Secrets never go in a config file. Webhook URLs are convars, set in a cfg you keep out of git.

```cfg
set hype_admin:webhook:moderation "https://discord.com/api/webhooks/..."
```

## Configuration

Config is split by side, because anything the manifest declares is downloaded by every player.

| File | Reaches the client | Holds |
|---|---|---|
| `config/shared.lua` | yes | Language |
| `config/client.lua` | yes | Keybinds, camera, UI preferences |
| `config/server.lua` | **no** | Ranks and ACE mapping, moderation, reports, logging, watchdog |

`config/server.lua` is deliberately absent from `fxmanifest.lua`. That absence is the security boundary, not a mistake.

## Credit and licence

Forked from `dolu_tool` by Dolu. The original developer tooling, its NUI and its interior and object editors are their work.

Licensed under **LGPL-3.0**, the same licence as the upstream project. A derivative of this code stays LGPL-3.0 and ships its source. See [LICENSE](LICENSE).

The teleport-to-marker action derives from `ox_commands` by Overextended, under GPL-3.0, as noted in `client/keybinds.lua`.
