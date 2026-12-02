# vanta-jewelery

The Vangelico jewelry store robbery for [Vanta Core](https://github.com/Vanta-Core-FiveM/vanta-core). Forked from
qb-jewelery.

- **Display cases:** 20 cases at Vangelico (Rockford Hills). Hold a whitelisted gun (rifles, shotguns, SMGs,
  pistols; `Config.WhitelistedWeapons`) and smash one for 10 seconds, with the glass, sound and animation. Each case
  gives one of `rolex`, `diamond_ring`, `goldchain` or `tenkgoldchain` (1 to 4, by probability).
- **Police:** needs 2 police on duty (`Config.RequiredCops`), and the first case alerts them (at most once every
  5 minutes). Fingerprints are left on the glass without gloves (and rarely even with them).
- **Cooldown:** one hour after the first case is smashed, every case in the store is full again.
- vanta-target options on each case by default; `[E]` prompts when the `UseTarget` convar is `false`.

## Requirements

- [vanta-core](https://github.com/Vanta-Core-FiveM/vanta-core)
- [vanta-inventory](https://github.com/Vanta-Core-FiveM/vanta-inventory) for the weapon check and the loot
- Optional: [vanta-target](https://github.com/Vanta-Core-FiveM/vanta-target),
  [vanta-policejob](https://github.com/Vanta-Core-FiveM/vanta-policejob) (alerts and fingerprints)

## Installation

Put this folder in your `resources` directory and add, after `vanta-core` and `vanta-inventory`:

```cfg
ensure vanta-jewelery
```

It also answers to the `qb-jewelery` name. Settings, weapons, rewards and cases are in `config.lua`.

### For other resources

Police alerts are sent on the server as `TriggerEvent('vanta-policejob:server:Alert', source, message, coords)`
(`Config.PoliceAlertEvent`). The old `qb-scoreboard:server:SetActivityBusy` server event is still sent when a
robbery starts and ends.

## Security

The server owns every case: whether it's smashed and until when, who is smashing it, and the loot. A client can
only ask to start smashing and say when it's done:

- The server checks the police on duty, that you're standing at that case, that nobody else is smashing it, and
  that the gun in your hands is whitelisted **and** in your inventory, one try every 2 seconds.
- The time comes from the weapon's config on the server; finishing early, walking off or putting the gun away pays
  nothing. The reward is rolled on the server.
- Nobody is banned or kicked: a request that doesn't check out is simply refused.

### Changes from qb-jewelery

- **Free loot without smashing anything:** `qb-jewellery:server:vitrineReward` paid whoever was within 25 m of a
  case, with no weapon, no timing and no progress bar; a cheater could empty all 20 cases at once. The police count
  it checked was whatever the client had last fetched with `getCops`, cached forever.
- **Innocent players were permanently banned:** a reward request for a case that was already open (two players
  finishing the same case, or a lagging client) wrote a permanent ban to the `bans` table. The "three flags" ban was
  also broken (it passed the reason as the player id).
- **Anyone could lock any case** for everyone with `qb-jewellery:server:setVitrineState` (`isBusy`), and the store
  only reset when a client sent `qb-jewellery:server:setTimeout`, so a cheater who never sent it left the store
  robbed until a restart.
- The weapon check and the smashing time were on the client; the police alerts went through
  `police:server:policeAlert` from the client.
- Bugs: the reset sent the scoreboard and alert events once per case (20 times); `Config.Timeout` was
  `30 * (60 * 2000)` ms, an hour, not the 30 minutes it looks like (kept as one hour, now `Config.Cooldown = 60`);
  `Config.UseTarget` defaulted to off.
- Replaced: PolyZone (lib/zones.lua), the `progressbar` resource (built-in bar), oxmysql (no longer used),
  `qb-target` (vanta-target).

## Testing

```sh
lua tools/test_server.lua
```

Runs the server code against fake natives (43 checks: the old events are gone, police, the weapon in hand and in
the inventory, distance, timing, one person per case, cancelling, rewards and full pockets, no bans, the store
reset and scoreboard events, every client file parses and every text key exists).

## Credits

Based on qb-jewelery by Kakarot and the QBCore Framework team; their history is kept in this repository's git log.

## License

GPL-3.0, like qb-jewelery (see LICENSE).
