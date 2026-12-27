"""Turns Microsoft Rocketbox avatars and motion clips into the game's people.

Everyone gets the same skeleton, in metres, with Godot's humanoid bone names, so any clip
works on anybody. Run with Blender 5:

  blender -b --factory-startup -P tools/people.py -- person <avatar folder> <out.glb>
  blender -b --factory-startup -P tools/people.py -- motion <f|m> <avatar folder> <anim folder> <UAL1.glb> <out.glb>
"""
import json
import os
import sys
from collections import defaultdict

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

FPS = 30
# game bone: (game parent, Rocketbox bone, Quaternius bone)
BONES = {
    "Hips": (None, "Pelvis", "pelvis"),
    "Spine": ("Hips", "Spine", "spine_01"),
    "Chest": ("Spine", "Spine1", "spine_02"),
    "UpperChest": ("Chest", "Spine2", "spine_03"),
    "Neck": ("UpperChest", "Neck", "neck_01"),
    "Head": ("Neck", "Head", "Head"),
}
for side, letter, tail in (("Left", "L", "l"), ("Right", "R", "r")):
    BONES[side + "Shoulder"] = ("UpperChest", letter + " Clavicle", "clavicle_" + tail)
    BONES[side + "UpperArm"] = (side + "Shoulder", letter + " UpperArm", "upperarm_" + tail)
    BONES[side + "LowerArm"] = (side + "UpperArm", letter + " Forearm", "lowerarm_" + tail)
    BONES[side + "Hand"] = (side + "LowerArm", letter + " Hand", "hand_" + tail)
    BONES[side + "UpperLeg"] = ("Hips", letter + " Thigh", "thigh_" + tail)
    BONES[side + "LowerLeg"] = (side + "UpperLeg", letter + " Calf", "calf_" + tail)
    BONES[side + "Foot"] = (side + "LowerLeg", letter + " Foot", "foot_" + tail)
    BONES[side + "Toes"] = (side + "Foot", letter + " Toe0", "ball_" + tail)
    for i, (finger, theirs) in enumerate(
        (("Thumb", "thumb"), ("Index", "index"), ("Middle", "middle"), ("Ring", "ring"), ("Little", "pinky"))
    ):
        parent = side + "Hand"
        names = ("Metacarpal", "Proximal", "Distal") if finger == "Thumb" else ("Proximal", "Intermediate", "Distal")
        for j, part in enumerate(names):
            name = side + finger + part
            BONES[name] = (parent, "%s Finger%d%s" % (letter, i, j or ""), "%s_%02d_%s" % (theirs, j + 1, tail))
            parent = name
# The limb points at this bone: used to bring a T-pose and an A-pose together.
AIMS = {}
for bone, (parent, _, _) in BONES.items():
    if parent and any(k in parent for k in ("Arm", "Leg", "Foot", "Thumb", "Index", "Middle", "Ring", "Little")):
        AIMS[parent] = bone
for side in ("Left", "Right"):
    AIMS[side + "Hand"] = side + "MiddleProximal"

# clip: (file or Quaternius action, first second, last second, loops)
ROCKETBOX = {
    "idle": ("idle_breathe_01__static", True),
    "look": ("idle_neutral_02__static", True),
    "angry": ("idle_angry_01__static", True),
    "walk": ("walk_neutral__xy", True),
    "run": ("run_neutral__xy", True),
    "sprint": ("run_fast_01__xy", True),
    "crouch": ("crouch_idle__static", True),
}
QUATERNIUS = {
    "punch": "Punch_Cross",
    "jab": "Punch_Jab",
    "slash": "Sword_Attack",
    "guard": "Sword_Idle",
    "hurt": "Hit_Chest",
    "die": "Death01",
    "roll": "Roll",
    "pick": "PickUp_Table",
    "use": "Interact",
    "kneel": "Fixing_Kneeling",
    "crouch_walk": "Crouch_Fwd_Loop",
}


