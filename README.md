# One4All - WoW Forever Addon

Enhanced nameplates for World of Warcraft (Forever/Classic Era) with aggro tracking, detailed health display, and intelligent nameplate stacking.

## Features

### 🎯 Aggro Percentage Display
- Shows real-time aggro percentage on enemy nameplates
- Color-coded threat levels:
  - 🟢 **Green** (< 50%): Safe
  - 🟡 **Yellow** (50-79%): Warning
  - 🔴 **Red** (≥ 80%): Danger / About to pull aggro
- Uses `UnitDetailedThreatSituation` for accurate threat data

### ❤️ Health Display (Numbers + Percentage)
- Current/Max health as formatted numbers (e.g., `1.2M / 5.0M`)
- Health percentage in parentheses (e.g., `(24%)`)
- Compact formatting: `1.2k`, `1.2M` for readability
- Updates in real-time on health changes

### 📚 Stackable Combat Nameplates
- **In combat**: All enemy nameplates stack vertically above each other
- **Non-overlapping**: Vertical offset prevents nameplates from covering each other
- **Clickable**: Left-click any stacked nameplate to target that unit
- **Distance-sorted**: Closest enemy at bottom, furthest at top
- **Frame-level management**: Ensures proper click priority
- **Auto-disables** when leaving combat (returns to default positioning)

## Installation

1. Download the latest release from [GitHub Releases](https://github.com/smir4ge/One4All/releases)
2. Extract to `Interface/AddOns/One4All/`
3. Reload UI (`/reload`) or restart WoW

Or use your favorite addon manager (CurseForge, WoWUp, Ajour, etc.)

## Commands

| Command | Description |
|---------|-------------|
| `/one4all` or `/14a` | Show help |
| `/one4all config` | Open configuration panel |
| `/one4all reset` | Reset all settings to defaults |

## Configuration

Open the config panel with `/one4all config` or through Interface → AddOns → One4All.

### Nameplate Options
- **Show Aggro Percentage** - Toggle aggro % display
- **Show Health Numbers** - Toggle current/max health numbers
- **Show Health Percentage** - Toggle health % display
- **Stack Nameplates in Combat** - Enable vertical stacking
- **Stack Vertical Offset** - Distance between stacked nameplates (20-100px)

### Aggro Thresholds (Advanced)
- Low Threshold (default: 50%) - Green to Yellow transition
- High Threshold (default: 80%) - Yellow to Red transition
- Custom colors for each threat level

## Technical Details

### Requirements
- WoW Forever / Classic Era (Interface 11400+)
- No external dependencies

### API Usage
- `C_NamePlate.GetNamePlates()` - Enumerate active nameplates
- `C_NamePlate.GetNamePlateForUnit(unit)` - Get nameplate for unit
- `UnitDetailedThreatSituation("player", unit)` - Threat data
- `UnitHealth(unit)`, `UnitHealthMax(unit)` - Health data
- `NAME_PLATE_UNIT_ADDED/REMOVED` - Nameplate lifecycle events
- `PLAYER_REGEN_DISABLED/ENABLED` - Combat state tracking

### Architecture
```
One4All/
├── One4All.toc          # Addon manifest
├── Core.lua             # Core initialization, events, slash commands
├── Nameplates.lua       # Nameplate enhancement module (main logic)
├── Config.lua           # Configuration panel (Interface Options)
└── README.md            # This file
```

## Development

### Building from Source
```bash
git clone https://github.com/smir4ge/One4All.git
cd One4All
# No build step required - pure Lua
```

### Testing
1. Copy folder to `Interface/AddOns/One4All/`
2. `/reload` in-game
3. Check chat for "One4All v1.0.0 loaded"
4. Engage combat with multiple enemies to test stacking

### Contributing
1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a Pull Request

## Known Issues / Limitations

- Stacking only works in combat (by design)
- Requires nameplates to be enabled (Esc → Interface → Names → "Always Show Nameplates")
- Aggro tracking only works for units you're in combat with
- Health updates throttled to 10/sec for performance

## Roadmap

- [ ] Config UI with AceConfigDialog
- [ ] Custom fonts/textures support
- [ ] Friendly nameplate enhancements
- [ ] Cast bars on nameplates
- [ ] Debuff icons on nameplates
- [ ] Profile support (per-character/spec)
- [ ] Localization (deDE, frFR, esES, etc.)

## License

MIT License - Feel free to use, modify, and distribute.

## Credits

- Built for WoW Forever / Classic Era community
- Inspired by ThreatPlates, KuiNameplates, Plater
- Thanks to the WoW AddOn API documentation contributors

## Support

- **Issues**: [GitHub Issues](https://github.com/smir4ge/One4All/issues)
- **Discussions**: [GitHub Discussions](https://github.com/smir4ge/One4All/discussions)

---

**Made with ❤️ for WoW Forever**