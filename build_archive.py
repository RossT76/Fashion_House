"""Build standalone FashionHouse.archive from FashionHouse_v1.json using WolvenKit.CLI.exe."""
import copy
import hashlib
import json
import math
import os
import shutil
import subprocess

BASE_DIR = r"N:\Mods\Cyberpunk 2077\Fashion House"
WB_JSON = os.path.join(BASE_DIR, "worldbuilder", "FashionHouse_v1.json")
BREW_SECTOR = r"C:\Users\rosst\.gemini\antigravity\brain\0e9dd1b8-c1b0-4868-b328-15c2ece0c70e\scratch\brew_extract\flesh_and_chrome\sectors\cafe.streamingsector.json"
BREW_BLOCK = r"C:\Users\rosst\.gemini\antigravity\brain\0e9dd1b8-c1b0-4868-b328-15c2ece0c70e\scratch\brew_extract\flesh_and_chrome\all.streamingblock.json"
BREW_DEVICES = r"C:\Users\rosst\.gemini\antigravity\brain\0e9dd1b8-c1b0-4868-b328-15c2ece0c70e\scratch\brew_extract\flesh_and_chrome\custom_devices.devices.json"

STAGE_DIR = os.path.join(BASE_DIR, "archive_build", "raw")
OUT_ARCHIVE_DIR = os.path.join(BASE_DIR, "archive_build", "out")


def euler_deg_to_quat(roll_deg, pitch_deg, yaw_deg):
    # World Builder / REDengine angles: Yaw(Z) * Pitch(X) * Roll(Y), same as blender_bridge.wb_euler_to_quat.
    # (Before 0.8.5 pitch and roll were swapped here, which made tilted pieces lean sideways.)
    p = math.radians(pitch_deg) * 0.5
    r = math.radians(roll_deg) * 0.5
    y = math.radians(yaw_deg) * 0.5
    cp, sp = math.cos(p), math.sin(p)
    cr, sr = math.cos(r), math.sin(r)
    cy, sy = math.cos(y), math.sin(y)
    return {
        "i": cy * sp * cr - sy * cp * sr,
        "j": cy * cp * sr + sy * sp * cr,
        "k": sy * cp * cr + cy * sp * sr,
        "r": cy * cp * cr - sy * sp * sr,
    }


def fnv1a64(s: str) -> str:
    h = 0xcbf29ce484222325
    for b in s.encode("utf-8"):
        h = ((h ^ b) * 0x100000001b3) & 0xffffffffffffffff
    return str(h)


def stable_u64(label: str) -> str:
    h = hashlib.sha256(label.encode("utf-8")).digest()
    val = int.from_bytes(h[:8], "little")
    if val == 0:
        val = 1
    return str(val)


def collect_spawnables(node, prefix=""):
    out = []
    name = node.get("name", "")
    full = f"{prefix} / {name}" if prefix else name
    if "spawnable" in node and isinstance(node["spawnable"], dict):
        out.append((full, node["spawnable"]))
    for ch in node.get("childs", []):
        out.extend(collect_spawnables(ch, full))
    return out