def load(path):
    before = set(bpy.data.objects)
    actions = set(bpy.data.actions)
    if path.endswith(".glb"):
        bpy.ops.import_scene.gltf(filepath=os.path.abspath(path))
    else:
        bpy.ops.import_scene.fbx(filepath=os.path.abspath(path))
    new = [o for o in bpy.data.objects if o not in before]
    armature = next(o for o in new if o.type == "ARMATURE")
    return armature, [o for o in new if o.type == "MESH"], [a for a in bpy.data.actions if a not in actions]


def straight(matrix):
    """Without scale."""
    place, turn, _ = matrix.decompose()
    return Matrix.Translation(place) @ turn.to_matrix().to_4x4()


def prefix(armature):
    """Rocketbox children use Bip02 and adults Bip01."""
    return next(b.name.split(" ")[0] for b in armature.data.bones if b.name.endswith(" Pelvis"))


def rests(armature, column):
    found = {}
    start = prefix(armature) + " " if column == 1 else ""
    for bone, names in BONES.items():
        name = start + names[column]
        if name in armature.data.bones:
            found[bone] = straight(armature.matrix_world @ armature.data.bones[name].matrix_local)
    return found


def build(rest):
    data = bpy.data.armatures.new("Skeleton")
    armature = bpy.data.objects.new("Skeleton", data)
    bpy.context.scene.collection.objects.link(armature)
    bpy.context.view_layer.objects.active = armature
    bpy.ops.object.mode_set(mode="EDIT")
    for bone, (parent, _, _) in BONES.items():
        if bone not in rest:
            continue
        made = data.edit_bones.new(bone)
        made.head, made.tail = (0, 0, 0), (0, 0.05, 0)
        made.matrix = rest[bone]
        made.parent = data.edit_bones.get(parent) if parent else None
    bpy.ops.object.mode_set(mode="OBJECT")
    return armature


def shrink(name, path, size, color):
    image = bpy.data.images.load(path)
    image.scale(size, size)
    image.name = name
    image.colorspace_settings.name = "sRGB" if color else "Non-Color"
    image.pack()
    return image


def paint(mesh, folder):
    for slot in mesh.material_slots:
        part = slot.material.name.split(".")[0].rsplit("_", 1)[-1]
        prefix = slot.material.name.split(".")[0]
        color_file = os.path.join(folder, prefix + "_color.tga")
        if not os.path.exists(color_file):
            print("NO TEXTURE", prefix)
            continue
        material = bpy.data.materials.new(part)
        material.use_nodes = True
        nodes, links = material.node_tree.nodes, material.node_tree.links
        surface = nodes["Principled BSDF"]
        surface.inputs["Roughness"].default_value = 0.6 if part == "head" else 0.8
        color = nodes.new("ShaderNodeTexImage")
        color.image = shrink(prefix + "_color", color_file, 1024, True)
        links.new(color.outputs["Color"], surface.inputs["Base Color"])
        if part == "opacity":
            links.new(color.outputs["Alpha"], surface.inputs["Alpha"])
        normal_file = os.path.join(folder, prefix + "_normal.tga")
        if os.path.exists(normal_file):
            normal = nodes.new("ShaderNodeTexImage")
            normal.image = shrink(prefix + "_normal", normal_file, 1024, False)
            relief = nodes.new("ShaderNodeNormalMap")
            links.new(normal.outputs["Color"], relief.inputs["Color"])
            links.new(relief.outputs["Normal"], surface.inputs["Normal"])
        slot.material = material


def read(path, size):
    image = bpy.data.images.load(path)
    image.scale(size, size)
    found = np.array(image.pixels[:], np.float32).reshape(size, size, 4)[..., :3]
    bpy.data.images.remove(image)
    return found


# Avatars with fair hair, which would pass for skin.
FAIR = ("Business_Female_02", "Female_Child_01")


