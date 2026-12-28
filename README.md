# Meshanics

Meshanics is a Linux project for procedural character animation in Godot 4.7.2. It builds on the Meshembly model viewer. Inspect a rig in motion, compare the same pose across six original characters, or import a model of your own. Character generation is planned for a future release.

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

## Outpost 07

Choose **Test level** from the main menu or either viewer. **Operator** cycles the six built-in characters and the imported model if one was selected on entry. **Weapon** cycles all eight models on the inspection stand. The operator stays in a stationary pose while you explore.

![An operator and a Stratus rifle at the deployment point in Outpost 07](docs/screenshots/outpost.webp)

Use **Overview** to see the base and **Deployment** to return to the operator. The **Camera** arrows jump between those views and the ramp, stairs, ladders, rubble and cover. Choose **Menu** or press Esc to return to your previous viewer.

| Camera action | Mouse and keyboard | Touch |
| --- | --- | --- |
| Orbit | Left-drag | Drag |
| Pan | Right-drag or middle-drag | Move two fingers together |
| Zoom | Wheel | Pinch |
| Move around the yard | WASD, Q/E for height, Shift for speed | Pan and zoom or use the camera arrows |

The [Godot level](outpost.tscn) combines [22 reusable GLB models](art/outpost) on a 48 × 40 m apron. The ramp and twelve 20 cm steps reach a shared 2.4 m deck with two ladders. The low and high barriers measure 0.97 m and 2.15 m. The level creates static collision shapes at runtime and leaves the scenery beyond the walls decorative. The camera can move through geometry to inspect the layout.

## Import MMD models

Choose **Import MMD** and select a PMX, PMD, ZIP or supported RAR file. If an archive contains several models, choose one variant. You can also drop a file into the window.

## Build and run

Open [project.godot](project.godot) in the standard Godot 4.7.2 editor and press **F5**. Install matching export templates for release builds. The commands below run from the directory containing `project.godot` and assume the editor executable is named `godot` on your PATH. The Linux preset is also available under **Project → Export**.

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

Distribute the executable, `Meshanics.pck` and the notice together. **F11** toggles fullscreen and **Esc** opens the exit dialog from the character viewer.

If you use PowerShell, the [build helper](build.ps1) exports Linux x86-64 with `./build.ps1 -Target Linux`.

| Setting | Default | Override |
| --- | --- | --- |
| Editor | `godot` or `godot4` on PATH | `-Godot` or `$env:GODOT` |
| Templates | Godot’s installed templates | `-Templates` or `$env:GODOT_TEMPLATES` |
| Output | `build/` beside the project file | `-OutputDir` |

Command-line arguments take precedence over environment variables. If you supply a template directory, point it at the folder containing the Linux release template.

## Credits

Meshanics includes six original rigged characters, their texture atlases, procedural animation previews and cel shaders. The GDScript RAR reader draws on [RARLAB's format notes](https://www.rarlab.com/technote.htm) and [rardecode by Nicholas Waples](https://github.com/nwaples/rardecode). The Linux preset includes the [BSD notice](art/RAR-NOTICE.md).