def main():
    wb = json.load(open(WB_JSON, encoding="utf-8"))
    items = collect_spawnables(wb)
    print(f"Collected {len(items)} spawnables from FashionHouse_v1.json")

    brew_sec = json.load(open(BREW_SECTOR, encoding="utf-8"))
    brew_blk = json.load(open(BREW_BLOCK, encoding="utf-8"))
    brew_dev = json.load(open(BREW_DEVICES, encoding="utf-8"))

    # Extract clean template nodes from BREW
    rc_tpl = brew_sec["Data"]["RootChunk"]
    coll_tpl = next(n for n in rc_tpl["nodes"] if n["Data"]["$type"] == "worldCollisionNode")
    mesh_tpl = next(n for n in rc_tpl["nodes"] if n["Data"]["$type"] == "worldMeshNode")
    dev_tpl = next(n for n in rc_tpl["nodes"] if n["Data"]["$type"] == "worldDeviceNode")
    light_tpl = next(n for n in rc_tpl["nodes"] if n["Data"]["$type"] == "worldStaticLightNode")
    nd_tpl = rc_tpl["nodeData"]["Data"][0]

    out_nodes = []
    out_nd = []
    out_node_refs = []
    out_devices = []
    next_buf_id = 1

    def add_box_collider(label, pos, half_size, yaw=0.0):
        nonlocal next_buf_id
        n = copy.deepcopy(coll_tpl)
        n["Data"]["debugName"]["$value"] = label
        n["Data"]["compiledData"]["BufferId"] = str(next_buf_id)
        next_buf_id += 1
        actor = n["Data"]["compiledData"]["Data"]["Actors"][0]
        actor["Position"] = {
            "$type": "WorldPosition",
            "x": {"$type": "FixedPoint", "Bits": int(round(pos[0] * 131072.0))},
            "y": {"$type": "FixedPoint", "Bits": int(round(pos[1] * 131072.0))},
            "z": {"$type": "FixedPoint", "Bits": int(round(pos[2] * 131072.0))},
        }
        actor["Orientation"] = {"$type": "Quaternion", "i": 0, "j": 0, "k": math.sin(math.radians(yaw) / 2), "r": math.cos(math.radians(yaw) / 2)}
        shape = actor["Shapes"][0]
        shape["Size"] = {"$type": "Vector3", "X": half_size[0], "Y": half_size[1], "Z": half_size[2]}
        shape["Rotation"] = {"$type": "Quaternion", "i": 0, "j": 0, "k": 0, "r": 1}
        ext = max(half_size[0], half_size[1], half_size[2]) + 1.0
        n["Data"]["extents"] = {"$type": "Vector4", "W": 0, "X": ext, "Y": ext, "Z": ext}
        add_entry(n, pos, {"i": 0.0, "j": 0.0, "k": 0.0, "r": 1.0}, (1.0, 1.0, 1.0), 100.0, 85.0, label)

    def add_entry(node_obj, pos, quat, scale, stream_dist=100.0, sec_dist=85.0, label="", fixed_hash=None, is_device=False):
        idx = len(out_nodes)
        n = copy.deepcopy(node_obj)
        n["HandleId"] = str(idx)
        out_nodes.append(n)

        nd = copy.deepcopy(nd_tpl)
        nd["nodeIdx"] = str(idx)
        nd["globalNodeId"]["hash"] = fixed_hash if fixed_hash else stable_u64(f"fh:{idx}:{label}")
        nd["nodeFlags"] = "FLAG_AllowForceStreamIn, FLAG_Building" if is_device else "FLAG_Building"
        nd["scale"] = {"$type": "Vector3", "X": scale[0], "Y": scale[1], "Z": scale[2]}
        nd["streamingDistance"] = stream_dist
        nd["secondaryRefPointDistance"] = sec_dist
        ref_pt = {"$type": "Vector3", "X": pos[0], "Y": pos[1], "Z": pos[2]}
        nd["streamingRefPoint"] = copy.deepcopy(ref_pt)
        nd["secondaryRefPointPosition"] = copy.deepcopy(ref_pt)
        nd["preboostStreamingRefPoint"] = copy.deepcopy(ref_pt)
        nd["transform"] = {
            "$type": "Transform",
            "orientation": {"$type": "Quaternion", **quat},
            "position": {"$type": "Vector4", "W": 0, "X": pos[0], "Y": pos[1], "Z": pos[2]},
        }
        out_nd.append(nd)

    # 0. Solid collision boxes: centre, half size, turn in degrees (layout 0.8.5)
    add_box_collider("01_Collisions / FH_Floor_S", (-2331.07, 13.57, 12.59), (6.35, 3.25, 0.25))
    add_box_collider("01_Collisions / FH_Ceiling_S", (-2331.07, 13.57, 17.09), (6.35, 3.25, 0.25))
    add_box_collider("01_Collisions / FH_Floor_M", (-2329.47, 21.36, 12.59), (7.95, 4.54, 0.25))
    add_box_collider("01_Collisions / FH_Ceiling_M", (-2329.47, 21.36, 17.09), (7.95, 4.54, 0.25))
    add_box_collider("01_Collisions / FH_Floor_N", (-2329.42, 30.55, 12.602), (7.9, 4.65, 0.25))
    add_box_collider("01_Collisions / FH_Ceiling_N", (-2329.42, 30.55, 17.09), (7.9, 4.65, 0.25))
    add_box_collider("01_Collisions / FH_Wall_South", (-2331.07, 10.62, 14.84), (6.35, 0.2, 2.2))
    add_box_collider("01_Collisions / FH_Wall_Notch_West", (-2324.72, 13.62, 14.84), (0.2, 3.2, 2.2))
    add_box_collider("01_Collisions / FH_Wall_Notch_North", (-2323.22, 16.62, 14.84), (1.7, 0.2, 2.2))
    add_box_collider("01_Collisions / FH_Wall_Back", (-2321.72, 24.32, 14.84), (0.2, 7.9, 2.2))
    add_box_collider("01_Collisions / FH_Wall_Mid_W", (-2335.12, 25.9, 14.84), (1.8, 0.14, 2.2))
    add_box_collider("01_Collisions / FH_Wall_Mid_E", (-2325.22, 25.9, 14.84), (3.3, 0.14, 2.2))
    add_box_collider("01_Collisions / FH_Wall_Fit_West", (-2337.12, 29.02, 14.84), (0.2, 2.98, 2.2))
    add_box_collider("01_Collisions / FH_Wall_Fit_NE", (-2323.22, 32.02, 14.84), (1.7, 0.2, 2.2))
    add_box_collider("01_Collisions / FH_Wall_Bay_N", (-2330.92, 35.02, 14.84), (3.18, 0.2, 2.2))
    add_box_collider("01_Collisions / FH_Wall_Front_South", (-2336.46, 12.41, 14.84), (0.1, 1.59, 2.2))
    add_box_collider("01_Collisions / FH_Wall_Bay_NW", (-2335.561, 33.461, 14.84), (2.2, 0.2, 2.2), 45.0)
    add_box_collider("01_Collisions / FH_Wall_Bay_NE", (-2326.279, 33.461, 14.84), (2.2, 0.2, 2.2), -45.0)
    add_box_collider("01_Collisions / FH_Stage", (-2330.92, 32.6, 12.95), (1.5, 1.5, 0.11))
    add_box_collider("01_Collisions / FH_Desk", (-2327.475, 14.3, 13.24), (0.525, 1.6, 0.4))
    add_box_collider("01_Collisions / FH_Desk_Return", (-2326.525, 13.025, 13.14), (0.425, 0.325, 0.3))
    add_box_collider("01_Collisions / FH_Desk_Chair", (-2325.55, 14.75, 13.17), (0.28, 0.28, 0.33), 70.0)
    add_box_collider("01_Collisions / FH_Desk_Chair_Back", (-2325.240, 14.637, 13.55), (0.28, 0.06, 0.5), 70.0)
    add_box_collider("01_Collisions / FH_Rail_1", (-2327.7, 25.36, 13.79), (0.69, 0.3, 0.95))
    add_box_collider("01_Collisions / FH_Rail_2", (-2325.2, 25.36, 13.79), (0.69, 0.3, 0.95))
    add_box_collider("01_Collisions / FH_Coffee_Counter", (-2322.14, 24.75, 13.34), (0.22, 0.75, 0.5))
    add_box_collider("01_Collisions / FH_Rail_3", (-2326.6, 26.44, 13.8), (0.69, 0.3, 0.95))
    add_box_collider("01_Collisions / FH_Cabinet_1", (-2333.84, 11.21, 14.14), (0.68, 0.39, 1.3))
    add_box_collider("01_Collisions / FH_Cabinet_2", (-2330.64, 11.21, 14.14), (0.68, 0.39, 1.3))
    add_box_collider("01_Collisions / FH_Cabinet_3", (-2327.44, 11.21, 14.14), (0.68, 0.39, 1.3))
    # The radio stands on this cabinet's top shelf (z 14.92). Up there only the back is solid: a box around the radio hides it from the game's "what is V looking at" test
    add_box_collider("01_Collisions / FH_Cabinet_West", (-2336.36, 28.925, 13.87), (0.56, 1.575, 1.03))
    add_box_collider("01_Collisions / FH_Cabinet_West_Top", (-2336.66, 28.925, 15.17), (0.26, 1.575, 0.27))
    add_box_collider("01_Collisions / FH_Cabinet_East", (-2322.33, 27.385, 14.14), (0.41, 0.69, 1.3))
    add_box_collider("01_Collisions / FH_Window_Infill", (-2336.26, 25.62, 14.84), (0.05, 0.16, 2.0))
    add_box_collider("01_Collisions / FH_Bath_West", (-2324.81, 30.32, 14.84), (0.11, 1.5, 2.0))
    add_box_collider("01_Collisions / FH_Bath_South_W", (-2324.545, 28.93, 14.84), (0.375, 0.2, 2.0))
    add_box_collider("01_Collisions / FH_Bath_South_E", (-2322.295, 28.93, 14.84), (0.375, 0.2, 2.0))
    add_box_collider("01_Collisions / FH_Bath_Basin", (-2322.23, 29.85, 13.28), (0.29, 0.65, 0.44))
    add_box_collider("01_Collisions / FH_Bath_Glass", (-2323.45, 31.125, 13.89), (0.03, 0.675, 1.05))
    add_box_collider("01_Collisions / FH_Sofa", (-2330.92, 28.025, 13.09), (1.76, 0.425, 0.25))
    add_box_collider("01_Collisions / FH_Table", (-2330.92, 29.65, 13.05), (0.68, 0.68, 0.21))
    add_box_collider("01_Collisions / FH_Sofa_Back_1", (-2322.385, 18.6, 13.09), (0.465, 0.93, 0.25))
    add_box_collider("01_Collisions / FH_Sofa_Back_2", (-2322.385, 21.75, 13.09), (0.465, 0.93, 0.25))
    add_box_collider("01_Collisions / FH_Window_Display", (-2335.26, 21.025, 13.12), (1.04, 4.735, 0.29))   # top z 13.41, 1 cm under the display floor the models stand on
    add_box_collider("01_Collisions / FH_Console_1", (-2333.75, 18.6, 13.34), (0.23, 0.23, 0.5))
    add_box_collider("01_Collisions / FH_Console_2", (-2333.75, 20.4, 13.34), (0.23, 0.23, 0.5))
    add_box_collider("01_Collisions / FH_Console_3", (-2333.75, 22.2, 13.34), (0.23, 0.23, 0.5))
    add_box_collider("01_Collisions / FH_Console_4", (-2333.75, 24.0, 13.34), (0.23, 0.23, 0.5))

    # Furniture whose collision follows the layout by itself: model name -> boxes (min, max) in the model's own space, in metres
    screen = [((-0.865, -0.04, 0.0), (0.0, 0.04, 2.25))]
    def sofa(w, a):   # w: half width, a: where the arms begin. The seat has its own box above
        return [((-a, -0.26, 0.5), (a, -0.13, 0.95)), ((-w, -0.19, 0.5), (-a, 0.36, 0.7)), ((a, -0.19, 0.5), (w, 0.36, 0.7))]
    solid = {
        "rich_asian_screen_01_a": screen, "rich_asian_screen_01_b": screen,
        "rich_vase_large_a": [((-0.125, -0.125, 0.0), (0.125, 0.125, 0.7))],
        "rich_vase_large_d": [((-0.195, -0.195, 0.0), (0.195, 0.195, 0.457))],
        "arasaka_vase_glow_01_a": [((-0.135, -0.135, 0.0), (0.135, 0.135, 0.6))],
        "rich_asian_side_table_a": [((-0.9, -0.314, 0.0), (0.9, 0.324, 0.807))],
        "neokitsch_sofa_a": sofa(1.77, 1.53), "neokitsch_sofa_b": sofa(0.94, 0.70),
    }
    for full_name, sp in items:
        boxes = solid.get(sp.get("spawnData", "").split("\\")[-1].replace(".mesh", ""))
        if not boxes:
            continue
        p, s, yaw = sp["position"], sp["scale"], float(sp["rotation"]["yaw"])
        c, d = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
        for k, (lo, hi) in enumerate(boxes):
            m = [(lo[i] + hi[i]) / 2 * s["xyz"[i]] for i in range(3)]
            h = tuple((hi[i] - lo[i]) / 2 * s["xyz"[i]] for i in range(3))
            add_box_collider(f"01_Collisions / {full_name.split(' / ')[-1]}_{k + 1}", (p["x"] + m[0] * c - m[1] * d, p["y"] + m[0] * d + m[1] * c, p["z"] + m[2]), h, yaw)

    for full_name, sp in items:
        dtype = sp.get("dataType", "")
        p = sp.get("position", {})
        r = sp.get("rotation", {})
        s = sp.get("scale", {"x": 1.0, "y": 1.0, "z": 1.0})
        pos = (float(p.get("x", 0)), float(p.get("y", 0)), float(p.get("z", 0)))
        quat = euler_deg_to_quat(float(r.get("roll", 0)), float(r.get("pitch", 0)), float(r.get("yaw", 0)))
        scale = (float(s.get("x", 1)), float(s.get("y", 1)), float(s.get("z", 1)))
        res_path = sp.get("spawnData", "")
        app = sp.get("app", "default") or "default"

        if dtype == "Static Mesh" and res_path:
            n = copy.deepcopy(mesh_tpl)
            n["Data"]["debugName"]["$value"] = full_name
            n["Data"]["mesh"]["DepotPath"]["$value"] = res_path
            n["Data"]["meshAppearance"]["$value"] = app
            nref = sp.get("nodeRef", "")
            if sp.get("castShadows") == 0:
                for k in ("castShadows", "castLocalShadows", "castRayTracedGlobalShadows", "castRayTracedLocalShadows"):
                    n["Data"][k] = "Never"
            if nref:
                out_node_refs.append({"$type": "NodeRef", "$storage": "string", "$value": nref})
            add_entry(n, pos, quat, scale, 120.0, 100.0, full_name, fixed_hash=fnv1a64(nref) if nref else None)
        elif dtype == "Entity Template" and res_path:
            # Plain entity with a node ref, the way other mods place the mirror device for Native Interactions Framework
            n = copy.deepcopy(dev_tpl)
            n["Data"]["$type"] = "worldEntityNode"
            for k in ("alphaHackStreamingDistanceOverride", "deviceClassName", "deviceConnections"):
                n["Data"].pop(k, None)
            n["Data"]["debugName"]["$value"] = full_name
            n["Data"]["entityTemplate"]["DepotPath"]["$value"] = res_path
            n["Data"]["appearanceName"]["$value"] = app
            nref = sp["nodeRef"]
            out_node_refs.append({"$type": "NodeRef", "$storage": "string", "$value": nref})
            add_entry(n, pos, quat, (1.0, 1.0, 1.0), 100.0, 85.0, full_name, fixed_hash=fnv1a64(nref), is_device=True)
        elif dtype == "Device" and res_path:
            n = copy.deepcopy(dev_tpl)
            n["Data"]["debugName"]["$value"] = full_name
            n["Data"]["entityTemplate"]["DepotPath"]["$value"] = res_path
            n["Data"]["appearanceName"]["$value"] = app
            n["Data"]["deviceClassName"]["$value"] = "None"
            nref = sp.get("nodeRef", "") or "$/fashion_house/entrance_door"
            nhash = fnv1a64(nref)
            out_node_refs.append({"$type": "NodeRef", "$storage": "string", "$value": nref})
            out_devices.append({
                "$type": "gameDeviceResourceData_Cls1",
                "children": [],
                "className": {"$type": "CName", "$storage": "string", "$value": sp.get("deviceClassName", "DoorControllerPS") or "DoorControllerPS"},
                "hash": nhash,
                "nodePosition": {"$type": "Vector3", "X": pos[0], "Y": pos[1], "Z": pos[2]},
                "parents": [],
            })
            add_entry(n, pos, quat, (1.0, 1.0, 1.0), 100.0, 85.0, full_name, fixed_hash=nhash, is_device=True)

    # Room lights: each one sits under a lamp you can see (layout 0.8.5)
    studio_lights = [
        ("FH_Light_Show_A1", (-2331.2, 13.4, 16.5), 900.0, 8.0),
        ("FH_Light_Show_A2", (-2331.2, 18.5, 16.5), 900.0, 8.0),
        ("FH_Light_Show_A3", (-2331.2, 23.1, 16.5), 800.0, 8.0),
        ("FH_Light_Show_B2", (-2325.4, 18.5, 16.5), 900.0, 8.0),
        ("FH_Light_Show_B3", (-2325.4, 23.1, 16.5), 900.0, 8.0),
        ("FH_Light_Desk_Lamp_1", (-2327.45, 13.6, 15.68), 250.0, 5.0),
        ("FH_Light_Desk_Lamp_2", (-2327.45, 15.0, 15.68), 250.0, 5.0),
        ("FH_Light_Strip_S1", (-2332.24, 11.15, 14.8), 120.0, 3.0),
        ("FH_Light_Strip_S2", (-2329.04, 11.15, 14.8), 120.0, 3.0),
        ("FH_Light_Strip_N1", (-2326.7, 25.43, 14.8), 120.0, 3.0),
        ("FH_Light_Strip_N2", (-2323.7, 25.43, 14.8), 120.0, 3.0),
        ("FH_Light_Fit_1", (-2334.9, 28.8, 16.5), 700.0, 7.0),
        ("FH_Light_Fit_2", (-2330.92, 28.8, 16.5), 800.0, 8.0),
        ("FH_Light_Fit_3", (-2324.2, 27.4, 16.5), 600.0, 6.0),
        ("FH_Light_Bath", (-2323.32, 30.465, 15.35), 450.0, 4.0),
        ("FH_Light_Basin", (-2322.35, 29.85, 15.0), 120.0, 2.5),
        ("FH_Light_Stage", (-2330.92, 32.2, 16.4), 1100.0, 8.0),
        ("FH_Light_Mirror", (-2335.80, 32.23, 15.05), 150.0, 3.0),   # in front of the lamp over the changing mirror
        ("FH_Light_Window_1", (-2336.0, 17.7, 15.72), 150.0, 4.0),
        ("FH_Light_Window_2", (-2336.0, 19.5, 15.72), 150.0, 4.0),
        ("FH_Light_Window_3", (-2336.0, 21.3, 15.72), 150.0, 4.0),
        ("FH_Light_Window_4", (-2336.0, 23.1, 15.72), 150.0, 4.0),
        ("FH_Light_Window_5", (-2336.0, 24.9, 15.72), 150.0, 4.0),
    ]
    for lname, lpos, lintensity, lradius in studio_lights:
        n = copy.deepcopy(light_tpl)
        n["Data"]["debugName"]["$value"] = lname
        n["Data"]["color"] = {"$type": "Color", "Alpha": 255, "Red": 255, "Green": 240, "Blue": 215}
        n["Data"]["intensity"] = lintensity
        n["Data"]["radius"] = lradius
        n["Data"]["autoHideDistance"] = 50
        add_entry(n, lpos, {"i": 0.0, "j": 0.0, "k": 0.0, "r": 1.0}, (1.0, 1.0, 1.0), 80.0, 65.0, lname)

    # Assemble studio.streamingsector.json
    sec_out = copy.deepcopy(brew_sec)
    sec_rc = sec_out["Data"]["RootChunk"]
    sec_rc["nodes"] = out_nodes
    sec_rc["nodeData"]["Data"] = out_nd
    sec_rc["nodeRefs"] = out_node_refs
    sec_rc["persistentNodes"] = copy.deepcopy(out_nd)
    sec_rc["persistentNodeIndex"] = 0
    sec_rc["variantIndices"] = [0]
    sec_rc["variantNodes"] = []

    # Assemble custom_devices.devices.json
    dev_out = copy.deepcopy(brew_dev)
    dev_out["Data"]["RootChunk"]["data"]["Data"]["unk1"] = out_devices

    # Assemble all.streamingblock.json
    blk_out = copy.deepcopy(brew_blk)
    desc = copy.deepcopy(blk_out["Data"]["RootChunk"]["descriptors"][0])
    desc["data"]["DepotPath"]["$value"] = r"fashion_house\sectors\studio.streamingsector"
    desc["streamingBox"]["Min"] = {
        "$type": "Vector4", "W": 3.40282347E+38,
        "X": -2580.0, "Y": -230.0, "Z": -200.0,
    }
    desc["streamingBox"]["Max"] = {
        "$type": "Vector4", "W": -3.40282347E+38,
        "X": -2080.0, "Y": 270.0, "Z": 220.0,
    }
    blk_out["Data"]["RootChunk"]["descriptors"] = [desc]

    # Write staged JSONs
    if os.path.isdir(STAGE_DIR):
        shutil.rmtree(STAGE_DIR)
    sec_dir = os.path.join(STAGE_DIR, "fashion_house", "sectors")
    os.makedirs(sec_dir, exist_ok=True)
    os.makedirs(OUT_ARCHIVE_DIR, exist_ok=True)

    sec_json_path = os.path.join(sec_dir, "studio.streamingsector.json")
    blk_json_path = os.path.join(STAGE_DIR, "fashion_house", "all.streamingblock.json")
    dev_json_path = os.path.join(STAGE_DIR, "fashion_house", "custom_devices.devices.json")
    json.dump(sec_out, open(sec_json_path, "w", encoding="utf-8"))
    json.dump(blk_out, open(blk_json_path, "w", encoding="utf-8"))
    json.dump(dev_out, open(dev_json_path, "w", encoding="utf-8"))
    print(f"Wrote {len(out_nodes)} nodes, {len(out_devices)} devices to {STAGE_DIR}")


if __name__ == "__main__":
    main()