def masks(folder, name, out):
    """Where the skin (red), hair (green) and upper clothes (blue) are, to recolour them.

    Also writes the average of each one, in linear light. All avatars share the same layout:
    torso in the middle, sleeves at the sides; short sleeves leave the arms bare.
    """
    size = 512
    across, up = np.meshgrid((np.arange(size) + 0.5) / size, (np.arange(size) + 0.5) / size)
    down = 1.0 - up
    files = {f.split("_")[-2]: os.path.join(folder, f) for f in os.listdir(folder) if f.endswith("_color.tga")}
    facts = {}
    for part in ("body", "head"):
        color = read(files[part], size)
        red, green, blue = color[..., 0], color[..., 1], color[..., 2]
        light = color @ np.array([0.2126, 0.7152, 0.0722], np.float32)
        painted = light > 0.015
        skin = (red > 0.42) & (red - blue > 0.13) & (red > green) & (green > 0.42 * red) & painted
        made = np.zeros((size, size, 3), np.float32)
        if part == "head" and name in FAIR:
            skin &= green < 0.78 * red
        if part == "head":
            eyes = ((across < 0.13) & (down > 0.66)) | ((across < 0.37) & (down > 0.82))
            made[..., 0] = skin & ~eyes
            made[..., 1] = ~skin & ~eyes & painted & (light < (0.8 if name in FAIR else 0.36))
        else:
            torso = (abs(across - 0.5) < 0.18) & (down < (0.76 if "Female_Adult_08" in name else 0.84))
            sleeves = (abs(across - 0.5) > 0.18) & (down > 0.43) & (down < 0.86) & ("Female_Adult_08" not in name)
            arms = abs(across - 0.5) > 0.18
            made[..., 0] = skin & arms
            made[..., 2] = (torso | (sleeves & ~skin)) & painted
        linear = np.where(color <= 0.04045, color / 12.92, ((color + 0.055) / 1.055) ** 2.4)
        for i, key in enumerate(("skin", "hair", "clothes")):
            if made[..., i].sum() > 400 and not (key == "skin" and part == "body"):
                facts[key] = [round(float(v), 4) for v in linear[made[..., i] > 0.5].mean(axis=0)]
        for _ in range(3):
            made = (made + np.roll(made, 1, 0) + np.roll(made, -1, 0) + np.roll(made, 1, 1) + np.roll(made, -1, 1)) / 5.0
        image = bpy.data.images.new("mask", size, size)
        image.colorspace_settings.name = "Non-Color"
        image.pixels = np.dstack([made, np.ones((size, size), np.float32)]).ravel()
        image.filepath_raw = os.path.abspath(out.replace(".glb", "_mask_%s.png" % part))
        image.file_format = "PNG"
        image.save()
    with open(out.replace(".glb", ".json"), "w") as file:
        json.dump(facts, file)


def person(folder, out):
    name = os.path.basename(folder.rstrip("/"))
    rest, skeleton, meshes = dressed(folder)
    export(out, [skeleton] + meshes, False)
    masks(folder, name, out)
    print("PERSON", name, "hips %.3f" % rest["Hips"].translation.z, "faces", sum(len(m.data.polygons) for m in meshes))


def dressed(folder, skeleton=None):
    """Loads an avatar over the common skeleton."""
    name = os.path.basename(folder.rstrip("/"))
    source, meshes, _ = load(os.path.join(folder, name + ".fbx"))
    rest = rests(source, 1)
    kept = {prefix(source) + " " + names[1]: bone for bone, names in BONES.items()}
    skeleton = skeleton or build(rest)
    for mesh in meshes:
        owner = {}
        for group in mesh.vertex_groups:
            bone = source.data.bones.get(group.name)
            while bone and bone.name not in kept:
                bone = bone.parent
            owner[group.index] = kept[bone.name] if bone else "Hips"
        weights = defaultdict(float)
        for vertex in mesh.data.vertices:
            for part in vertex.groups:
                weights[(owner[part.group], vertex.index)] += part.weight
        mesh.vertex_groups.clear()
        for (bone, index), weight in weights.items():
            group = mesh.vertex_groups.get(bone) or mesh.vertex_groups.new(name=bone)
            group.add([index], weight, "REPLACE")
        world = mesh.matrix_world.copy()
        mesh.parent = None
        mesh.data.transform(world)
        mesh.matrix_world = Matrix.Identity(4)
        mesh.modifiers.clear()
        if mesh.data.shape_keys:
            mesh.shape_key_clear()
        mesh.modifiers.new("Skeleton", "ARMATURE").object = skeleton
        mesh.parent = skeleton
        mesh.name = "Body"
        paint(mesh, folder)
    return rest, skeleton, meshes


