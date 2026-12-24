# A So Called Phantom — playable prototype

An open-world ghost-hero adventure built in Godot 4.3: explore Amity Park, go ghost, fly, phase through walls, capture ghosts with the Fenton Thermos and dive into the Ghost Zone. Personalise your ghost form in the Ghost Form Studio.

## New in v0.2.0
- **Animated characters in real 3D clothing.** Danny wears his white tee with the red oval, jeans and red sneakers. His ghost form is the black jumpsuit with white gloves, boots, belt and collar, and white hair. Jack, Maddie, Jazz, Sam, Tucker, Mr. Lancer, Frostbite and the Guys in White wear show-accurate outfits, and pedestrians are dressed at random.
- **A flashier transformation**: blazing rings, sparks, an energy wave and a glowing seam that sweeps across body and clothes. About every third time you go ghost, a skippable "I'm going ghost!" cutscene plays. It can be turned off in Settings.
- **A realistic look**: physically based lighting, ambient occlusion, reflections, haze and soft shadows. Roads, sidewalks and buildings are textured, and windows show rooms that light up at night.
- **New world detail**: detailed city buildings and street furniture, a furnished Fenton lab and Axion Labs, health packs, and eye-drone enemies for Technus.
- Better flight, aiming and zoom, a weapon and power wheel (hold Tab), and Danny's ghost sense when a ghost appears nearby.
- A **Body type** option in Ghost Form Studio.

Art: Quaternius' CC0 Universal Base Characters, Universal Animation Library, Downtown City MegaKit and Sci-Fi Essentials Kit.

**Includes:** Story Chapters 1–3 (Lunch Lady, Box Ghost, Skulker, Walker), 12 ghost powers, dynamic city events, an aerial race, 27 collectible artifacts, day/night cycle and save/load. Single-player only for now.

## Downloads

| Platform | File |
|---|---|
| Linux (x86_64) | `ASoCalledPhantom-*-linux-x86_64.tar.gz` |
| macOS (Intel + Apple Silicon) | `ASoCalledPhantom-*-macos-universal.zip` |

### Linux
```bash
tar -xzf ASoCalledPhantom-*-linux-x86_64.tar.gz
./ASoCalledPhantom.x86_64
```
Uses Vulkan. On older PCs without Vulkan, run `./ASoCalledPhantom-OpenGL.sh` instead.

### macOS
Unzip and move **A So Called Phantom.app** to Applications. The app is not notarized by Apple, so the first launch is blocked: **right-click the app → Open → Open**, or run:
```bash
xattr -dr com.apple.quarantine "/Applications/A So Called Phantom.app"
```

## Controls
WASD move · Mouse camera · **G** go ghost (Space skips the cutscene) · Space fly/ascend · C descend · Shift boost · Alt barrel-roll dodge · LMB fire · RMB aim (mouse wheel = zoom, X = swap shoulder) · hold **Tab** for the weapon & power wheel · 2 shield · 3 phase · 4 ice · Q ghost sense · V invisibility · R Ghostly Wail · hold **E** to talk / capture with the Fenton Thermos · M map · Esc menu. Gamepads supported.

---
*Fan-made, non-commercial prototype inspired by Danny Phantom (Nickelodeon/Paramount). Not affiliated with or endorsed by the rights holders.*
