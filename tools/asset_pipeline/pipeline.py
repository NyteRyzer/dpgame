"""Package the Quaternius asset packs for A So Called Phantom.
usage: python3 tools/asset_pipeline/pipeline.py <extracted_packs_dir> assets
  <extracted_packs_dir> holds the unzipped packs as anim/, chars/, city/, scifi/
- copies only the models the game uses
- downsizes textures to 1024px
- bakes body-region ids (and a chest-logo mask) into the hero meshes' COLOR_0
"""
import json, os, shutil, struct, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from garments import add_garments
from PIL import Image

SRC, DST = sys.argv[1], sys.argv[2]
TEX_MAX = 1024

def tex(src, dst):
    if os.path.exists(dst):
        return
    im = Image.open(src)
    if max(im.size) > TEX_MAX:
        im = im.resize((TEX_MAX, TEX_MAX) if im.size[0] == im.size[1] else (TEX_MAX, int(im.size[1] * TEX_MAX / im.size[0])), Image.LANCZOS)
    im.save(dst, optimize=True)

def copy_gltf(gltf, tex_dirs, out_dir, rename=None):
    os.makedirs(out_dir, exist_ok=True)
    g = json.load(open(gltf))
    d = os.path.dirname(gltf)
    for b in g.get("buffers", []):
        shutil.copy(os.path.join(d, b["uri"]), os.path.join(out_dir, b["uri"]))
    for im in g.get("images", []):
        uri = im["uri"]
        for td in [d] + tex_dirs:
            p = os.path.join(td, uri)
            if os.path.exists(p):
                tex(p, os.path.join(out_dir, uri))
                break
            alt = os.path.join(td, uri.replace("_png.png", ".png"))
            if os.path.exists(alt):
                tex(alt, os.path.join(out_dir, uri))
                break
        else:
            print("  missing texture", uri)
    out = os.path.join(out_dir, rename or os.path.basename(gltf))
    json.dump(g, open(out, "w"))
    return out

# --- hero region baking -----------------------------------------------------
COMP = {5120: ("b", 1), 5121: ("B", 1), 5122: ("h", 2), 5123: ("H", 2), 5125: ("I", 4), 5126: ("f", 4)}
NCOMP = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}

def read_acc(g, binary, idx):
    a = g["accessors"][idx]
    bv = g["bufferViews"][a["bufferView"]]
    fmt, size = COMP[a["componentType"]]
    n = NCOMP[a["type"]]
    stride = bv.get("byteStride", size * n)
    base = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    out = []
    for i in range(a["count"]):
        out.append(struct.unpack_from("<" + fmt * n, binary, base + i * stride))
    return out, base, stride

HEAD, COLLAR, TORSO, UPPERARM, FOREARM, HAND, BELT, HIPS, THIGH, CALF, BOOT = range(11)