WAIST = 1.03


def keep_faces(mesh, wanted):
    """Removes the faces for which `wanted(centre, across, down)` is false."""
    import bmesh
    made = bmesh.new()
    made.from_mesh(mesh.data)
    chart = made.loops.layers.uv.active
    gone = []
    for face in made.faces:
        spots = [loop[chart].uv for loop in face.loops]
        across = sum(s.x for s in spots) / len(spots)
        down = 1.0 - sum(s.y for s in spots) / len(spots)
        if not wanted(face.calc_center_median(), across, down):
            gone.append(face)
    bmesh.ops.delete(made, geom=gone, context="FACES")
    made.to_mesh(mesh.data)
    made.free()


def swell(mesh, amounts):
    """Grows the muscles moved by each bone, in metres."""
    names = {group.index: group.name for group in mesh.vertex_groups}
    normals = [vertex.normal.copy() for vertex in mesh.data.vertices]
    for vertex, normal in zip(mesh.data.vertices, normals):
        grown = sum(amounts.get(names[g.group], 0.0) * g.weight for g in vertex.groups)
        vertex.co += normal * grown


def pixels(image):
    return np.array(image.pixels[:], np.float32).reshape(image.size[1], image.size[0], 4)


def soften(mask, times):
    for _ in range(times):
        mask = (mask + np.roll(mask, 1, 0) + np.roll(mask, -1, 0) + np.roll(mask, 1, 1) + np.roll(mask, -1, 1)) / 5.0
    return mask


def shave(head, relief, bearded, bearded_relief):
    """Paints a bald head and a thick red beard. Both faces share the same chart."""
    color, other = pixels(head), pixels(bearded)
    size = color.shape[0]
    across, up = np.meshgrid((np.arange(size) + 0.5) / size, (np.arange(size) + 0.5) / size)
    down = 1.0 - up
    luma = np.array([0.2126, 0.7152, 0.0722], np.float32)
    light, other_light = color[..., :3] @ luma, other[..., :3] @ luma

    def oval(x, y, wide, tall):
        return ((across - x) / wide) ** 2 + ((down - y) / tall) ** 2 < 1.0

    # The forehead gives the tone of the scalp.
    front = color[(abs(across - 0.5) < 0.06) & (abs(down - 0.18) < 0.02)][:, :3].mean(axis=0)
    ears = oval(0.245, 0.355, 0.05, 0.065) | oval(0.757, 0.355, 0.05, 0.065)
    features = oval(0.5, 0.27, 0.15, 0.075) | (abs(across - 0.5) < 0.12) & (down > 0.27) | (down > 0.47)
    hair = (light < front @ luma * 0.86) & (light > 0.015) & ~ears & ~features
    hair = np.clip(soften(hair.astype(np.float32), 60) * 6.0, 0, 1) * ~ears * ~features
    hair = np.clip(soften(np.maximum(hair, (down < 0.12) & (light > 0.015)), 10), 0, 1)[..., None]
    random = np.random.default_rng(7)
    grain = random.normal(0, 0.012, (size, size, 1)).astype(np.float32)
    blotches = soften(random.normal(0, 1.0, (size, size)).astype(np.float32), 200)
    blotches = (blotches / blotches.std() * 0.012)[..., None]
    # A shaved scalp keeps a faint shadow of the root of the hair.
    color[..., :3] = color[..., :3] * (1 - hair) + (front * np.array([0.97, 0.955, 0.965]) + grain + blotches) * hair
    warmth = (other[..., 0] - other[..., 2]) / np.maximum(other[..., 0], 0.05)
    lips = oval(0.5, 0.412, 0.062, 0.014)
    place = (abs(across - 0.5) < 0.235) & (down > 0.355) & (down < 0.6) & ~lips & ~oval(0.5, 0.33, 0.06, 0.05)
    strand = (warmth < 0.36) & (other_light > 0.06) & place
    beard = np.clip(soften(strand.astype(np.float32), 14) * 1.7 - 0.2, 0, 1)
    beard = (beard * soften(1.0 - lips.astype(np.float32), 3))[..., None]
    shade = np.clip(other_light / float(other_light[strand].mean()), 0.35, 1.7)[..., None]
    color[..., :3] = color[..., :3] * (1 - beard) + np.array([0.50, 0.235, 0.115], np.float32) * shade * beard
    brows = soften(((light < front @ luma * 0.72) & (abs(across - 0.5) < 0.14) & (down > 0.225) & (down < 0.265)).astype(np.float32), 2)[..., None]
    color[..., :3] = color[..., :3] * (1 - brows) + np.array([0.42, 0.22, 0.12]) * (0.55 + light[..., None]) * brows
    head.pixels = np.clip(color, 0, 1).ravel()
    head.pack()
    bumps, other_bumps = pixels(relief), pixels(bearded_relief)
    bumps[..., :3] = bumps[..., :3] * (1 - hair) + np.array([0.5, 0.5, 1.0]) * hair
    bumps[..., :3] = bumps[..., :3] * (1 - beard) + other_bumps[..., :3] * beard
    relief.pixels = bumps.ravel()
    relief.pack()


