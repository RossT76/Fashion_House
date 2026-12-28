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
    # Cyberpunk / World Builder Euler (roll=X, pitch=Y, yaw=Z) intrinsic ZYX
    r = math.radians(roll_deg) * 0.5
    p = math.radians(pitch_deg) * 0.5
    y = math.radians(yaw_deg) * 0.5
    cr, sr = math.cos(r), math.sin(r)
    cp, sp = math.cos(p), math.sin(p)
    cy, sy = math.cos(y), math.sin(y)
    qw = cr * cp * cy + sr * sp * sy
    qx = sr * cp * cy - cr * sp * sy
    qy = cr * sp * cy + sr * cp * sy
    qz = cr * cp * sy - sr * sp * cy
    return {"i": qx, "j": qy, "k": qz, "r": qw}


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

    def add_box_collider(label, pos, half_size):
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
        actor["Orientation"] = {"$type": "Quaternion", "i": 0, "j": 0, "k": 0, "r": 1}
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

    # 0. Solid studio collision boxes (floor, fitting podium, walls, ceiling)
    add_box_collider("01_Collisions / FH_Floor",      (-2330.11, 18.32, 12.59), (7.31, 8.0, 0.25))
    add_box_collider("01_Collisions / FH_Stage",      (-2326.50, 18.30, 12.95), (1.5, 1.5, 0.11))
    add_box_collider("01_Collisions / FH_Wall_North", (-2330.11, 26.02, 14.84), (7.31, 0.2, 2.2))
    add_box_collider("01_Collisions / FH_Wall_South", (-2330.11, 10.62, 14.84), (7.31, 0.2, 2.2))
    add_box_collider("01_Collisions / FH_Wall_East",  (-2322.8, 18.32, 14.84), (0.2, 8.0, 2.2))
    add_box_collider("01_Collisions / FH_Ceiling",    (-2330.11, 18.32, 17.09), (7.31, 8.0, 0.25))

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
            add_entry(n, pos, quat, scale, 120.0, 100.0, full_name)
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

    # Add 7 bright warm studio interior lights (fitting stage, reception desk, lounge, and 4 display consoles)
    studio_lights = [
        ("FH_Light_Stage_Center", (-2326.5, 18.3, 16.0), 1200.0, 14.0),
        ("FH_Light_Stage_Left",   (-2326.5, 14.5, 16.0), 1000.0, 12.0),
        ("FH_Light_Stage_Right",  (-2326.5, 22.0, 16.0), 1000.0, 12.0),
        ("FH_Light_Reception",    (-2331.2, 13.8, 16.0), 1000.0, 12.0),
        ("FH_Light_Lounge",       (-2329.0, 23.5, 16.0),  900.0, 12.0),
        ("FH_Light_Consoles_A",   (-2332.5, 19.5, 15.9),  900.0, 10.0),
        ("FH_Light_Consoles_B",   (-2332.5, 23.1, 15.9),  900.0, 10.0),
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
