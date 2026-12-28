# Meshanics

Meshanics is a Linux and Android project for procedural character animation in Godot 4.7.2. It builds on the Meshembly model viewer. Inspect a rig in motion, compare the same pose across six original characters, or import a model of your own. Character generation is planned for a future release.

![Tempo in the model library with the On comms pose selected](docs/screenshots/viewer.webp)

## Explore the viewer

Choose **Open viewer** or press Enter. Select a portrait or use the left and right arrow keys to change characters. Drag horizontally to rotate, scroll or pinch to zoom, and drag vertically while zoomed to pan. Double-click, double-tap or choose **Reset** to restore the camera.

![Vesper, Selene, Tempo, Aster, Delta and Gale in six different poses](docs/screenshots/lineup.webp)

The four tools below the character name control the preview.

| Tool | What you can do |
| --- | --- |
| Rename | Give a character a display name. Enter the original name to restore it. |
| Animations | Choose from six poses and six movement loops. Pause playback or cycle through 1×, 0.5× and 1.5× speed. |
| Physics | Tune hair and cloth motion. Select individual bones to adjust motion, visibility or rigid attachments. |
| Lighting | Adjust exposure, shadow depth, rim light and contact shadows. Recognized faces have additional shading controls. |

![Selene up close with the model lighting controls open](docs/screenshots/lighting.webp)

![Meshanics opening portrait with Vesper at ease](docs/screenshots/portrait.webp)

## Inspect weapons

Choose **Weapons** from the portrait or character library. Pick a silhouette or use the left and right arrow keys. Drag to rotate, scroll or pinch to zoom, and double-click or double-tap to reset the view. **Characters** or **Esc** returns you to your previous view.

![Bastion with its two grip points highlighted](docs/screenshots/weapons.webp)

**Show grips** marks the primary hand in mint and the supporting hand in amber. The markers are reference points for future animation work. Characters do not equip the weapons yet.

[Weapon geometry](scripts/weapon.gd) is generated in Godot. Each model uses metres, with +X pointing along the barrel or blade and +Y up. Its local children include `PrimaryGrip`, `SupportGrip` and either `Muzzle` or `Tip`. Only the viewer recenters the model for inspection.

## Import MMD models

Choose **Import MMD** and select a PMX, PMD, ZIP or supported RAR file. If an archive contains several models, choose one variant. You can also drop a file into the window.

## Build and run

Open [project.godot](project.godot) in the standard Godot 4.7.2 editor and press **F5**. Install matching export templates for release builds. The commands below run from the directory containing `project.godot` and assume the editor executable is named `godot` on your PATH. All presets are also available under **Project → Export**.

### Linux x86-64

```sh
mkdir -p build/linux
touch build/.gdignore
godot --headless --import
godot --headless --export-release "Linux" build/linux/Meshanics.x86_64
cp art/RAR-NOTICE.md build/linux/
chmod +x build/linux/Meshanics.x86_64
./build/linux/Meshanics.x86_64
```

Distribute the executable, `Meshanics.pck` and the notice together. Restore the executable bit with `chmod +x` if you unpack a build made on Windows.

### Android test build

Install the matching Godot export templates and configure the Java and Android SDK paths in the editor. The Android preset builds a signed debug APK for ARM64 and ARM32 with package ID `com.kryptoknight0.meshanics`.

```sh
mkdir -p build/android
touch build/.gdignore
godot --headless --import
godot --headless --export-debug Android build/android/Meshanics-debug.apk
```

### Optional Windows x86-64 export

In PowerShell, run the following commands with the standard editor on your PATH.

```powershell
godot --headless --import
.\build.ps1 -Target 'Windows Desktop'
```

Launch `build\Meshanics.exe`. Keep `Meshanics.pck` and `RAR-NOTICE.md` beside it. **F11** toggles fullscreen and **Esc** opens the exit dialog.

[build-windows.ps1](build-windows.ps1) is a shortcut for the Windows target. The [PowerShell helper](build.ps1) also accepts `-Target Linux`. Both scripts use the same settings.

| Setting | Default | Override |
| --- | --- | --- |
| Editor | `godot` or `godot4` on PATH | `-Godot` or `$env:GODOT` |
| Templates | Godot’s installed templates | `-Templates` or `$env:GODOT_TEMPLATES` |
| Output | `build/` beside the project file | `-OutputDir` |

Command-line arguments take precedence over environment variables. If you supply a template directory, point it at the folder containing the release template files.

## Credits

Meshanics includes six original rigged characters, their texture atlases, procedural animation previews and cel shaders. The GDScript RAR reader draws on [RARLAB's format notes](https://www.rarlab.com/technote.htm) and [rardecode by Nicholas Waples](https://github.com/nwaples/rardecode). All presets include the [BSD notice](art/RAR-NOTICE.md).