def images_of(meshes):
    return [n.image for m in meshes for s in m.material_slots for n in s.material.node_tree.nodes if n.type == "TEX_IMAGE" and n.image.name.endswith("_color")]


def ignacio(torso, legs, beard, out):
    """The leader does not exist as an avatar: strong torso, someone else's trousers and boots, bald and red bearded."""
    rest, skeleton, body = dressed(torso)
    _, _, trousers = dressed(legs, skeleton)
    for mesh in body:
        keep_faces(mesh, lambda at, across, down: (at.z > WAIST - 0.05 or abs(at.x) > 0.3) and not (at.z < 1.3 and down < 0.15 and abs(across - 0.5) > 0.19))
        swell(mesh, {"LeftUpperArm": 0.013, "RightUpperArm": 0.013, "LeftLowerArm": 0.006, "RightLowerArm": 0.006,
                     "UpperChest": 0.012, "Chest": 0.006, "LeftShoulder": 0.012, "RightShoulder": 0.012, "Neck": 0.006})
    for mesh in trousers:
        keep_faces(mesh, lambda at, across, down: at.z < WAIST + 0.05 and abs(at.x) < 0.3 and not (abs(across - 0.5) < 0.19 and down < 0.78))
        swell(mesh, {"Hips": 0.006, "Spine": 0.008})
        for slot in mesh.material_slots:
            slot.material.name = "legs"
    where = lambda folder, end: next(os.path.join(folder, f) for f in os.listdir(folder) if f.endswith(end))
    images = {i.name: i for i in bpy.data.images}
    code = os.path.basename(where(torso, "_head_color.tga"))[:-len("_color.tga")]
    shave(images[code + "_color"], images[code + "_normal"],
          shrink("beard", where(beard, "_head_color.tga"), 1024, True), shrink("beard_relief", where(beard, "_head_normal.tga"), 1024, False))
    # Black trousers, and the lapacho pink of the tribe on the belt.
    cloth = images_of(trousers)[0]
    dye = pixels(cloth)
    size = dye.shape[0]
    across, up = np.meshgrid((np.arange(size) + 0.5) / size, (np.arange(size) + 0.5) / size)
    light = dye[..., :3].mean(axis=2, keepdims=True)
    blue = ((dye[..., 2] > dye[..., 0]) & (1 - up < 0.46))[..., None]
    belt = ((1 - up < 0.045) & (dye[..., 0] > dye[..., 2] * 1.15))[..., None]
    dye[..., :3] = np.where(belt, np.array([0.72, 0.2, 0.42]) * (0.5 + light), np.where(blue, light * np.array([0.26, 0.25, 0.27]), dye[..., :3]))
    cloth.pixels = dye.ravel()
    cloth.pack()
    export(out, [skeleton] + body + trousers, False)
    with open(out.replace(".glb", ".json"), "w") as file:
        json.dump({}, file)
    print("PERSON Ignacio hips %.3f" % rest["Hips"].translation.z)


