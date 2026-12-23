"""Generate real clothing meshes for the Universal Base Characters.

Each garment is a shell built from the body triangles it covers, pushed out
along smoothed normals by the garment's fit, with a thickness lip added along
every open edge (hems, cuffs, collars). Garments keep the body's skin weights,
so they deform with every animation. UV0/UV1 carry the bind-pose position so
fabric shaders can lay out weave, seams and prints in body space.
"""
import json, os, struct, math
from pipeline_lib import read_acc

HEAD, COLLAR, TORSO, UPPERARM, FOREARM, HAND, BELT, HIPS, THIGH, CALF, BOOT = range(11)


def garment_defs(H, A):
    """H scales heights, A scales arm reach (female body is smaller)."""
    ax = lambda x: abs(x) / A
    y = lambda v: v * H
    return {
        # name: (predicate(region, x, y, z), offset, lip thickness)
        "Tee": (lambda r, X, Y, Z: r == TORSO or (r == BELT and Y > y(1.05)) or (r == UPPERARM and ax(X) < 0.36), 0.016, 0.007),
        "TeeCollar": (lambda r, X, Y, Z: r in (TORSO, COLLAR) and Y > y(1.50) and abs(X) < 0.13, 0.023, 0.008),
        "LongSleeve": (lambda r, X, Y, Z: r in (TORSO, UPPERARM) or (r == BELT and Y > y(1.05)) or (r == FOREARM and ax(X) < 0.66), 0.016, 0.007),
        "Jeans": (lambda r, X, Y, Z: r in (BELT, HIPS, THIGH, CALF) or (r == BOOT and Y > y(0.11)), 0.014, 0.006),
        "Sneakers": (lambda r, X, Y, Z: r == BOOT and Y < y(0.13), 0.022, 0.008),
        "Suit": (lambda r, X, Y, Z: r in (TORSO, UPPERARM, BELT, HIPS, THIGH, CALF, COLLAR) or (r == FOREARM and ax(X) < 0.6) or (r == BOOT and Y > y(0.3)), 0.007, 0.004),
        "SuitCollar": (lambda r, X, Y, Z: r in (HEAD, COLLAR, TORSO) and y(1.49) < Y < y(1.57) and abs(X) < 0.11 and not (r == HEAD and Z > 0.07), 0.013, 0.008),
        "Gloves": (lambda r, X, Y, Z: r == HAND or (r == FOREARM and ax(X) > 0.57), 0.009, 0.006),
        "Boots": (lambda r, X, Y, Z: r == BOOT or (r == CALF and Y < y(0.47)), 0.017, 0.007),
        "Belt": (lambda r, X, Y, Z: r in (BELT, HIPS, TORSO) and y(1.0) < Y < y(1.075), 0.021, 0.01),
    }


def _norm(v):
    l = math.sqrt(v[0] ** 2 + v[1] ** 2 + v[2] ** 2) or 1.0
    return (v[0] / l, v[1] / l, v[2] / l)


