# VidorUI 0.2.0

Roblox UI library by Vidorxy. Modular source in `src/`, generated single file in `build/VidorUI.lua`.

## Layout
- `src/core` Tween, Maid, Theme, Root, Util, Context
- `src/systems` Icons (Lucide), Tooltip, Notify, Dialog, Config
- `src/components` Base + one file per component group, `Registry.lua` wires `Container:Create<Name>`
- `src/window` Window shell, Tabs/search
- `src/api/PublicAPI.lua` the public table; `loader.lua` runs src from the workspace; `build.py` bundles it
- `examples/example.lua`

## Use
1. Single file: put `build/VidorUI.lua` in the executor workspace root, then run `examples/example.lua`.
2. Modular: put `VidorUI_build/` in the workspace and `loadstring(readfile("VidorUI_build/loader.lua"))()`.
3. After editing `src/`, run `python3 build.py`.

## Requirements
`loadstring` and an HTTP function on first run (Lucide download, then cached). `readfile/writefile` optional (config files, icon cache). Parent defaults to `gethui()`, else PlayerGui.

## Icons
Real Lucide artwork via lucide-roblox. `VidorUI.Icons:LoadLucide{...}`, `:Register(name, def)`, `:RegisterAtlas{...}`, `:Has(name)`, `:List()`. If Lucide fails to load, icons are blank (a warning is printed); no Unicode stand-ins.

## API changes from 0.1.0
- Default theme is `Vidor` (was `Dark`; `Dark` is gone). `SetAccent(color, color2?, textColor?)` gained a second gradient color.
- `Icons:Resolve` returns nil instead of a glyph when nothing resolves.
- Tab sections are not expandable unless `Expandable = true`.