def aim(rest, bone):
    return (rest[AIMS[bone]].translation - rest[bone].translation).normalized()


def matched(target, source):
    """Orientation of each target bone when its limbs point like the source's rest pose."""
    turned, lined = {}, {}
    for bone, (parent, _, _) in BONES.items():
        if bone not in target:
            continue
        carried = turned.get(parent, Quaternion())
        if bone in AIMS and AIMS[bone] in target and bone in source and AIMS[bone] in source:
            carried = (carried @ aim(target, bone)).rotation_difference(aim(source, bone)) @ carried
        turned[bone] = carried
        lined[bone] = carried @ target[bone].to_quaternion()
    return lined


def sample(source, column, start, end, fps):
    """World matrices of every bone at each game frame."""
    start_name = prefix(source) + " " if column == 1 else ""
    names = {b: start_name + n[column] for b, n in BONES.items()}
    frames = []
    count = max(int(round((end - start) / fps * FPS)), 1)
    for i in range(count + 1):
        at = start + (end - start) * i / count
        bpy.context.scene.frame_set(int(at), subframe=at - int(at))
        world = source.matrix_world
        frames.append({b: straight(world @ source.pose.bones[n].matrix) for b, n in names.items() if n in source.pose.bones})
    return frames


def bake(skeleton, rest, name, frames, loops):
    """Writes one clip. Returns its facts: natural speed and the instant of the fastest hand."""
    first, last = frames[0]["Hips"].translation, frames[-1]["Hips"].translation
    seconds = (len(frames) - 1) / FPS
    travel = Vector((last.x - first.x, last.y - first.y, 0))
    is_gait = loops and travel.length > 0.4
    skeleton.animation_data_create()
    action = bpy.data.actions.new(name)
    skeleton.animation_data.action = action
    hands = []
    for i, frame in enumerate(frames):
        for bone in skeleton.pose.bones:
            if bone.name not in frame:
                continue
            bone.rotation_mode = "QUATERNION"
            parent = BONES[bone.name][0]
            mine = rest[bone.name]
            if parent is None:
                place = frame["Hips"].copy()
                if is_gait:
                    place.translation -= travel * (i / (len(frames) - 1)) + Vector((first.x, first.y, 0))
                basis = mine.inverted() @ place
                bone.location = basis.to_translation()
                bone.keyframe_insert("location", frame=i)
            else:
                around = frame.get(parent, rest[parent]).to_quaternion().inverted() @ frame[bone.name].to_quaternion()
                still = rest[parent].to_quaternion().inverted() @ mine.to_quaternion()
                basis = (still.inverted() @ around).to_matrix().to_4x4()
            turn = basis.to_quaternion()
            if i and turn.dot(bone.rotation_quaternion) < 0:
                turn.negate()
            bone.rotation_quaternion = turn
            bone.keyframe_insert("rotation_quaternion", frame=i)
        hands.append(frame["RightHand"].translation - frame["Hips"].translation)
    speeds = [(b - a).length * FPS for a, b in zip(hands, hands[1:])]
    skeleton.animation_data.action = None
    track = skeleton.animation_data.nla_tracks.new()
    track.name = name
    track.strips.new(name, 0, action)
    track.mute = True
    return {
        "seconds": round(seconds, 3),
        "speed": round(travel.length / seconds, 3) if is_gait else 0.0,
        "strike": round((speeds.index(max(speeds)) + 1) / FPS, 3),
        "loops": loops,
        "travel": [round(v, 2) for v in travel],
    }


