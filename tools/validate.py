#!/usr/bin/env python3
"""Statik doğrulama: JSON, .tscn referansları, GDScript $ yolları, res:// yolları.

Godot CLI yokluğunda (Senaryo L) headless test yerine geçen kontroller.
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
errors = []
warnings = []


def err(msg):
    errors.append(msg)
    print("HATA: " + msg)


def warn(msg):
    warnings.append(msg)
    print("UYARI: " + msg)


def ok(msg):
    print("OK: " + msg)


# --- 1. JSON ---
with open(os.path.join(ROOT, "data/sultans.json"), encoding="utf-8") as fh:
    sultans = json.load(fh)["sultans"]
if len(sultans) != 36:
    err("sultans.json 36 kayıt içermeli, %d bulundu" % len(sultans))
else:
    ok("sultans.json: 36 kayıt")
req = ["id", "code", "name", "epithet", "reign", "period", "corridor_side", "summary",
       "left_props", "left_desc", "right_props", "right_desc", "left_slot", "right_slot"]
for s in sultans:
    for k in req:
        if k not in s or str(s[k]).strip() == "":
            err("sultan %s alan eksik/boş: %s" % (s.get("code"), k))
    expect_side = "left" if int(s["id"]) % 2 == 1 else "right"
    if s["corridor_side"] != expect_side:
        err("sultan %s corridor_side hatalı" % s["code"])
    if s["code"] != "%02d" % int(s["id"]):
        err("sultan %s code hatalı" % s["code"])
periods = {"kurulus": (1, 6), "yukselme": (7, 11), "duraklama": (12, 21), "gerileme": (22, 28), "dagilma": (29, 36)}
for s in sultans:
    lo, hi = periods[s["period"]]
    if not (lo <= int(s["id"]) <= hi):
        err("sultan %s period hatalı" % s["code"])
ok("sultans.json alanlar/side/period doğrulandı")

with open(os.path.join(ROOT, "data/asset_map.json"), encoding="utf-8") as fh:
    json.load(fh)
ok("asset_map.json geçerli JSON")

# --- 2. TSCN ---
def parse_tscn(path):
    with open(path, encoding="utf-8") as fh:
        text = fh.read()
    ext = re.findall(r'\[ext_resource type="([^"]+)" path="([^"]+)" id="([^"]+)"\]', text)
    sub = re.findall(r'\[sub_resource type="([^"]+)" id="([^"]+)"\]', text)
    nodes = re.findall(r'\[node name="([^"]+)"(?: type="([^"]+)")?(?: parent="([^"]+)")?(?: instance=ExtResource\("([^"]+)"\))?\]', text)
    refs_sub = set(re.findall(r'SubResource\("([^"]+)"\)', text))
    refs_ext = set(re.findall(r'ExtResource\("([^"]+)"\)', text))
    return text, ext, sub, nodes, refs_sub, refs_ext


def check_tscn(fname, required_nodes, required_types):
    path = os.path.join(ROOT, "scenes", fname)
    text, ext, sub, nodes, refs_sub, refs_ext = parse_tscn(path)
    sub_ids = set(sid for _, sid in sub)
    ext_ids = set(eid for _, _, eid in ext)
    for r in refs_sub:
        if r not in sub_ids:
            err("%s: SubResource(%s) tanımsız" % (fname, r))
    for r in refs_ext:
        if r not in ext_ids:
            err("%s: ExtResource(%s) tanımsız" % (fname, r))
    if len(sub_ids) != len(sub):
        err("%s: yinelenen sub_resource id" % fname)
    # Parent zinciri (parent="." kökün çocuğu demektir).
    paths = set()
    for name, typ, parent, inst in nodes:
        full = name if not parent else parent + "/" + name
        if parent and parent != "." and parent not in paths:
            err("%s: parent bulunamadı: %s (düğüm %s)" % (fname, parent, name))
        paths.add(full)
    names = [n[0] for n in nodes]
    for rn in required_nodes:
        if rn not in names:
            err("%s: gerekli düğüm yok: %s" % (fname, rn))
    types = [n[1] for n in nodes]
    for rt in required_types:
        if rt not in types:
            err("%s: gerekli tip yok: %s" % (fname, rt))
    for typ, p, eid in ext:
        if p.startswith("res://"):
            disk = os.path.join(ROOT, p[len("res://"):])
            if not os.path.exists(disk):
                err("%s: ext_resource yok: %s" % (fname, p))
    m = re.search(r'load_steps=(\d+)', text)
    if m and int(m.group(1)) != len(ext) + len(sub) + 1:
        err("%s: load_steps %s, beklenen %d" % (fname, m.group(1), len(ext) + len(sub) + 1))
    ok("%s: %d düğüm, %d alt, %d dış kaynak doğrulandı" % (fname, len(nodes), len(sub), len(ext)))
    return nodes


check_tscn("GrandStudyRoom.tscn",
           ["GrandStudyRoom", "WorldEnvironment", "ReflectionProbe", "Architecture", "Floor",
            "FireplaceFire", "FireplaceInteractable", "SpawnPoint", "SouthDoorArea",
            "executive_desk", "vintage_globe", "display_niche_L2", "ChandFront", "ChandBack"],
           ["StaticBody3D", "OmniLight3D", "SpotLight3D", "MeshInstance3D", "Area3D", "Marker3D"])
corr_nodes = check_tscn("SultanCorridor.tscn",
                        ["SultanCorridor", "WorldEnvironment", "SafetyFloor", "Floor", "SpawnPoint", "NorthDoorArea",
                         "Niche01", "Niche36", "CarpetRunner"],
                        ["StaticBody3D", "OmniLight3D", "MeshInstance3D", "Area3D", "Marker3D", "Label3D"])
check_tscn("Player.tscn", ["Player", "CollisionShape3D", "Head", "Camera3D", "RayCast3D"], ["CharacterBody3D"])
check_tscn("Main.tscn", ["Main", "CurrentScene", "FadeLayer", "FadeRect", "VignetteLayer", "VignetteRect"],
           ["Node3D", "CanvasLayer"])
check_tscn("UI.tscn",
           ["UI", "HUD", "Crosshair", "PromptLabel", "ToastLabel", "IndexPanel", "SultanList",
            "QuizPanel", "FilterOption", "QuestionLabel", "AnswerLabel", "DeskPanel", "SummaryLabel",
            "PomodoroLabel", "LightButton", "LociPanel", "KeywordEdit", "NoteEdit", "StatusLabel",
            "PausePanel", "SettingsPanel", "SensSlider", "FovSlider", "MasterSlider", "MusicSlider",
            "QualityOption", "TimeOption", "InvertCheck"],
           ["CanvasLayer", "PanelContainer", "Button", "Label", "ItemList", "OptionButton", "HSlider"])

niche_count = sum(1 for n in corr_nodes if n[0].startswith("Niche") and len(n[0]) == 7)
if niche_count != 36:
    err("SultanCorridor: 36 odacık bekleniyor, %d bulundu" % niche_count)
else:
    ok("SultanCorridor: 36 odacık")

# --- 3. GDScript $ yolları vs TSCN ---
def node_paths(nodes):
    out = set()
    for name, typ, parent, inst in nodes:
        out.add(name if not parent else parent + "/" + name)
    return out


def check_script_paths(script_rel, tscn_nodes):
    path = os.path.join(ROOT, script_rel)
    with open(path, encoding="utf-8") as fh:
        text = fh.read()
    paths = node_paths(tscn_nodes)
    # Script kök düğümüne göreli yollar da geçerli ($HUD == UI/HUD).
    stripped = set()
    for p in paths:
        stripped.add(p.split("/", 1)[1] if "/" in p else p)
    for m in re.finditer(r'\$([A-Za-z0-9_/]+)', text):
        p = m.group(1)
        if p not in paths and p not in stripped:
            err("%s: $%s sahnede yok" % (script_rel, p))
    for m in re.finditer(r'get_node_or_null\("([^"]+)"\)', text):
        p = m.group(1)
        if "/" in p and p not in paths:
            warn("%s: get_node_or_null(%s) sahnede yok (dinamik olabilir)" % (script_rel, p))


_, _, _, ui_n, _, _ = parse_tscn(os.path.join(ROOT, "scenes/UI.tscn"))
check_script_paths("scripts/ui/UIController.gd", ui_n)
_, _, _, pl_n, _, _ = parse_tscn(os.path.join(ROOT, "scenes/Player.tscn"))
check_script_paths("scripts/player/PlayerController.gd", pl_n)
ok("GDScript $ yolları doğrulandı")

# --- 4. GDScript genel kontroller ---
gd_files = []
for dirpath, _, files in os.walk(os.path.join(ROOT, "scripts")):
    for fn in files:
        if fn.endswith(".gd"):
            gd_files.append(os.path.join(dirpath, fn))
for path in sorted(gd_files):
    rel = os.path.relpath(path, ROOT)
    with open(path, encoding="utf-8") as fh:
        lines = fh.read().splitlines()
    for i, line in enumerate(lines, 1):
        if line.strip() == "":
            continue
        indent = line[:len(line) - len(line.lstrip())]
        if " " in indent and "\t" in indent:
            err("%s:%d karışık girinti" % (rel, i))
        if indent.startswith(" "):
            warn("%s:%d boşluk girinti (tab önerilir)" % (rel, i))
    # Denge: string/yorum temizlenir.
    cleaned = []
    for line in lines:
        out = []
        in_str = False
        esc = False
        for ch in line:
            if in_str:
                if esc:
                    esc = False
                elif ch == "\\":
                    esc = True
                elif ch == '"':
                    in_str = False
                out.append(" ")
            elif ch == '"':
                in_str = True
                out.append(" ")
            elif ch == "#":
                break
            else:
                out.append(ch)
        cleaned.append("".join(out))
    ctext = "\n".join(cleaned)
    for a, b in (("(", ")"), ("[", "]"), ("{", "}")):
        if ctext.count(a) != ctext.count(b):
            err("%s: %s%s dengesiz (%d/%d)" % (rel, a, b, ctext.count(a), ctext.count(b)))
    text = "\n".join(lines)
    for m in re.finditer(r'load\("([^"]+)"\)', text):
        p = m.group(1)
        if p.startswith("res://"):
            disk = os.path.join(ROOT, p[len("res://"):])
            if not os.path.exists(disk):
                err("%s: load yolu yok: %s" % (rel, p))
ok("GDScript dosyaları tarandı: %d" % len(gd_files))

# --- 5. project.godot ---
with open(os.path.join(ROOT, "project.godot"), encoding="utf-8") as fh:
    pg = fh.read()
for needle in ["forward_plus", "Mimari", "Etkilesim", "Oyuncu", "MaterialLibrary", "AssetCatalog",
               "LociManager", "AudioManager", "DayNightController", "GameManager",
               "move_forward", "toggle_index", "open_quiz", "cycle_time", "toggle_mute", "pause"]:
    if needle not in pg:
        err("project.godot eksik: %s" % needle)
for autoload in ["MaterialLibrary", "AssetCatalog", "LociManager", "AudioManager", "DayNightController", "GameManager"]:
    m = re.search(r'%s="\*res://([^"]+)"' % autoload, pg)
    if m:
        disk = os.path.join(ROOT, m.group(1))
        if not os.path.exists(disk):
            err("autoload yok: %s" % m.group(1))
ok("project.godot doğrulandı")

# --- 6. Manifest durumu ---
manifest = os.path.join(ROOT, "assets/library/textures/textures_manifest.json")
if os.path.exists(manifest):
    ok("textures_manifest.json mevcut")
else:
    warn("textures_manifest.json YOK (Senaryo A: fallback modu)")

print("\n=== SONUÇ: %d hata, %d uyarı ===" % (len(errors), len(warnings)))
sys.exit(1 if errors else 0)
