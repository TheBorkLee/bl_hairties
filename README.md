# bl_hairties

A standalone, session-only hair tie resource for Qbox. Using a `hairtie` hides a freemode character's hair; using it again restores the exact drawable, texture, primary color, and highlight color captured before it was tied.

The resource never writes to an appearance resource or database.

## Dependencies

- `ox_lib`
- `ox_inventory`
- FiveM artifact with Lua 5.4 support

Qbox is the intended server environment, but the core toggle does not import or modify `qbx_core`.

## Installation

1. Place the `bl_hairties` resource folder in your resources directory.
2. Copy `install/hairtie.png` to `ox_inventory/web/images/hairtie.png`.
3. Add the item below to `ox_inventory/data/items.lua`.
4. Ensure dependencies load first in `server.cfg`:

```cfg
ensure ox_lib
ensure ox_inventory
ensure bl_hairties
```

4. Restart the server (or restart `ox_inventory` after adding the item, then start this resource).

## ox_inventory item

Add this exact entry inside the items table in `ox_inventory/data/items.lua`:

```lua
['hairtie'] = {
    label = 'Hair Tie',
    weight = 5,
    stack = true,
    close = true,
    consume = 0,
    client = {
        export = 'bl_hairties.useHairTie'
    }
},
```

`consume = 0` keeps the item after use. The client export is the only toggle entry point exposed by this resource.
The included item image is unbranded and ready for ox_inventory.

## Configuration

- `Config.Debug`: prints one diagnostic snapshot when hair is tied/restored and useful cleanup messages. It does not print continuously.
- `Config.ItemName`: item name expected from `ox_inventory` (defaults to `hairtie`).
- `Config.NotificationTitle`: title shown in `ox_lib` notifications.
- `Config.BaldHair`: maps each supported freemode model hash to its bald hair drawable.
- `Config.Animation`: enables or disables the short hand-to-head animation.
- `Config.AnimationDictionary`, `Config.AnimationName`, and `Config.AnimationDuration`: customize that animation.
- `Config.MonitorInterval`: interval in milliseconds for detecting a replaced ped or an external hair change while tied. Values below 500 ms are clamped. Untied clients sleep for at least five seconds.

Only `mp_m_freemode_01` and `mp_f_freemode_01` are supported. Other models receive an error notification.

## Finding bald drawable IDs

Drawable IDs can differ when clothing/hair packs alter a server's available assets. Open your appearance menu on each freemode model and select the desired bald/hidden-hair option. Note the hair component (`component 2`) drawable ID for male and female characters, then set those two values in `Config.BaldHair`.

For a quick check, enable `Config.Debug`, use the item while wearing the hairstyle you want to inspect, and read the component values in the F8 console. Debug output includes the current drawable, texture, colors, ped model hash, and tied state.

## Safety behavior

Saved hair exists only in local client memory. On a respawn or resource stop, the resource restores the snapshot only when the same ped is still wearing the exact temporary appearance; it never guesses. Character unloads/logouts, ped replacements, unsupported model changes, and external changes to hair component 2 discard the snapshot. If an appearance editor changes the tied hair drawable, texture, or colors, this resource relinquishes control instead of later overwriting the editor's result.

## License

Released under the MIT License. See `LICENSE`.