def bake_regions(gltf_path, body_mesh_names, chest_y=1.36):
    g = json.load(open(gltf_path))
    binpath = os.path.join(os.path.dirname(gltf_path), g["buffers"][0]["uri"])
    binary = bytearray(open(binpath, "rb").read())
    joints = [g["nodes"][j]["name"] for j in g["skins"][0]["joints"]]
    for m in g["meshes"]:
        for pr in m["primitives"]:
            att = pr["attributes"]
            body = m["name"] in body_mesh_names
            pos, _, _ = read_acc(g, binary, att["POSITION"])
            jnt, _, _ = read_acc(g, binary, att["JOINTS_0"])
            wgt, _, _ = read_acc(g, binary, att["WEIGHTS_0"])
            col, cbase, cstride = read_acc(g, binary, att["COLOR_0"])
            assert g["accessors"][att["COLOR_0"]]["componentType"] == 5121
            ys = [p[1] for p in pos]
            for i in range(len(pos)):
                w = {}
                for j, x in zip(jnt[i], wgt[i]):
                    if x > 0:
                        w[joints[j]] = w.get(joints[j], 0) + x
                def ws(*names):
                    return sum(v for k, v in w.items() if any(k.startswith(n) for n in names))
                top = max(w, key=w.get)
                x, y, z = pos[i]
                if not body:
                    region = HEAD
                elif ws("Head") > 0.5 or (top.startswith("neck") and ws("spine_03") < 0.25):
                    region = HEAD
                elif top.startswith("neck") or (ws("neck") > 0.3):
                    region = COLLAR
                elif ws("hand", "index", "middle", "pinky", "ring", "thumb") > 0.5:
                    region = HAND
                elif top.startswith("lowerarm"):
                    region = FOREARM
                elif top.startswith("upperarm"):
                    region = UPPERARM
                elif ws("foot", "ball") > 0.4 or (top.startswith("calf") and y < 0.36):
                    region = BOOT
                elif top.startswith("calf"):
                    region = CALF
                elif top.startswith("thigh") and ws("pelvis") < 0.35:
                    region = THIGH
                elif ws("pelvis") > 0.25 and ws("spine_01", "spine_02") > 0.25 and y > 0.98:
                    region = BELT
                elif top.startswith("pelvis") or top.startswith("thigh"):
                    region = HIPS
                else:
                    region = TORSO
                # Chest coordinates for a smooth logo drawn in the shader:
                # G/B hold the position relative to the chest centre, A marks
                # the front of the torso.
                cx = cy = 0.5
                front = 0
                if body and region in (TORSO, COLLAR) and z > 0.02:
                    cx = min(max(x / 0.11 / 4.0 + 0.5, 0.0), 1.0)
                    cy = min(max((y - chest_y) / 0.085 / 4.0 + 0.5, 0.0), 1.0)
                    front = 255
                struct.pack_into("<BBBB", binary, cbase + i * cstride, region * 16 + 8, int(cx * 255), int(cy * 255), front)
    open(binpath, "wb").write(binary)
    counts = {}
    print("  baked regions into", os.path.basename(gltf_path))

# --- run ---------------------------------------------------------------------
chars = os.path.join(SRC, "chars/Universal Base Characters[Standard]")
base = os.path.join(chars, "Base Characters/Godot - UE")
hair = os.path.join(chars, "Hairstyles/Rigged to Head Bone/glTF (Godot -Unreal)")
cdst = os.path.join(DST, "characters")
for name, bodymesh, chest in [("Superhero_Male_FullBody", "Sphere.005_Retopology.004", 1.36), ("Superhero_Female_FullBody", "Superhero_Female", 1.30)]:
    out = copy_gltf(os.path.join(base, name + ".gltf"), [base], cdst)
    bake_regions(out, {bodymesh}, chest)
    add_garments(out, bodymesh, *( (1.0, 1.0) if "Male" in name else (0.975, 0.89) ))
for h in ["Hair_SimpleParted", "Hair_Buzzed", "Hair_Long", "Hair_Buns", "Hair_BuzzedFemale", "Hair_Beard"]:
    copy_gltf(os.path.join(hair, h + ".gltf"), [hair, base], cdst)

city = os.path.join(SRC, "city/Exports/glTF (Godot)")
ctex = os.path.join(SRC, "city/Textures")
for n in ["Building_Large_2", "Building_Medium_2_001", "Building_Small_1", "Prop_ACUnit", "Prop_Bollard", "Prop_Planter_Single", "Prop_ManholeCover", "Prop_Drain", "Sidewalk_Planter", "Decal_Crosswalk", "Decal_Stop"]:
    copy_gltf(os.path.join(city, n + ".gltf"), [ctex], os.path.join(DST, "city"))

sci = os.path.join(SRC, "scifi/glTF")
stex = os.path.join(SRC, "scifi/Textures")
for n in ["Enemy_EyeDrone", "Enemy_Trilobite", "Gun_Rifle", "Prop_Desk_L", "Prop_Desk_Medium", "Prop_Locker", "Prop_Shelves_WideTall", "Prop_Shelves_ThinTall", "Prop_Crate", "Prop_Crate_Large", "Prop_Barrel1", "Prop_Chair", "Prop_HealthPack", "Prop_SatelliteDish", "Prop_Chest", "Prop_Mug"]:
    copy_gltf(os.path.join(sci, n + ".gltf"), [stex], os.path.join(DST, "scifi"))

for sub, lic in [("characters", os.path.join(chars, "License_Standard.txt")), ("city", os.path.join(SRC, "city/License_Standard.txt")), ("scifi", os.path.join(SRC, "scifi/License_Standard.txt"))]:
    shutil.copy(lic, os.path.join(DST, sub, "LICENSE.txt"))
print("done")