def add_garments(gltf_path, body_mesh, H=1.0, A=1.0):
    g = json.load(open(gltf_path))
    binpath = os.path.join(os.path.dirname(gltf_path), g["buffers"][0]["uri"])
    binary = bytearray(open(binpath, "rb").read())
    mi = next(i for i, m in enumerate(g["meshes"]) if m["name"] == body_mesh)
    pr = g["meshes"][mi]["primitives"][0]
    at = pr["attributes"]
    pos, _, _ = read_acc(g, binary, at["POSITION"])
    nrm, _, _ = read_acc(g, binary, at["NORMAL"])
    jnt, _, _ = read_acc(g, binary, at["JOINTS_0"])
    wgt, _, _ = read_acc(g, binary, at["WEIGHTS_0"])
    col, _, _ = read_acc(g, binary, at["COLOR_0"])
    idx = [i[0] for i in read_acc(g, binary, pr["indices"])[0]]
    tris = [idx[i:i + 3] for i in range(0, len(idx), 3)]
    region = [c[0] // 16 for c in col]
    # Smooth normals across UV seams so shells don't crack.
    acc = {}
    for i, p in enumerate(pos):
        k = (round(p[0], 4), round(p[1], 4), round(p[2], 4))
        s = acc.setdefault(k, [0.0, 0.0, 0.0])
        for c in range(3):
            s[c] += nrm[i][c]
    smooth = [_norm(acc[(round(p[0], 4), round(p[1], 4), round(p[2], 4))]) for p in pos]
    body_node = next(i for i, n in enumerate(g["nodes"]) if n.get("mesh") == mi)
    parent = next((i for i, n in enumerate(g["nodes"]) if body_node in n.get("children", [])), None)

    def blob(data):
        while len(binary) % 4:
            binary.append(0)
        off = len(binary)
        binary.extend(data)
        g["bufferViews"].append({"buffer": 0, "byteOffset": off, "byteLength": len(data)})
        return len(g["bufferViews"]) - 1

    def accessor(data, ctype, typ, count, mn=None, mx=None):
        a = {"bufferView": blob(data), "componentType": ctype, "count": count, "type": typ}
        if mn is not None:
            a["min"], a["max"] = mn, mx
        g["accessors"].append(a)
        return len(g["accessors"]) - 1

    for name, (pred, offset, lip) in garment_defs(H, A).items():
        inside = [pred(region[i], *pos[i]) for i in range(len(pos))]
        sel = [t for t in tris if all(inside[v] for v in t)]
        if not sel:
            print("  (empty)", name)
            continue
        remap = {}
        P, N, U0, U1, J, W, I = [], [], [], [], [], [], []

        def vert(v, off):
            key = (v, off)
            if key not in remap:
                remap[key] = len(P)
                n = smooth[v]
                p = pos[v]
                P.append((p[0] + n[0] * off, p[1] + n[1] * off, p[2] + n[2] * off))
                N.append(n)
                U0.append((p[0], p[1]))
                U1.append((p[2], 1.0 if off < offset else 0.0))
                J.append(jnt[v])
                W.append(wgt[v])
            return remap[key]

        edges = {}
        for t in sel:
            I.extend(vert(v, offset) for v in t)
            for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])):
                k = (min(a, b), max(a, b))
                edges[k] = edges.get(k, 0) + 1
                edges[(k, "dir")] = (a, b)
        # Thickness lip along open edges: hems, cuffs and collars.
        for k, cnt in list(edges.items()):
            if isinstance(k[1], str) or cnt != 1:
                continue
            a, b = edges[(k, "dir")]
            oa, ob = vert(a, offset), vert(b, offset)
            ia, ib = vert(a, offset - lip), vert(b, offset - lip)
            I.extend([ob, oa, ia, ob, ia, ib])
        n = len(P)
        pdata = b"".join(struct.pack("<3f", *p) for p in P)
        mn = [min(p[c] for p in P) for c in range(3)]
        mx = [max(p[c] for p in P) for c in range(3)]
        attrs = {
            "POSITION": accessor(pdata, 5126, "VEC3", n, mn, mx),
            "NORMAL": accessor(b"".join(struct.pack("<3f", *v) for v in N), 5126, "VEC3", n),
            "TEXCOORD_0": accessor(b"".join(struct.pack("<2f", *v) for v in U0), 5126, "VEC2", n),
            "TEXCOORD_1": accessor(b"".join(struct.pack("<2f", *v) for v in U1), 5126, "VEC2", n),
            "JOINTS_0": accessor(b"".join(struct.pack("<4B", *v) for v in J), 5121, "VEC4", n),
            "WEIGHTS_0": accessor(b"".join(struct.pack("<4f", *v) for v in W), 5126, "VEC4", n),
        }
        ind = accessor(b"".join(struct.pack("<I", v) for v in I), 5125, "SCALAR", len(I))
        g["materials"].append({"name": "M_Garment_" + name, "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0, "roughnessFactor": 0.8}})
        g["meshes"].append({"name": "Garment_" + name, "primitives": [{"attributes": attrs, "indices": ind, "material": len(g["materials"]) - 1}]})
        g["nodes"].append({"name": "Garment_" + name, "mesh": len(g["meshes"]) - 1, "skin": g["nodes"][body_node].get("skin", 0)})
        ni = len(g["nodes"]) - 1
        if parent is None:
            g["scenes"][g.get("scene", 0)]["nodes"].append(ni)
        else:
            g["nodes"][parent].setdefault("children", []).append(ni)
        print("  garment %-11s %5d tris" % (name, len(I) // 3))
    g["buffers"][0]["byteLength"] = len(binary)
    open(binpath, "wb").write(binary)
    json.dump(g, open(gltf_path, "w"))
