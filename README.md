# MapSynth Lab

MapSynth Lab turns Lua recipes into tileable PBR materials. Start with one of [100 editable recipes](lab/recipes/), from birch bark and black sand to glacier ice, handmade paper, and glazed ceramics. [Build it on Windows](#build-from-source) to run it as a desktop app or in your browser.

## Make a material

1. Click the recipe name to browse the collection. Search by recipe ID or by name, category or group in any supported language. Choose **English**, **日本語**, **简体中文** or **繁體中文** in the header. The app remembers your choice.
2. Edit the Lua, choose a seed and a resolution (256, 512, 1024 or 2048 pixels per side), then click **Regenerate** or press **Ctrl+Enter**.
3. Choose one of eight preview models. Drag to orbit, scroll to zoom, and double-click to reset the view. To check seams, select a map and set tiling to 2× or higher.

**Size** scales the model from 1.0 (original) to 10.0. Widen the wall or lengthen the cylinder or tree to fit more texture along that axis. Both ground models span four tiles per side at 1× tiling.

**Parallax** uses the height map to show depth as you orbit. The silhouette stays fixed. Adjust **Height** from 0% to 200% (default 100%). On narrow screens, tap **Height** to open the slider. At 0% or with Parallax off, normal mapping stays active. Toggling Parallax preserves the setting. **Wireframe** overlays the actual triangles. Preview controls leave the bake and exports unchanged.

Try changing `knots` from `6` to `0` in this bark recipe. Keep the seed fixed to see what changes. The editor supplies `seed` and `size` from the controls. Open the **API guide** for other options.

```lua
local bark = mapsynth.bark({ seed = seed, years = 44, knots = 6 })
bark:weather(0.18)
return bark:bake(size)
```

## Export

Try edits at 512, then regenerate at the final size. At 2048, the four uncompressed RGBA maps alone take 64 MiB. Generation and export need additional memory and can pause the app. Use a smaller size on low-memory devices.

**Export** uses the last successful bake, so regenerate after editing. You can save a single PNG or the Lua recipe. **All maps + recipe** puts the recipe and all four PNGs in a ZIP. The maps are albedo (sRGB), normal (OpenGL +Y), roughness, and height.

Each recipe keeps its own draft until you close the app or reload the page. To pick up where you left off, paste the exported Lua into the editor. The first line sets the saved seed and size. Delete it to use the current controls.

## Build from source

Use Windows x64, PowerShell 7.4 or later, and the .NET 11 SDK with `net8.0` support. The first build needs access to NuGet.org.

Run these commands from the MapSynthLab repository root. First, clone the core library alongside MapSynthLab. The build looks for `../MapSynth-CSharp/MapSynth.csproj` and `../MapSynth-CSharp/src/`.

```powershell
git clone https://github.com/takuma-komatsu/MapSynth-CSharp.git ../MapSynth-CSharp
git -C ../MapSynth-CSharp checkout --detach 964011755772766949d45f6d1521e8de83a3e803
```

Download the Windows x64 editor and Web templates from [Godot-dn2cpp 4.7.2-dn2cpp.19.5](https://github.com/takuma-komatsu/godot-dn2cpp/releases/tag/4.7.2-dn2cpp.19.5). Desktop and Web builds both require these downloads.

1. Extract the editor into `deps/` so that `deps/Godot-dn2cpp/RELEASE.txt` exists.
2. Save `godot-4.7.2-dn2cpp.19.5-web-templates.zip` in `deps/` beside the included `.zip.provenance` file. Leave the ZIP intact.

You can also point the build at existing files. Paths can be absolute or relative to the repository root.

- Set `$env:MAPSYNTH_GODOT` to the editor folder containing `RELEASE.txt`.
- Set `$env:MAPSYNTH_WEB_TEMPLATES` to the ZIP file. Keep the matching `.zip.provenance` file from `deps/` beside it.

### Add a language

Register the language tag, native name and preferred system font in [locales.json](lab/locales.json). Add a matching JSON file in [i18n](lab/i18n/) using the Japanese file as a template. Keep the guide in English row order with the shared code row empty. Missing labels fall back to English. Rebuild both targets to refresh the catalog and startup screen.

### Run on Windows

```powershell
pwsh -File tools/Build.ps1 Desktop
```

### Run in a browser

Build the site and serve `artifacts/web/` over HTTP with Node.js 24.

```powershell
pwsh -File tools/Build.ps1 Web
node tools/serve.mjs
```

Open the address printed by the server in a browser with WebGL 2 and WebAssembly SIMD support. Press **Ctrl+C** to stop the server.

To test the Web build, run `pwsh -File tools/Verify.ps1 -NormalOnly`. The browser checks use Chrome. Set `$env:CHROME` to the full path to `chrome.exe` if needed.

### Standalone Windows build

Install Visual Studio’s **Desktop development with C++** workload and the Godot 4.7.2 .NET export templates.

```powershell
pwsh -File tools/Build.ps1 Windows
```

The script launches the exported app briefly. To run it again, open `MapSynthLab.exe` and keep the other files in `artifacts/windows/` alongside it.

## Credits

Open **Credits** in the footer to read licenses and notices offline. Select Godot to see the running engine’s MIT text, component copyrights and third-party licenses. The [bundled notices](lab/licenses/) include the pitch-shift attribution missing from Godot 4.7.2’s catalog and licenses for the other dependencies. The [component list](lab/credits.json) links to their sources, including [the exact MapSynth-CSharp revision](https://github.com/takuma-komatsu/MapSynth-CSharp/tree/964011755772766949d45f6d1521e8de83a3e803). When updating a dependency, update its source link and notices together.

[MapSynth-CSharp](https://github.com/takuma-komatsu/MapSynth-CSharp) is a C# port of [MapSynth](https://github.com/xirtus/Mapsynth) by xirtus. [Lua-CSharp](https://github.com/nuskey8/Lua-CSharp) runs the recipes, [Godot](https://godotengine.org/) renders the preview, and [dn2cpp](https://github.com/takuma-komatsu/dn2cpp) compiles C# for export.

The Lua editor bundles [JetBrains Mono](https://www.jetbrains.com/lp/mono/) Regular as WOFF2 for the Web and TTF for desktop, with system fallbacks for CJK. Comments use color alone so the highlighted text stays aligned with the caret across scripts. No font installation is needed.

The fonts and [SIL Open Font License 1.1](lab/licenses/JetBrainsMono.txt) come unmodified from [JetBrainsMono-2.304.zip](https://github.com/JetBrains/JetBrainsMono/releases/tag/v2.304). [Build preparation](tools/Prepare.ps1) verifies their SHA-256 hashes.

## License

MapSynth Lab is licensed under the [MIT License](LICENSE). MapSynth-CSharp is separately licensed under [MPL-2.0](https://github.com/takuma-komatsu/MapSynth-CSharp/blob/main/LICENSE). Other dependencies retain their respective licenses.
