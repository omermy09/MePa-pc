#!/usr/bin/env python3
"""Kalıcı .tscn üretici (Godot 4 formatı).

Bu script, scenes/*.tscn dosyalarını diskte gerçek düğüm, gerçek mesh,
gerçek PBR materyal, gerçek ışık ve Layer 1 StaticBody3D çarpışması ile
yazar. scripts/builders/BuildScenes.gd ile aynı koordinatları kullanır.

Kullanım: python3 tools/generate_scenes.py
"""
import json
import math
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCENES = os.path.join(ROOT, "scenes")
DATA = os.path.join(ROOT, "data")


def f(v):
    s = repr(float(v))
    if "." not in s and "e" not in s and "inf" not in s and "nan" not in s:
        s += ".0"
    return s


def vec3(v):
    return "Vector3(%s, %s, %s)" % (f(v[0]), f(v[1]), f(v[2]))


def vec2(v):
    return "Vector2(%s, %s)" % (f(v[0]), f(v[1]))


def col(c):
    if isinstance(c, str):
        c = c.lstrip("#")
        r = int(c[0:2], 16) / 255.0
        g = int(c[2:4], 16) / 255.0
        b = int(c[4:6], 16) / 255.0
        a = int(c[6:8], 16) / 255.0 if len(c) == 8 else 1.0
        return "Color(%s, %s, %s, %s)" % (f(r), f(g), f(b), f(a))
    return "Color(%s, %s, %s, %s)" % (f(c[0]), f(c[1]), f(c[2]), f(c[3] if len(c) > 3 else 1.0))


def tscn_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\r", "\\r").replace("\t", "\\t") + '"'


def mat3_mul(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]


