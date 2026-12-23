# Asset pipeline

The game ships a curated subset of four CC0 packs by Quaternius
(https://quaternius.com):

| Pack | Used for |
|---|---|
| Universal Base Characters | the hero, the cast, pedestrians, Guys in White |
| Universal Animation Library 1 + 2 | 40 animation clips (`assets/anims/ual_anims.res`) |
| Downtown City MegaKit | midtown buildings, crosswalks, bollards, planters, rooftop AC units |
| Sci-Fi Essentials Kit | lab furniture, satellite dish, health packs, rifles, eye drones |

To rebuild `assets/` from the original downloads:

1. Unzip the packs into one folder as `anim/`, `chars/`, `city/` and `scifi/`.
2. `python3 tools/asset_pipeline/pipeline.py <that folder> assets` (needs Pillow).
   This copies the models the game uses, shrinks textures to 1024 px, bakes
   body-region ids and chest coordinates into the character meshes'
   `COLOR_0`, and generates the clothing meshes (`garments.py`): each garment
   is a shell of the body triangles it covers, pushed out along smoothed
   normals, with a thickness lip on every hem, skinned to the same skeleton.
3. Copy `UAL1_Standard.glb` and `UAL2_Standard.glb` into `assets/anims_src/`,
   import the project, then run
   `godot --headless --path . -s res://tools/extract_anims.gd`.

`tools/character_sheet.gd` renders a grid of dressed, animated characters
to `user://character_sheet.png` for checking outfits and clips.