def tie(rest, frame):
    """The same captured crouch, with the hands behind the back."""
    made = dict(frame)
    body = frame["UpperChest"].to_quaternion() @ rest["UpperChest"].to_quaternion().inverted()
    for side, out in (("Left", 1), ("Right", -1)):
        ways = {"UpperArm": Vector((0.2 * out, 0.42, -0.88)), "LowerArm": Vector((-0.62 * out, 0.12, -0.6))}
        for part, way in ways.items():
            bone = side + part
            turn = (body @ aim(rest, bone)).rotation_difference(way.normalized()) @ body
            made[bone] = turn.to_matrix().to_4x4() @ rest[bone].to_quaternion().to_matrix().to_4x4()
        for bone in rest:
            if bone.startswith(side) and any(k in bone for k in ("Hand", "Thumb", "Index", "Middle", "Ring", "Little")):
                made[bone] = turn.to_matrix().to_4x4() @ rest[bone].to_quaternion().to_matrix().to_4x4()
    return made


def motion(sex, avatar, folder, library, out):
    name = os.path.basename(avatar.rstrip("/"))
    source, meshes, _ = load(os.path.join(avatar, name + ".fbx"))
    rest = rests(source, 1)
    for gone in meshes + [source]:
        bpy.data.objects.remove(gone)
    skeleton = build(rest)
    facts = {"hips": round(rest["Hips"].translation.z, 3)}
    bpy.context.scene.render.fps = 30
    for clip, (file, loops) in ROCKETBOX.items():
        armature, extra, actions = load(os.path.join(folder, "%s_%s.fbx" % (sex, file)))
        action = armature.animation_data.action
        start, end = action.frame_range
        frames = sample(armature, 1, start, end, 30)
        facts[clip] = bake(skeleton, rest, clip, frames, loops)
        for gone in extra + [armature]:
            bpy.data.objects.remove(gone)
        for old in actions:
            bpy.data.actions.remove(old)
        if clip == "crouch":
            facts["tied"] = bake(skeleton, rest, "tied", [tie(rest, frame) for frame in frames], True)
    armature, extra, actions = load(library)
    theirs = rests(armature, 2)
    lined = matched(rest, theirs)
    ratio = rest["Hips"].translation.z / theirs["Hips"].translation.z
    fps = bpy.context.scene.render.fps
    for track in armature.animation_data.nla_tracks:
        track.mute = True
    for clip, file in QUATERNIUS.items():
        action = bpy.data.actions[file]
        armature.animation_data.action = action
        if hasattr(armature.animation_data, "action_slot") and not armature.animation_data.action_slot:
            armature.animation_data.action_slot = action.slots[0]
        start, end = action.frame_range
        frames = []
        for frame in sample(armature, 2, start, end, fps):
            made = {}
            for bone in rest:
                if bone in frame:
                    turn = frame[bone].to_quaternion() @ theirs[bone].to_quaternion().inverted() @ lined[bone]
                    made[bone] = turn.to_matrix().to_4x4()
            made["Hips"].translation = rest["Hips"].translation + (frame["Hips"].translation - theirs["Hips"].translation) * ratio
            for bone in made:
                parent = BONES[bone][0]
                if parent:
                    offset = rest[parent].inverted() @ rest[bone].translation
                    made[bone].translation = made[parent] @ offset
            frames.append(made)
        facts[clip] = bake(skeleton, rest, clip, frames, "Loop" in file or clip in ("guard", "kneel"))
    for gone in extra + [armature]:
        bpy.data.objects.remove(gone)
    bpy.context.scene.render.fps = FPS
    export(out, [skeleton], True)
    print("MOTION", json.dumps(facts))
    with open(out.replace(".glb", ".json"), "w") as file:
        json.dump(facts, file, indent=1)


def export(out, objects, animated):
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for item in objects:
        item.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=os.path.abspath(out), export_format="GLB", use_selection=True,
        export_animations=animated, export_animation_mode="NLA_TRACKS", export_force_sampling=False,
        export_image_format="WEBP", export_image_quality=88, export_yup=True, export_skins=True,
        export_def_bones=False, export_morph=False,
    )


if __name__ == "__main__":
    words = sys.argv[sys.argv.index("--") + 1:]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    {"person": person, "motion": motion, "ignacio": ignacio}[words[0]](*words[1:])