def basis_from_euler(rx, ry, rz):
    cx, sx = math.cos(rx), math.sin(rx)
    cy, sy = math.cos(ry), math.sin(ry)
    cz, sz = math.cos(rz), math.sin(rz)
    mx = [[1, 0, 0], [0, cx, -sx], [0, sx, cx]]
    my = [[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]
    mz = [[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]
    # Godot YXZ: R = Ry * Rx * Rz (tek eksenli kullanimda sira onemsiz).
    return mat3_mul(my, mat3_mul(mx, mz))


def tr(pos, rot_deg=(0, 0, 0), scale=(1, 1, 1)):
    rx, ry, rz = (math.radians(rot_deg[0]), math.radians(rot_deg[1]), math.radians(rot_deg[2]))
    b = basis_from_euler(rx, ry, rz)
    # Sutunlara olcek uygula: basis = R * S.
    cols = []
    for j in range(3):
        cols.append([b[0][j] * scale[j], b[1][j] * scale[j], b[2][j] * scale[j]])
    vals = cols[0] + cols[1] + cols[2] + list(pos)
    return "Transform3D(%s)" % ", ".join(f(v) for v in vals)


def look_at_tr(pos, target, up=(0, 1, 0)):
    fx, fy, fz = target[0] - pos[0], target[1] - pos[1], target[2] - pos[2]
    fl = math.sqrt(fx * fx + fy * fy + fz * fz) or 1.0
    fx, fy, fz = fx / fl, fy / fl, fz / fl
    zx, zy, zz = -fx, -fy, -fz
    # x = normalize(cross(up, z))
    xx = up[1] * zz - up[2] * zy
    xy = up[2] * zx - up[0] * zz
    xz = up[0] * zy - up[1] * zx
    xl = math.sqrt(xx * xx + xy * xy + xz * xz) or 1.0
    xx, xy, xz = xx / xl, xy / xl, xz / xl
    # y = cross(z, x)
    yx = zy * xz - zz * xy
    yy = zz * xx - zx * xz
    yz = zx * xy - zy * xx
    vals = [xx, xy, xz, yx, yy, yz, zx, zy, zz] + list(pos)
    return "Transform3D(%s)" % ", ".join(f(v) for v in vals)


# Slot -> (albedo, roughness, metallic, clearcoat, clearcoat_rough, emission, extra)
SLOT_MATS = {
    "wall_wooden_planks": ("#6B4A2F", 0.65, 0.0, False, 0.0, 0.0, {"uv1_scale": (0.62, 0.62, 0.62), "triplanar": True}),
    "walnut_panel_dark": ("#3E2A1A", 0.47, 0.0, False, 0.0, 0.0, {"uv1_scale": (0.58, 0.58, 0.58), "triplanar": True}),
    "walnut_tabletop": ("#5A3D22", 0.33, 0.0, True, 0.48, 0.0, {"clearcoat_rough": 0.25}),
    "wood_floor_parquet": ("#7A5A38", 0.41, 0.0, True, 0.38, 0.0, {"clearcoat_rough": 0.32, "uv1_scale": (0.66, 0.66, 0.66), "triplanar": True}),
    "plaster_vault_warm": ("#C9B99A", 0.91, 0.0, False, 0.0, 0.0, {"uv1_scale": (0.45, 0.45, 0.45), "triplanar": True}),
    "slate_stone_fireplace": ("#4A4440", 0.87, 0.0, False, 0.0, 0.0, {"uv1_scale": (0.5, 0.5, 0.5), "triplanar": True}),
    "leather_cognac": ("#8B5A2B", 0.54, 0.0, False, 0.0, 0.0, {}),
    "leather_espresso": ("#4A2E1B", 0.54, 0.0, False, 0.0, 0.0, {}),
    "rug_persian": ("#7A2E2E", 0.92, 0.0, False, 0.0, 0.0, {"uv1_scale": (1, 1, 1)}),
    "corridor_carpet_runner": ("#8B2323", 0.92, 0.0, False, 0.0, 0.0, {}),
    "curtain_taupe": ("#5B4F43", 0.90, 0.0, False, 0.0, 0.0, {}),
    "pillow_damask": ("#9A3B3B", 0.85, 0.0, False, 0.0, 0.0, {}),
    "brass_antique": ("#8A6D3B", 0.35, 0.92, False, 0.0, 0.0, {}),
    "iron_blackened": ("#2A2A2E", 0.50, 0.90, False, 0.0, 0.0, {}),
    "gilt_frame": ("#B8963E", 0.30, 0.90, False, 0.0, 0.0, {}),
    "sandstone_kurulus": ("#B8A078", 0.86, 0.0, False, 0.0, 0.0, {"uv1_scale": (0.5, 0.5, 0.5), "triplanar": True}),
    "iznik_tile": ("#2E6B7A", 0.28, 0.0, False, 0.0, 0.0, {"uv1_scale": (1, 1, 1)}),
    "marble_cream_baroque": ("#E8E0D0", 0.33, 0.0, False, 0.0, 0.0, {}),
    "marble_dark_bronze": ("#3A3630", 0.30, 0.0, False, 0.0, 0.0, {}),
    "emerald_plaster_late": ("#203B34", 0.88, 0.0, False, 0.0, 0.0, {}),
    "pedestal_marble": ("#D8D2C4", 0.40, 0.0, False, 0.0, 0.0, {}),
    "pedestal_bronze": ("#4A4038", 0.45, 0.60, False, 0.0, 0.0, {}),
    "parchment": ("#D8C9A8", 0.85, 0.0, False, 0.0, 0.0, {"uv1_scale": (1, 1, 1)}),
    "lamp_shade": ("#FFB562", 0.60, 0.0, False, 0.0, 1.5, {"emission": "#FFB562"}),
    "candle_bulb": ("#FFC978", 0.40, 0.0, False, 0.0, 2.0, {"emission": "#FFC978"}),
}


class Scene:
    def __init__(self, name):
        self.name = name
        self.ext = []
        self.sub = []
        self.nodes = []
        self._ext_id = 0
        self._counts = {}
        self._mat_cache = {}
        self._shape_cache = {}

    def ext_resource(self, typ, path):
        self._ext_id += 1
        eid = str(self._ext_id)
        self.ext.append((typ, path, eid))
        return eid

    def sub_resource(self, typ, props, prefix=None):
        prefix = prefix or typ
        self._counts[prefix] = self._counts.get(prefix, 0) + 1
        sid = "%s_%d" % (prefix, self._counts[prefix])
        self.sub.append((typ, sid, props))
        return sid

    def mat(self, slot):
        if slot in self._mat_cache:
            return self._mat_cache[slot]
        albedo, rough, metal, cc, cc_val, emis, extra = SLOT_MATS.get(slot, ("#8A7A66", 0.75, 0.0, False, 0.0, 0.0, {}))
        props = [("albedo_color", col(albedo)), ("roughness", f(rough)), ("metallic", f(metal))]
        if cc:
            props.append(("clearcoat_enabled", "true"))
            props.append(("clearcoat", f(cc_val)))
            props.append(("clearcoat_roughness", f(extra.get("clearcoat_rough", 0.25))))
        if "uv1_scale" in extra:
            props.append(("uv1_scale", vec3(extra["uv1_scale"])))
        if extra.get("triplanar"):
            props.append(("uv1_triplanar", "true"))
            props.append(("uv1_world_triplanar", "true"))
        if emis > 0:
            props.append(("emission_enabled", "true"))
            props.append(("emission", col(extra.get("emission", "#FFB562"))))
            props.append(("emission_energy_multiplier", f(emis)))
        sid = self.sub_resource("StandardMaterial3D", props, "StandardMaterial3D")
        self._mat_cache[slot] = sid
        return sid

    def glass_mat(self):
        if "glass" in self._mat_cache:
            return self._mat_cache["glass"]
        props = [("albedo_color", "Color(%s, %s, %s, %s)" % (f(0.08), f(0.12), f(0.18), f(0.28))),
                 ("transparency", "1"), ("roughness", f(0.05)), ("metallic", f(0.10))]
        sid = self.sub_resource("StandardMaterial3D", props, "StandardMaterial3D")
        self._mat_cache["glass"] = sid
        return sid

    def unshaded_mat(self, color):
        key = "unshaded_" + color
        if key in self._mat_cache:
            return self._mat_cache[key]
        props = [("albedo_color", col(color)), ("shading_mode", "0")]
        sid = self.sub_resource("StandardMaterial3D", props, "StandardMaterial3D")
        self._mat_cache[key] = sid
        return sid

    def box_mesh(self, size, mat_id):
        return self.sub_resource("BoxMesh", [("size", vec3(size)), ("material", 'SubResource("%s")' % mat_id)], "BoxMesh")

    def quad_mesh(self, size, mat_id):
        return self.sub_resource("QuadMesh", [("size", vec2(size)), ("material", 'SubResource("%s")' % mat_id)], "QuadMesh")

    def plane_mesh(self, size, mat_id):
        return self.sub_resource("PlaneMesh", [("size", vec2(size)), ("material", 'SubResource("%s")' % mat_id)], "PlaneMesh")

    def box_shape(self, size):
        key = tuple(size)
        if key in self._shape_cache:
            return self._shape_cache[key]
        sid = self.sub_resource("BoxShape3D", [("size", vec3(size))], "BoxShape3D")
        self._shape_cache[key] = sid
        return sid

    def node(self, name, typ, parent=None, props=None, meta=None, instance=None):
        self.nodes.append((name, typ, parent, props or [], meta or [], instance))

    def emit(self):
        lines = ["[gd_scene load_steps=%d format=3]" % (len(self.ext) + len(self.sub) + 1)]
        for typ, path, eid in self.ext:
            lines.append('[ext_resource type="%s" path="%s" id="%s"]' % (typ, path, eid))
        for typ, sid, props in self.sub:
            lines.append('[sub_resource type="%s" id="%s"]' % (typ, sid))
            for k, v in props:
                lines.append("%s = %s" % (k, v))
        root_name = self.nodes[0][0] if self.nodes else self.name
        for name, typ, parent, props, meta, instance in self.nodes:
            relative_parent = parent
            if parent == root_name:
                relative_parent = "."
            elif parent and parent.startswith(root_name + "/"):
                relative_parent = parent[len(root_name) + 1:]
            if instance:
                header = '[node name="%s" parent="%s" instance=ExtResource("%s")]' % (name, relative_parent, instance)
            elif parent:
                header = '[node name="%s" type="%s" parent="%s"]' % (name, typ, relative_parent)
            else:
                header = '[node name="%s" type="%s"]' % (name, typ)
            lines.append(header)
            for k, v in props:
                lines.append("%s = %s" % (k, v))
            for k, v in meta:
                lines.append("metadata/%s = %s" % (k, v))
        return "\n".join(lines) + "\n"


def environment_props(corridor=False):
    props = [
        ("background_mode", "1"),
        ("background_color", col("#0A0E18")),
        ("ambient_light_source", "2"),
        ("ambient_light_color", col("#181C28")),
        ("ambient_light_energy", f(0.32)),
        ("tonemap_mode", "3"),
        ("tonemap_exposure", f(1.12)),
        ("tonemap_white", f(5.5)),
        ("ssao_enabled", "true"),
        ("ssao_radius", f(0.85)),
        ("ssao_intensity", f(1.85)),
        ("ssao_power", f(1.5)),
        ("ssil_enabled", "true"),
        ("sdfgi_enabled", "true"),
        ("glow_enabled", "true"),
        ("glow_intensity", f(0.30)),
        ("glow_bloom", f(0.04)),
        ("glow_hdr_threshold", f(1.35)),
        ("glow_blend_mode", "0"),
        ("adjustment_enabled", "true"),
        ("adjustment_contrast", f(1.07)),
        ("adjustment_saturation", f(1.08)),
        ("adjustment_brightness", f(1.0)),
    ]
    if corridor:
        props[3] = ("ambient_light_color", "Color(0.55, 0.48, 0.4, 1.0)")
        props[4] = ("ambient_light_energy", f(0.48))
    return props


def add_environment(scene, parent=".", name="WorldEnvironment", corridor=False):
    env = scene.sub_resource("Environment", environment_props(corridor), "Environment")
    scene.node(name, "WorldEnvironment", parent, [("environment", 'SubResource("%s")' % env)])


def add_probe(scene, parent, pos, probe_size, name="ReflectionProbe"):
    scene.node(name, "ReflectionProbe", parent, [
        ("transform", tr(pos)),
        ("interior", "true"),
        ("update_mode", "0"),
        ("box_projection", "true"),
        ("size", vec3(probe_size)),
    ])


def add_omni(scene, parent, name, pos, color, energy, rng, shadow, atten=1.8):
    scene.node(name, "OmniLight3D", parent, [
        ("transform", tr(pos)),
        ("light_color", col(color)),
        ("light_energy", f(energy)),
        ("omni_range", f(rng)),
        ("omni_attenuation", f(atten)),
        ("shadow_enabled", "true" if shadow else "false"),
    ])


def add_spot(scene, parent, name, pos, target, color, energy, rng, angle, atten, shadow, groups=None):
    props = [
        ("transform", look_at_tr(pos, target)),
        ("light_color", col(color)),
        ("light_energy", f(energy)),
        ("spot_range", f(rng)),
        ("spot_angle", f(angle)),
        ("spot_attenuation", f(atten)),
        ("shadow_enabled", "true" if shadow else "false"),
    ]
    if groups:
        props.append(("groups", groups))
    scene.node(name, "SpotLight3D", parent, props)


def add_solid(scene, parent, name, size, pos, slot, rot_deg=(0, 0, 0)):
    """StaticBody3D + MeshInstance3D + CollisionShape3D (Layer 1)."""
    mat = scene.mat(slot)
    mesh = scene.box_mesh(size, mat)
    shape = scene.box_shape(size)
    scene.node(name, "StaticBody3D", parent, [
        ("transform", tr(pos, rot_deg)),
        ("collision_layer", "1"),
        ("collision_mask", "0"),
    ])
    scene.node("Mesh", "MeshInstance3D", "%s/%s" % (parent, name), [
        ("mesh", 'SubResource("%s")' % mesh),
    ], meta=[("pbr_slot", tscn_str(slot))])
    scene.node("Shape", "CollisionShape3D", "%s/%s" % (parent, name), [
        ("shape", 'SubResource("%s")' % shape),
    ])


def add_box(scene, parent, name, size, pos, slot, rot_deg=(0, 0, 0)):
    mat = scene.mat(slot)
    mesh = scene.box_mesh(size, mat)
    scene.node(name, "MeshInstance3D", parent, [
        ("transform", tr(pos, rot_deg)),
        ("mesh", 'SubResource("%s")' % mesh),
    ], meta=[("pbr_slot", tscn_str(slot))])


def add_label3d(scene, parent, name, text, pos, font_size=48, pixel=0.004, modulate="#E8DCC8", outline="#000000", rot_deg=(0, 0, 0)):
    scene.node(name, "Label3D", parent, [
        ("transform", tr(pos, rot_deg)),
        ("text", tscn_str(text)),
        ("font_size", str(int(font_size))),
        ("pixel_size", f(pixel)),
        ("modulate", col(modulate)),
        ("outline_size", str(int(font_size / 8))),
        ("outline_modulate", col(outline)),
        ("horizontal_alignment", "1"),
    ])


def add_interactable(scene, parent, name, pos, size, anchor, label, itype, ext_id, rot_deg=(0, 0, 0)):
    shape = scene.box_shape(size)
    scene.node(name, "Area3D", parent, [
        ("transform", tr(pos, rot_deg)),
        ("collision_layer", "2"),
        ("collision_mask", "0"),
        ("monitoring", "false"),
        ("monitorable", "true"),
        ("script", 'ExtResource("%s")' % ext_id),
        ("anchor_id", tscn_str(anchor)),
        ("label", tscn_str(label)),
        ("interact_type", tscn_str(itype)),
    ])
    scene.node("Shape", "CollisionShape3D", "%s/%s" % (parent, name), [
        ("shape", 'SubResource("%s")' % shape),
    ])


def add_slot(scene, parent, name, pos, rot_y_deg, slot, size, height, anchor, label, itype, ext_id, ped_h=0.5):
    """Mobilya slotu: Marker3D + kaide + etiket + (opsiyonel) etkilesim + kaide carpisma."""
    meta = [("slot", tscn_str(slot)),
            ("target_size", vec3(size)),
            ("target_height", f(height))]
    scene.node(name, "Marker3D", parent, [("transform", tr(pos, (0, rot_y_deg, 0)))], meta=meta)
    base = "%s/%s" % (parent, name)
    ped_size = (size[0] if size[0] > 0 else 0.7, ped_h, size[2] if size[2] > 0 else 0.7)
    add_box(scene, base, "Pedestal", ped_size, (0, ped_h / 2.0, 0), "pedestal_bronze")
    # Kaide carpisma (Layer 1).
    shape = scene.box_shape(ped_size)
    scene.node("PedestalBody", "StaticBody3D", base, [
        ("transform", tr((0, ped_h / 2.0, 0))),
        ("collision_layer", "1"),
        ("collision_mask", "0"),
    ])
    scene.node("Shape", "CollisionShape3D", "%s/PedestalBody" % base, [
        ("shape", 'SubResource("%s")' % shape),
    ])
    if anchor:
        isz = (max(size[0], 0.8), 1.4, max(size[2], 0.8))
        add_interactable(scene, base, "Interactable", (0, 0.6, 0), isz, anchor, label, itype, ext_id)


def add_door_area(scene, parent, name, pos, anchor, label, ext_id):
    add_interactable(scene, parent, name, pos, (2.2, 3.2, 1.0), anchor, label, "door", ext_id)
    # Kapi Area3D oyuncuyu algilar (mask 4).
    for n in scene.nodes:
        if n[0] == name and n[2] == parent:
            n[3].append(("collision_mask", "4"))


# ---------------------------------------------------------------------------
# Player / UI / Main
# ---------------------------------------------------------------------------

def build_player():
    s = Scene("Player")
    script = s.ext_resource("Script", "res://scripts/player/PlayerController.gd")
    cap = s.sub_resource("CapsuleShape3D", [("radius", f(0.32)), ("height", f(1.75))], "CapsuleShape3D")
    s.node("Player", "CharacterBody3D", None, [
        ("collision_layer", "4"),
        ("collision_mask", "1"),
        ("script", 'ExtResource("%s")' % script),
    ])
    s.node("CollisionShape3D", "CollisionShape3D", "Player", [
        ("transform", tr((0, 0.875, 0))),
        ("shape", 'SubResource("%s")' % cap),
    ])
    s.node("Head", "Node3D", "Player", [("transform", tr((0, 1.62, 0)))])
    s.node("Camera3D", "Camera3D", "Player/Head", [("current", "true"), ("fov", f(60.0))])
    s.node("RayCast3D", "RayCast3D", "Player/Head/Camera3D", [
        ("target_position", vec3((0, 0, -3.5))),
        ("collision_mask", "3"),
        ("collide_with_areas", "true"),
        ("collide_with_bodies", "true"),
        ("enabled", "true"),
    ])
    return s


def ctrl(parent, name, anchors, offsets, extra=None, visible=True):
    props = [
        ("anchor_left", f(anchors[0])), ("anchor_top", f(anchors[1])),
        ("anchor_right", f(anchors[2])), ("anchor_bottom", f(anchors[3])),
        ("offset_left", f(offsets[0])), ("offset_top", f(offsets[1])),
        ("offset_right", f(offsets[2])), ("offset_bottom", f(offsets[3])),
    ]
    if not visible:
        props.append(("visible", "false"))
    if extra:
        props.extend(extra)
    return props


def build_ui():
    s = Scene("UI")
    script = s.ext_resource("Script", "res://scripts/ui/UIController.gd")
    s.node("UI", "CanvasLayer", None, [
        ("layer", "5"),
        ("process_mode", "3"),
        ("script", 'ExtResource("%s")' % script),
    ])
    s.node("HUD", "Control", "UI", ctrl("UI", "HUD", (0, 0, 1, 1), (0, 0, 0, 0), [("mouse_filter", "2")]))
    s.node("Crosshair", "ColorRect", "UI/HUD", ctrl("UI/HUD", "Crosshair", (0.5, 0.5, 0.5, 0.5), (-3, -3, 3, 3),
           [("color", col("#E8DCC8")), ("mouse_filter", "2")]))
    s.node("PromptLabel", "Label", "UI/HUD", ctrl("UI/HUD", "PromptLabel", (0.5, 1, 0.5, 1), (-220, -130, 220, -95),
           [("text", tscn_str("")), ("horizontal_alignment", "1"), ("mouse_filter", "2")]))
    s.node("ToastLabel", "Label", "UI/HUD", ctrl("UI/HUD", "ToastLabel", (0.5, 0, 0.5, 0), (-320, 24, 320, 64),
           [("text", tscn_str("")), ("horizontal_alignment", "1"), ("mouse_filter", "2")]))
    s.node("HintLabel", "Label", "UI/HUD", ctrl("UI/HUD", "HintLabel", (0, 1, 0, 1), (16, -64, 560, -32),
           [("text", tscn_str("WASD Hareket - Shift Kos - E Etkilesim - Tab Indeks - Q Quiz - T Isik - M Ses - Esc Menu")),
            ("mouse_filter", "2")]))
    panels = [
        ("IndexPanel", (-260, -310, 260, 310)),
        ("QuizPanel", (-260, -250, 260, 250)),
        ("DeskPanel", (-280, -270, 280, 270)),
        ("LociPanel", (-280, -270, 280, 270)),
        ("PausePanel", (-210, -210, 210, 210)),
        ("SettingsPanel", (-300, -350, 300, 350)),
    ]
    for pname, off in panels:
        s.node(pname, "PanelContainer", "UI", ctrl("UI", pname, (0.5, 0.5, 0.5, 0.5), off, visible=False))
        s.node("VBox", "VBoxContainer", "UI/%s" % pname, [("theme_override_constants/separation", "10")])
    # Index
    s.node("TitleLabel", "Label", "UI/IndexPanel/VBox", [("text", tscn_str("Sultan Indeksi")), ("horizontal_alignment", "1")])
    s.node("SultanList", "ItemList", "UI/IndexPanel/VBox", [("custom_minimum_size", vec2((0, 420)))])
    s.node("CloseIndexButton", "Button", "UI/IndexPanel/VBox", [("text", tscn_str("Kapat"))])
    # Quiz
    s.node("QuizTitle", "Label", "UI/QuizPanel/VBox", [("text", tscn_str("Hafiza Quiz")), ("horizontal_alignment", "1")])
    s.node("FilterOption", "OptionButton", "UI/QuizPanel/VBox", [
        ("item_count", "4"), ("selected", "0"),
        ("popup/item_0/text", tscn_str("Tumu")), ("popup/item_0/id", "0"),
        ("popup/item_1/text", tscn_str("Vakti Gelenler")), ("popup/item_1/id", "1"),
        ("popup/item_2/text", tscn_str("Doneme Gore")), ("popup/item_2/id", "2"),
        ("popup/item_3/text", tscn_str("Not Eklenenler")), ("popup/item_3/id", "3"),
    ])
    s.node("QuestionLabel", "Label", "UI/QuizPanel/VBox", [("text", tscn_str("Soru")), ("autowrap_mode", "2")])
    s.node("AnswerLabel", "Label", "UI/QuizPanel/VBox", [("text", tscn_str("")), ("autowrap_mode", "2")])
    s.node("GradeRow", "HBoxContainer", "UI/QuizPanel/VBox", [("theme_override_constants/separation", "8")])
    s.node("GradeAgainButton", "Button", "UI/QuizPanel/VBox/GradeRow", [("text", tscn_str("Tekrar"))])
    s.node("GradeHardButton", "Button", "UI/QuizPanel/VBox/GradeRow", [("text", tscn_str("Zor"))])
    s.node("GradeKnowButton", "Button", "UI/QuizPanel/VBox/GradeRow", [("text", tscn_str("Biliyorum"))])
    s.node("CloseQuizButton", "Button", "UI/QuizPanel/VBox", [("text", tscn_str("Kapat"))])
    # Desk
    s.node("DeskTitle", "Label", "UI/DeskPanel/VBox", [("text", tscn_str("Calisma Merkezi")), ("horizontal_alignment", "1")])
    s.node("SummaryLabel", "Label", "UI/DeskPanel/VBox", [("text", tscn_str("")), ("autowrap_mode", "2")])
    s.node("StartQuizButton", "Button", "UI/DeskPanel/VBox", [("text", tscn_str("Quiz Baslat"))])
    s.node("PomodoroLabel", "Label", "UI/DeskPanel/VBox", [("text", tscn_str("Pomodoro: 25:00")), ("horizontal_alignment", "1")])
    s.node("PomodoroRow", "HBoxContainer", "UI/DeskPanel/VBox", [("theme_override_constants/separation", "8")])
    s.node("PomoStartButton", "Button", "UI/DeskPanel/VBox/PomodoroRow", [("text", tscn_str("Baslat"))])
    s.node("PomoPauseButton", "Button", "UI/DeskPanel/VBox/PomodoroRow", [("text", tscn_str("Duraklat"))])
    s.node("PomoResetButton", "Button", "UI/DeskPanel/VBox/PomodoroRow", [("text", tscn_str("Sifirla"))])
    s.node("LightButton", "Button", "UI/DeskPanel/VBox", [("text", tscn_str("Isik: Aksam/Somine"))])
    s.node("CloseDeskButton", "Button", "UI/DeskPanel/VBox", [("text", tscn_str("Kapat"))])
    # Loci
    s.node("LociTitle", "Label", "UI/LociPanel/VBox", [("text", tscn_str("Loci Noktasi")), ("horizontal_alignment", "1")])
    s.node("KeywordEdit", "LineEdit", "UI/LociPanel/VBox", [("placeholder_text", tscn_str("Anahtar kelime")), ("text", tscn_str(""))])
    s.node("NoteEdit", "TextEdit", "UI/LociPanel/VBox", [("placeholder_text", tscn_str("Kisisel not")), ("custom_minimum_size", vec2((0, 100)))])
    s.node("StatusLabel", "Label", "UI/LociPanel/VBox", [("text", tscn_str("Durum: Bos"))])
    s.node("SaveLociButton", "Button", "UI/LociPanel/VBox", [("text", tscn_str("Kaydet"))])
    s.node("CloseLociButton", "Button", "UI/LociPanel/VBox", [("text", tscn_str("Kapat"))])
    # Pause
    s.node("PauseTitle", "Label", "UI/PausePanel/VBox", [("text", tscn_str("Duraklatildi")), ("horizontal_alignment", "1")])
    s.node("ResumeButton", "Button", "UI/PausePanel/VBox", [("text", tscn_str("Devam Et"))])
    s.node("SettingsButton", "Button", "UI/PausePanel/VBox", [("text", tscn_str("Ayarlar"))])
    s.node("QuitButton", "Button", "UI/PausePanel/VBox", [("text", tscn_str("Calisma Odasina Don"))])
    # Settings
    s.node("SettingsTitle", "Label", "UI/SettingsPanel/VBox", [("text", tscn_str("Ayarlar")), ("horizontal_alignment", "1")])
    s.node("SensLabel", "Label", "UI/SettingsPanel/VBox", [("text", tscn_str("Fare Hassasiyeti"))])
    s.node("SensSlider", "HSlider", "UI/SettingsPanel/VBox", [("min_value", f(0.0005)), ("max_value", f(0.006)), ("step", f(0.0001)), ("value", f(0.0022))])
    s.node("FovLabel", "Label", "UI/SettingsPanel/VBox", [("text", tscn_str("Gorus Acisi (FOV)"))])
    s.node("FovSlider", "HSlider", "UI/SettingsPanel/VBox", [("min_value", f(40)), ("max_value", f(90)), ("step", f(1)), ("value", f(60))])
    s.node("MasterLabel", "Label", "UI/SettingsPanel/VBox", [("text", tscn_str("Ana Ses"))])
    s.node("MasterSlider", "HSlider", "UI/SettingsPanel/VBox", [("min_value", f(-24)), ("max_value", f(6)), ("step", f(0.5)), ("value", f(0))])
    s.node("MusicLabel", "Label", "UI/SettingsPanel/VBox", [("text", tscn_str("Muzik Sesi"))])
    s.node("MusicSlider", "HSlider", "UI/SettingsPanel/VBox", [("min_value", f(-24)), ("max_value", f(6)), ("step", f(0.5)), ("value", f(0))])
    s.node("QualityLabel", "Label", "UI/SettingsPanel/VBox", [("text", tscn_str("Grafik Kalitesi"))])
    s.node("QualityOption", "OptionButton", "UI/SettingsPanel/VBox", [
        ("item_count", "2"), ("selected", "0"),
        ("popup/item_0/text", tscn_str("Yuksek")), ("popup/item_0/id", "0"),
        ("popup/item_1/text", tscn_str("Orta")), ("popup/item_1/id", "1"),
    ])
    s.node("TimeLabel", "Label", "UI/SettingsPanel/VBox", [("text", tscn_str("Zaman/Isik"))])
    s.node("TimeOption", "OptionButton", "UI/SettingsPanel/VBox", [
        ("item_count", "4"), ("selected", "0"),
        ("popup/item_0/text", tscn_str("Aksam/Somine")), ("popup/item_0/id", "0"),
        ("popup/item_1/text", tscn_str("Gece")), ("popup/item_1/id", "1"),
        ("popup/item_2/text", tscn_str("Sabah")), ("popup/item_2/id", "2"),
        ("popup/item_3/text", tscn_str("Gunduz")), ("popup/item_3/id", "3"),
    ])
    s.node("InvertCheck", "CheckBox", "UI/SettingsPanel/VBox", [("text", tscn_str("Duvar Normal Y Cevir")), ("button_pressed", "false")])
    s.node("ResetButton", "Button", "UI/SettingsPanel/VBox", [("text", tscn_str("Kayitlari Sifirla"))])
    s.node("ExportButton", "Button", "UI/SettingsPanel/VBox", [("text", tscn_str("Kaydi Disa Aktar"))])
    s.node("CloseSettingsButton", "Button", "UI/SettingsPanel/VBox", [("text", tscn_str("Kapat"))])
    return s


def build_main():
    s = Scene("Main")
    main_script = s.ext_resource("Script", "res://scripts/Main.gd")
    player_scene = s.ext_resource("PackedScene", "res://scenes/Player.tscn")
    ui_scene = s.ext_resource("PackedScene", "res://scenes/UI.tscn")
    grad = s.sub_resource("Gradient", [
        ("offsets", "PackedFloat32Array(0, 1)"),
        ("colors", "PackedColorArray(0, 0, 0, 0, 0, 0, 0, 0.45)"),
    ], "Gradient")
    vign = s.sub_resource("GradientTexture2D", [
        ("gradient", 'SubResource("%s")' % grad),
        ("fill", "1"),
        ("fill_from", vec2((0.5, 0.5))),
        ("fill_to", vec2((0.5, 0.0))),
        ("width", "256"),
        ("height", "256"),
    ], "GradientTexture2D")
    s.node("Main", "Node3D", None, [("script", 'ExtResource("%s")' % main_script)])
    s.node("CurrentScene", "Node3D", "Main", [])
    s.node("Player", "Node3D", "Main", [("transform", tr((0.35, 0.1, 4.15)))], instance=player_scene)
    s.node("FadeLayer", "CanvasLayer", "Main", [("layer", "10")])
    s.node("FadeRect", "ColorRect", "Main/FadeLayer", ctrl("Main/FadeLayer", "FadeRect", (0, 0, 1, 1), (0, 0, 0, 0),
           [("modulate", "Color(1, 1, 1, 0)"), ("color", col("#000000")), ("mouse_filter", "2")]))
    s.node("VignetteLayer", "CanvasLayer", "Main", [("layer", "1")])
    s.node("VignetteRect", "TextureRect", "Main/VignetteLayer", ctrl("Main/VignetteLayer", "VignetteRect", (0, 0, 1, 1), (0, 0, 0, 0),
           [("texture", 'SubResource("%s")' % vign), ("expand_mode", "1"), ("stretch_mode", "0"), ("mouse_filter", "2")]))
    s.node("UI", "CanvasLayer", "Main", [], instance=ui_scene)
    return s


# ---------------------------------------------------------------------------
# GrandStudyRoom
# ---------------------------------------------------------------------------

def build_study():
    s = Scene("GrandStudyRoom")
    setup_script = s.ext_resource("Script", "res://scripts/rooms/StudyRoomSetup.gd")
    fire_script = s.ext_resource("Script", "res://scripts/vfx/FireplaceFire.gd")
    inter_script = s.ext_resource("Script", "res://scripts/interactables/Interactable.gd")
    s.node("GrandStudyRoom", "Node3D", None, [("script", 'ExtResource("%s")' % setup_script)])
    add_environment(s)
    add_probe(s, "GrandStudyRoom", (0, 2.0, 0), (10, 5, 13))
    s.node("Architecture", "StaticBody3D", "GrandStudyRoom", [("collision_layer", "1"), ("collision_mask", "0")])
    A = "GrandStudyRoom/Architecture"
    add_solid(s, A, "Floor", (12.0, 0.5, 15.0), (0, -0.25, 0), "wood_floor_parquet")
    add_solid(s, A, "NorthCenter", (2.6, 3.4, 0.35), (0, 1.7, -6.675), "wall_wooden_planks")
    add_solid(s, A, "NorthLeftPier", (1.5, 3.4, 0.35), (-4.25, 1.7, -6.675), "wall_wooden_planks")
    add_solid(s, A, "NorthRightPier", (1.5, 3.4, 0.35), (4.25, 1.7, -6.675), "wall_wooden_planks")
    add_solid(s, A, "NorthMidLeft", (0.9, 3.4, 0.35), (-1.75, 1.7, -6.675), "wall_wooden_planks")
    add_solid(s, A, "NorthMidRight", (0.9, 3.4, 0.35), (1.75, 1.7, -6.675), "wall_wooden_planks")
    add_solid(s, A, "NorthAboveLeft", (1.3, 1.2, 0.35), (-2.85, 2.8, -6.675), "wall_wooden_planks")
    add_solid(s, A, "NorthAboveRight", (1.3, 1.2, 0.35), (2.85, 2.8, -6.675), "wall_wooden_planks")
    add_solid(s, A, "SouthLeft", (3.9, 3.4, 0.35), (-3.05, 1.7, 6.675), "wall_wooden_planks")
    add_solid(s, A, "SouthRight", (3.9, 3.4, 0.35), (3.05, 1.7, 6.675), "wall_wooden_planks")
    add_solid(s, A, "SouthAboveDoor", (2.2, 0.2, 0.35), (0, 3.3, 6.675), "wall_wooden_planks")
    add_solid(s, A, "WestWall", (0.35, 3.4, 13.7), (-5.175, 1.7, 0), "wall_wooden_planks")
    add_solid(s, A, "EastWall", (0.35, 3.4, 13.7), (5.175, 1.7, 0), "wall_wooden_planks")
    add_solid(s, A, "CeilingLeft", (6.15, 0.15, 13.7), (-2.5, 4.6, 0), "plaster_vault_warm", rot_deg=(0, 0, 25.64))
    add_solid(s, A, "CeilingRight", (6.15, 0.15, 13.7), (2.5, 4.6, 0), "plaster_vault_warm", rot_deg=(0, 0, -25.64))
    for z in [-6.0, -4.0, -2.0, 0.0, 2.0, 4.0, 6.0]:
        add_solid(s, A, "Beam_%d" % int(z), (10.0, 0.25, 0.3), (0, 3.275, z), "walnut_panel_dark")
    add_solid(s, A, "WainscotNorth", (10.0, 1.1, 0.06), (0, 0.55, -6.47), "walnut_panel_dark")
    add_solid(s, A, "WainscotSouthL", (3.9, 1.1, 0.06), (-3.05, 0.55, 6.47), "walnut_panel_dark")
    add_solid(s, A, "WainscotSouthR", (3.9, 1.1, 0.06), (3.05, 0.55, 6.47), "walnut_panel_dark")
    add_solid(s, A, "WainscotWest", (0.06, 1.1, 13.0), (-4.97, 0.55, 0), "walnut_panel_dark")
    add_solid(s, A, "WainscotEast", (0.06, 1.1, 13.0), (4.97, 0.55, 0), "walnut_panel_dark")
    add_solid(s, A, "FireLeft", (0.6, 3.65, 0.95), (-1.0, 1.825, -6.05), "slate_stone_fireplace")
    add_solid(s, A, "FireRight", (0.6, 3.65, 0.95), (1.0, 1.825, -6.05), "slate_stone_fireplace")
    add_solid(s, A, "FireLintel", (2.6, 2.55, 0.95), (0, 2.375, -6.05), "slate_stone_fireplace")
    add_solid(s, A, "FireBack", (1.4, 1.1, 0.1), (0, 0.55, -6.35), "slate_stone_fireplace")
    add_solid(s, A, "Hearth", (2.0, 0.12, 0.6), (0, 0.06, -5.55), "slate_stone_fireplace")
    add_solid(s, A, "Mantle", (2.8, 0.1, 0.35), (0, 1.35, -5.9), "walnut_panel_dark")
    add_solid(s, A, "DoorL", (1.08, 3.2, 0.12), (-0.55, 1.6, 6.42), "walnut_panel_dark")
    add_solid(s, A, "DoorR", (1.08, 3.2, 0.12), (0.55, 1.6, 6.42), "walnut_panel_dark")
    # Somine ustu tablo (cerceve somine yuzeyinde).
    add_box(s, A, "PaintingFrame", (1.18, 0.94, 0.08), (0, 2.48, -5.52), "gilt_frame")
    canvas = s.quad_mesh((1.02, 0.78), s.mat("parchment"))
    s.node("PaintingCanvas", "MeshInstance3D", A, [("transform", tr((0, 2.48, -5.47))), ("mesh", 'SubResource("%s")' % canvas)],
           meta=[("pbr_slot", tscn_str("parchment"))])
    # Dekor: hali + pencereler + perdeler.
    s.node("Decor", "Node3D", "GrandStudyRoom", [])
    D = "GrandStudyRoom/Decor"
    rug = s.plane_mesh((8.6, 11.8), s.mat("rug_persian"))
    s.node("Rug", "MeshInstance3D", D, [("transform", tr((0, 0.01, 0))), ("mesh", 'SubResource("%s")' % rug)],
           meta=[("pbr_slot", tscn_str("rug_persian"))])
    for side in (-1, 1):
        x = 2.85 * side
        wname = "Window_%d" % side
        s.node(wname, "Node3D", D, [("transform", tr((x, 0, -6.45)))])
        W = "%s/%s" % (D, wname)
        add_box(s, W, "JambL", (0.12, 3.0, 0.25), (-0.59, 2.2, 0), "walnut_panel_dark")
        add_box(s, W, "JambR", (0.12, 3.0, 0.25), (0.59, 2.2, 0), "walnut_panel_dark")
        add_box(s, W, "Sill", (1.3, 0.12, 0.3), (0, 0.76, 0), "walnut_panel_dark")
        add_box(s, W, "Head", (1.3, 0.12, 0.25), (0, 3.64, 0), "walnut_panel_dark")
        add_box(s, W, "MullionV", (0.06, 2.88, 0.08), (0, 2.2, 0), "walnut_panel_dark")
        add_box(s, W, "MullionH", (1.18, 0.06, 0.08), (0, 2.2, 0), "walnut_panel_dark")
        glass = s.quad_mesh((1.18, 2.88), s.glass_mat())
        s.node("Glass", "MeshInstance3D", W, [("transform", tr((0, 2.2, -0.05))), ("mesh", 'SubResource("%s")' % glass)],
               meta=[("pbr_slot", tscn_str("glass_window"))])
        back = s.quad_mesh((3.0, 3.4), s.unshaded_mat("#16294A"))
        s.node("Backdrop", "MeshInstance3D", W, [("transform", tr((0, 2.0, -1.1))), ("mesh", 'SubResource("%s")' % back)],
               meta=[("pbr_slot", tscn_str("backdrop_sky"))])
        trees = s.quad_mesh((3.0, 1.0), s.unshaded_mat("#0A1018"))
        s.node("TreeBand", "MeshInstance3D", W, [("transform", tr((0, 0.9, -1.05))), ("mesh", 'SubResource("%s")' % trees)],
               meta=[("pbr_slot", tscn_str("backdrop_trees"))])
        add_box(s, D, "Curtain_%d" % side, (0.25, 3.2, 0.15), (3.72 * side, 1.9, -6.35), "curtain_taupe")
        add_spot(s, "GrandStudyRoom", "Moonlight_%d" % side, (x, 1.8, -6.3), (x * 0.5, 0, -2.0),
                 "#4B74B8", 0.90, 12.0, 40.0, 1.2, True, groups='["daynight_window"]')
    # Somine atesi + etkilesim.
    s.node("FireplaceFire", "Node3D", "GrandStudyRoom", [
        ("transform", tr((0, 0.15, -6.05))),
        ("script", 'ExtResource("%s")' % fire_script),
    ])
    add_interactable(s, "GrandStudyRoom", "FireplaceInteractable", (0, 1.0, -6.05), (2.6, 2.0, 1.0),
                     "fireplace", "Somineyi Ac/Kapat", "fireplace", inter_script)
    # Avizeler.
    for name, pos, energy, rng, shadow in (("ChandFront", (0, 3.85, -0.55), 3.0, 10.0, True),
                                           ("ChandBack", (0, 3.85, -4.30), 2.6, 9.0, False)):
        s.node(name, "Node3D", "GrandStudyRoom", [("transform", tr(pos))])
        C = "GrandStudyRoom/%s" % name
        brass = s.mat("brass_antique")
        cyl = s.sub_resource("CylinderMesh", [("top_radius", f(0.02)), ("bottom_radius", f(0.02)), ("height", f(1.6)), ("material", 'SubResource("%s")' % brass)], "CylinderMesh")
        s.node("Chain", "MeshInstance3D", C, [("transform", tr((0, 0.9, 0))), ("mesh", 'SubResource("%s")' % cyl)],
               meta=[("pbr_slot", tscn_str("brass_antique"))])
        tor = s.sub_resource("TorusMesh", [("inner_radius", f(0.45)), ("outer_radius", f(0.55)), ("material", 'SubResource("%s")' % brass)], "TorusMesh")
        s.node("Ring", "MeshInstance3D", C, [("mesh", 'SubResource("%s")' % tor)],
               meta=[("pbr_slot", tscn_str("brass_antique"))])
        bulb_mat = s.mat("candle_bulb")
        for i in range(6):
            a = math.tau * i / 6.0
            sph = s.sub_resource("SphereMesh", [("radius", f(0.05)), ("height", f(0.1)), ("material", 'SubResource("%s")' % bulb_mat)], "SphereMesh")
            s.node("Bulb%d" % i, "MeshInstance3D", C, [("transform", tr((math.cos(a) * 0.5, 0.08, math.sin(a) * 0.5))), ("mesh", 'SubResource("%s")' % sph)],
                   meta=[("pbr_slot", tscn_str("candle_bulb"))])
        add_omni(s, C, "Light", (0, 0, 0), "#FFA84E", energy, rng, shadow)
    # Aplikler + konsol lambasi.
    for sx in (-4.45, 4.45):
        for z in (-3.15, -0.55, 2.05):
            add_omni(s, "GrandStudyRoom", "Sconce_%s_%s" % (sx, z), (sx, 1.95, z), "#FFA84E", 1.6, 10.0, False, 1.3)
    add_omni(s, "GrandStudyRoom", "ConsoleLamp", (3.95, 1.35, -5.85), "#FFB562", 2.4, 5.5, True)
    # Mobilya slotlari.
    s.node("FurnitureSlots", "Node3D", "GrandStudyRoom", [])
    FS = "GrandStudyRoom/FurnitureSlots"
    add_slot(s, FS, "executive_desk", (-2.05, 0, 0.45), 0, "desk", (2.35, 0.78, 1.12), 0.0, "executive_desk", "Calisma Merkezi", "desk", inter_script)
    add_slot(s, FS, "desk_chair", (-2.05, 0, -0.58), 162, "office_chair", (0.76, 1.16, 0.74), 0.0, "", "", "", inter_script)
    add_slot(s, FS, "left_back_credenza", (-3.05, 0, -3.45), 0, "credenza", (1.65, 0.76, 0.65), 0.0, "", "", "", inter_script)
    add_slot(s, FS, "hearth_coffee_table", (0, 0, -4.35), 0, "coffee_table", (1.55, 0.45, 0.85), 0.0, "", "", "", inter_script)
    add_slot(s, FS, "armchair_left", (-1.75, 0, -4.75), 38, "armchair", (0.95, 0.88, 0.92), 0.0, "", "", "", inter_script)
    add_slot(s, FS, "armchair_right", (1.65, 0, -3.85), -125, "armchair", (1.05, 0.88, 0.96), 0.0, "", "", "", inter_script)
    add_slot(s, FS, "chesterfield_sofa", (-3.45, 0, 1.20), 90, "sofa", (2.40, 0.80, 0.98), 0.0, "", "", "", inter_script)
    add_slot(s, FS, "leather_ottoman", (2.45, 0, 3.05), 0, "ottoman", (0.95, 0.43, 0.95), 0.0, "", "", "", inter_script)
    add_slot(s, FS, "round_coffee_table", (1.35, 0, 1.55), 0, "round_table", (1.16, 0.46, 1.16), 0.0, "", "", "", inter_script)
    add_slot(s, FS, "round_end_table", (2.95, 0, -1.35), 0, "end_table", (0.70, 0.64, 0.70), 0.0, "", "", "", inter_script)
    add_slot(s, FS, "vintage_globe", (3.85, 0, -0.55), 0, "globe", (0, 0, 0), 0.86, "vintage_globe", "Sultan Indeksi", "globe", inter_script)
    for z in (-4.45, -1.85, 0.75, 3.35):
        if z == 0.75:
            add_slot(s, FS, "display_niche_L2", (-4.55, 0, z), 90, "bookshelf", (0.6, 2.2, 2.0), 0.0, "study_niche_L2", "Loci Noktasi", "loci", inter_script)
        else:
            add_slot(s, FS, "bookshelf_w_%d" % int(z), (-4.55, 0, z), 90, "bookshelf", (0.6, 2.2, 2.0), 0.0, "", "", "", inter_script)
        add_slot(s, FS, "bookshelf_e_%d" % int(z), (4.55, 0, z), -90, "bookshelf", (0.6, 2.2, 2.0), 0.0, "", "", "", inter_script)
    add_slot(s, FS, "bookshelf_s_l", (-3.05, 0, 6.05), 0, "bookshelf", (2.0, 2.2, 0.6), 0.0, "", "", "", inter_script)
    add_slot(s, FS, "bookshelf_s_r", (3.05, 0, 6.05), 0, "bookshelf", (2.0, 2.2, 0.6), 0.0, "", "", "", inter_script)
    add_slot(s, FS, "right_console", (3.95, 0, -5.85), 0, "console", (0.88, 0.84, 0.44), 0.0, "", "", "", inter_script)
    s.node("SpawnPoint", "Marker3D", "GrandStudyRoom", [("transform", tr((0.35, 0.0, 4.15)))])
    add_door_area(s, "GrandStudyRoom", "SouthDoorArea", (0, 1.6, 6.42), "south_door", "Sultan Koridoru", inter_script)
    return s


# ---------------------------------------------------------------------------
# SultanCorridor
# ---------------------------------------------------------------------------

PERIOD_TR = {"kurulus": "Kurulus", "yukselme": "Yukselme", "duraklama": "Duraklama", "gerileme": "Gerileme", "dagilma": "Dagilma"}
PERIOD_SLOT = {"kurulus": "sandstone_kurulus", "yukselme": "iznik_tile", "duraklama": "marble_dark_bronze", "gerileme": "marble_cream_baroque", "dagilma": "emerald_plaster_late"}


def build_corridor(sultans):
    s = Scene("SultanCorridor")
    setup_script = s.ext_resource("Script", "res://scripts/rooms/CorridorSetup.gd")
    inter_script = s.ext_resource("Script", "res://scripts/interactables/Interactable.gd")
    s.node("SultanCorridor", "Node3D", None, [("script", 'ExtResource("%s")' % setup_script)])
    add_environment(s, corridor=True)
    add_probe(s, "SultanCorridor", (0, 2.5, -60), (6, 5, 80), name="ReflectionProbeA")
    add_probe(s, "SultanCorridor", (0, 2.5, -150), (6, 5, 80), name="ReflectionProbeB")
    s.node("SafetyFloor", "StaticBody3D", "SultanCorridor", [("collision_layer", "1"), ("collision_mask", "0")])
    SF = "SultanCorridor/SafetyFloor"
    add_solid(s, SF, "Floor", (18.4, 0.5, 250.0), (0, -0.25, -120.0), "wood_floor_parquet")
    s.node("Walls", "StaticBody3D", "SultanCorridor", [("collision_layer", "1"), ("collision_mask", "0")])
    W = "SultanCorridor/Walls"
    # Koridor yan duvarlari (odacik aciklikli).
    for side in (-1, 1):
        openings = []
        for d in sultans:
            sid = int(d["id"])
            is_left = (sid % 2 == 1)
            if (side < 0 and is_left) or (side > 0 and not is_left):
                openings.append(-float(sid - 1) * 6.8 - 3.4)
        openings.sort()
        x = 3.375 * side
        prev_end = 0.0
        for zc in openings:
            pier_end = zc - 1.7
            if pier_end < prev_end:
                length = prev_end - pier_end
                center = (prev_end + pier_end) / 2.0
                add_solid(s, W, "WallPier_%d_%s" % (side, int(center)), (0.35, 5.6, length), (x, 2.8, center), "wall_wooden_planks")
            add_solid(s, W, "WallLintel_%d_%s" % (side, int(zc)), (0.35, 1.8, 3.4), (x, 4.7, zc), "wall_wooden_planks")
            prev_end = zc + 1.7
        tail_len = prev_end - (-244.8)
        if tail_len > 0:
            center = (prev_end + (-244.8)) / 2.0
            add_solid(s, W, "WallTail_%d" % side, (0.35, 5.6, tail_len), (x, 2.8, center), "wall_wooden_planks")
    # Hol duvarlari.
    add_solid(s, W, "HallSouthL", (2.1, 5.6, 0.35), (-2.15, 2.8, 5.175), "wall_wooden_planks")
    add_solid(s, W, "HallSouthR", (2.1, 5.6, 0.35), (2.15, 2.8, 5.175), "wall_wooden_planks")
    add_solid(s, W, "HallSouthTop", (2.2, 2.4, 0.35), (0, 4.4, 5.175), "wall_wooden_planks")
    add_solid(s, W, "HallWest", (0.35, 5.6, 5.0), (-3.375, 2.8, 2.5), "wall_wooden_planks")
    add_solid(s, W, "HallEast", (0.35, 5.6, 5.0), (3.375, 2.8, 2.5), "wall_wooden_planks")
    add_solid(s, W, "HallNorthL", (1.5, 5.6, 0.35), (-2.45, 2.8, -0.175), "wall_wooden_planks")
    add_solid(s, W, "HallNorthR", (1.5, 5.6, 0.35), (2.45, 2.8, -0.175), "wall_wooden_planks")
    add_solid(s, W, "HallNorthTop", (3.4, 1.8, 0.35), (0, 4.7, -0.175), "wall_wooden_planks")
    add_solid(s, W, "CorridorCeiling", (6.4, 0.15, 244.8), (0, 5.675, -122.4), "plaster_vault_warm")
    add_solid(s, W, "HallCeiling", (6.4, 0.15, 5.0), (0, 5.675, 2.5), "plaster_vault_warm")
    # Bolme + uc duvarlari.
    for side in (-1, 1):
        ids = [int(d["id"]) for d in sultans if (int(d["id"]) % 2 == 1) == (side < 0)]
        ids.sort()
        for a, b in zip(ids, ids[1:]):
            boundary = -float(a + 1) * 6.8
            add_solid(s, W, "Partition_%d_%d" % (side, a), (6.0, 5.0, 0.8), (6.2 * side, 2.5, boundary), "walnut_panel_dark")
        add_solid(s, W, "EndNorth_%d" % side, (6.0, 5.0, 0.35), (6.2 * side, 2.5, 0.175), "walnut_panel_dark")
        add_solid(s, W, "EndSouth_%d" % side, (6.0, 5.0, 0.35), (6.2 * side, 2.5, -244.975), "walnut_panel_dark")
    # Dekor: yolluklar.
    s.node("Decor", "Node3D", "SultanCorridor", [])
    D = "SultanCorridor/Decor"
    carpet = s.plane_mesh((3.0, 244.8), s.mat("corridor_carpet_runner"))
    s.node("CarpetRunner", "MeshInstance3D", D, [("transform", tr((0, 0.01, -122.4))), ("mesh", 'SubResource("%s")' % carpet)],
           meta=[("pbr_slot", tscn_str("corridor_carpet_runner"))])
    hall_carpet = s.plane_mesh((3.0, 5.0), s.mat("corridor_carpet_runner"))
    s.node("HallCarpet", "MeshInstance3D", D, [("transform", tr((0, 0.01, 2.5))), ("mesh", 'SubResource("%s")' % hall_carpet)],
           meta=[("pbr_slot", tscn_str("corridor_carpet_runner"))])
    # Odaciklar.
    for d in sultans:
        sid = int(d["id"])
        code = str(d["code"])
        side = str(d["corridor_side"])
        period = str(d["period"])
        sgn = -1 if side == "left" else 1
        zc = -float(sid - 1) * 6.8 - 3.4
        slot_mat = PERIOD_SLOT.get(period, "wall_wooden_planks")
        add_solid(s, W, "NicheBack_%s" % code, (0.35, 5.0, 6.0), (9.375 * sgn, 2.5, zc), slot_mat)
        add_solid(s, W, "NicheCeil_%s" % code, (6.0, 0.15, 6.0), (6.2 * sgn, 5.075, zc), slot_mat)
        nname = "Niche%s" % code
        s.node(nname, "Node3D", "SultanCorridor", [("transform", tr((0, 0, 0)))],
               meta=[("code", tscn_str(code)), ("side", tscn_str(side)), ("period", tscn_str(period))])
        N = "SultanCorridor/%s" % nname
        px = 9.2 * sgn
        face_yaw = -90 if sgn < 0 else 90
        s.node("Portrait", "Node3D", N, [("transform", tr((px, 2.35, zc), (0, face_yaw, 0)))])
        P = "%s/Portrait" % N
        img = s.quad_mesh((1.4, 2.0), s.mat("parchment"))
        s.node("PortraitImage", "MeshInstance3D", P, [
            ("transform", tr((0, 0, 0.01))),
            ("mesh", 'SubResource("%s")' % img),
            ("visible", "false"),
        ], meta=[("pbr_slot", tscn_str("parchment"))])
        add_label3d(s, P, "PortraitFallback", "%s\n%s\n%s" % (code, d["name"], d["reign"]), (0, 0, 0.02),
                    font_size=64, pixel=0.004, modulate="#3A2C1C", outline="#D8C9A8")
        add_box(s, P, "FrameTop", (1.81, 0.08, 0.05), (0, 1.165, -0.02), "gilt_frame")
        add_box(s, P, "FrameBottom", (1.81, 0.08, 0.05), (0, -1.165, -0.02), "gilt_frame")
        add_box(s, P, "FrameLeft", (0.08, 2.41, 0.05), (-0.865, 0, -0.02), "gilt_frame")
        add_box(s, P, "FrameRight", (0.08, 2.41, 0.05), (0.865, 0, -0.02), "gilt_frame")
        add_label3d(s, P, "Plaque", "%s - %s\n%s - %s" % (code, d["name"], d["reign"], PERIOD_TR.get(period, period)),
                    (0, -1.5, 0.05), font_size=48, pixel=0.0035, modulate="#B8963E")
        add_interactable(s, P, "PortraitInteractable", (0, 0, 0.3), (1.8, 2.4, 0.6),
                         code + "_portrait", "Portre - Loci", "loci", inter_script)
        left_x = 4.2 * sgn
        right_x = 8.2 * sgn
        add_slot(s, N, "LeftSlot", (left_x, 0, zc), face_yaw, str(d.get("left_slot", "")), (0.7, 1.0, 0.7), 0.0,
                 code + "_left", str(d.get("left_props", "")), "loci", inter_script, ped_h=1.0)
        add_slot(s, N, "RightSlot", (right_x, 0, zc), face_yaw, str(d.get("right_slot", "")), (0.7, 1.0, 0.7), 0.0,
                 code + "_right", str(d.get("right_props", "")), "loci", inter_script, ped_h=1.0)
        for lname, lpos in (("PortraitLamp", (px - 0.3 * sgn, 1.1, zc)),
                            ("LeftLamp", (left_x, 1.15, zc + 0.5)),
                            ("RightLamp", (right_x, 1.15, zc + 0.5))):
            sph = s.sub_resource("SphereMesh", [("radius", f(0.06)), ("height", f(0.12)), ("material", 'SubResource("%s")' % s.mat("pedestal_bronze"))], "SphereMesh")
            s.node(lname, "MeshInstance3D", N, [("transform", tr(lpos)), ("mesh", 'SubResource("%s")' % sph)])
        add_omni(s, N, "NicheLight", (8.2 * sgn, 2.0, zc), (1.0, 0.80, 0.56), 2.1, 7.2, False, 1.25)
    # Koridor isiklari.
    s.node("CorridorLights", "Node3D", "SultanCorridor", [])
    li = 0
    for z in range(0, 245, 20):
        add_omni(s, "SultanCorridor/CorridorLights", "CorridorLight_%d" % li, (0, 4.6, -float(z) - 10.0),
                 (1.0, 0.78, 0.52), 3.0, 13.5, li % 3 == 0, 1.25)
        li += 1
    s.node("SpawnPoint", "Marker3D", "SultanCorridor", [("transform", tr((0, 0.0, 2.5)))])
    add_door_area(s, "SultanCorridor", "NorthDoorArea", (0, 1.6, 4.8), "north_door", "Calisma Odasi", inter_script)
    return s


def _placeholder_category(slot):
    lower = slot.lower()
    if any(term in lower for term in ("sofa", "armchair", "office_chair")):
        return "upholstery", "#5C3B29", 0.75, 0.0
    if any(term in lower for term in ("pedestal", "nisan_kutusu", "nişan_kutusu")):
        return "stone", "#52473D", 0.58, 0.15
    if any(term in lower for term in ("globe", "lamp", "vase", "clock")):
        return "brass", "#8C6E38", 0.45, 0.4
    if any(term in lower for term in ("desk", "bookshelf", "round_table", "coffee_table", "end_table", "credenza", "table", "chair")):
        return "wood", "#523825", 0.72, 0.0
    return "neutral", "#59524A", 0.72, 0.0


def _finalize_placeholder_materials(scene):
    materials = {}
    for index, node in enumerate(scene.nodes):
        name, node_type, parent, props, meta, instance = node
        if name != "Pedestal" or node_type != "MeshInstance3D":
            continue
        marker = next((entry for entry in scene.nodes
                       if entry[0] == parent.rsplit("/", 1)[-1]
                       and entry[2] == parent.rsplit("/", 1)[0]), None)
        if marker is None:
            continue
        slot_value = next((value for key, value in marker[4] if key == "slot"), '""')
        slot = slot_value[1:-1] if len(slot_value) >= 2 else ""
        category, color, roughness, metallic = _placeholder_category(slot)
        if category not in materials:
            material = scene.sub_resource("StandardMaterial3D", [
                ("albedo_color", col(color)),
                ("roughness", f(roughness)),
                ("metallic", f(metallic)),
            ], "StandardMaterial3D")
            materials[category] = material
        props.append(("material_override", 'SubResource("%s")' % materials[category]))
        meta = [(key, value) for key, value in meta if key != "pbr_slot"]
        scene.nodes[index] = (name, node_type, parent, props, meta, instance)
    if scene.name == "GrandStudyRoom":
        canvas_material = scene.sub_resource("StandardMaterial3D", [
            ("albedo_color", "Color(0.18, 0.14, 0.11, 1.0)"),
            ("roughness", f(0.88)),
            ("metallic", f(0.0)),
            ("emission_enabled", "false"),
        ], "StandardMaterial3D")
        for index, node in enumerate(scene.nodes):
            name, node_type, parent, props, meta, instance = node
            if name == "PaintingCanvas" and node_type == "MeshInstance3D":
                props.append(("material_override", 'SubResource("%s")' % canvas_material))
                meta = [(key, value) for key, value in meta if key != "pbr_slot"]
                scene.nodes[index] = (name, node_type, parent, props, meta, instance)


def main():
    with open(os.path.join(DATA, "sultans.json"), encoding="utf-8") as fh:
        sultans = json.load(fh)["sultans"]
    assert len(sultans) == 36, "36 sultan bekleniyor, %d bulundu" % len(sultans)
    scenes = {
        "Player.tscn": build_player(),
        "UI.tscn": build_ui(),
        "Main.tscn": build_main(),
        "GrandStudyRoom.tscn": build_study(),
        "SultanCorridor.tscn": build_corridor(sultans),
    }
    for scene in scenes.values():
        if scene.name in ("GrandStudyRoom", "SultanCorridor"):
            _finalize_placeholder_materials(scene)
    for fname, scene in scenes.items():
        path = os.path.join(SCENES, fname)
        with open(path, "w", encoding="utf-8") as fh:
            fh.write(scene.emit())
        print("Yazildi: %s (%d dugum, %d alt kaynak, %d dis kaynak)" % (fname, len(scene.nodes), len(scene.sub), len(scene.ext)))


if __name__ == "__main__":
    main()
