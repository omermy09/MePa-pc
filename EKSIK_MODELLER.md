# Eksik Modeller ve Dosyalar Rehberi

Kullanıcı tarafından yüklenen `assets/reference/study_room_reference.png`
mevcuttur ve görsel referans olarak saklanır (oyun içine kaplama olarak
basılmaz). Aşağıdaki model/doku/portre/ses dosyaları ise şu an repoda **yoktur**.
Proje onlar olmadan sıfır hata ile
açılır (kaide/parşömen/sessiz fallback). Dosyaları aşağıdaki **tam
klasör ve dosya adlarıyla** ekleyin; kod değiştirmeden otomatik
algılanırlar. Hiçbir dosya için sahte/ilkel obje konulmamıştır.

## 1. PBR dokular — `assets/library/textures/`

- `assets/library/textures/textures_manifest.json` (format: `PROJE_DURUMU.md`)
- Her slot için `assets/library/textures/<slot>/albedo.jpg` (+ varsa
  `normal.jpg`, `roughness.jpg`, `metallic.jpg`):

| Slot | Kullanım |
|---|---|
| `wall_wooden_planks` | Duvar ahşap kaplama (normal yönü doğrulanmadı — Ayarlar'dan çevrilebilir) |
| `walnut_panel_dark` | Lambri, kiriş, kapı, kitaplık iskeleti |
| `walnut_tabletop` | Masa/sehpa/konsol üstü |
| `wood_floor_parquet` | Parke zemin |
| `plaster_vault_warm` | Tonozlu tavan panelleri |
| `slate_stone_fireplace` | Şömine gövdesi/ocak |
| `leather_cognac`, `leather_espresso` | Deri koltuk/ottoman |
| `rug_persian` | Çalışma odası halısı (planar) |
| `corridor_carpet_runner` | Koridor yolluğu (planar; normal/roughness yoksa güvenli değer) |
| `curtain_taupe` | Perde (kaynak kırmızı kadife → `#5B4F43` vizon) |
| `pillow_damask` | Yastık (yalnız `albedo.jpg`; normal kapalı) |
| `brass_antique`, `iron_blackened`, `gilt_frame` | Pirinç/demir/altın çerçeve |
| `sandstone_kurulus` | Kuruluş dönemi (1–6) |
| `iznik_tile` | Yükselme dönemi (7–11) çini (derz hizası korunur) |
| `marble_cream_baroque` | Gerileme (22–28) & Yükselme (7–11) |
| `marble_dark_bronze` | Duraklama (12–21) |
| `emerald_plaster_late` | Dağılma dönemi (29–36) (`#203B34`) |
| `book_leather_atlas`, `book_paper_edges` | Kitap cilt/kenar detayı |

## 2. Portreler — `assets/library/portraits/`

Tam olarak **36 dosya**, sultan kodlarıyla:

```
assets/library/portraits/01.jpg   (Osman Gazi)
assets/library/portraits/02.jpg   (Orhan Gazi)
...
assets/library/portraits/36.jpg   (VI. Mehmed Vahdeddin)
```

- En-boy oranı korunarak `max 1.65 × 2.25 m` içine sığdırılır; altın
  çerçeve görsele göre kurulur; görsel üstüne yazı yazılmaz; bronz plaka
  çerçevenin 0.20 m altına konur.
- Dosya yoksa parşömen + altın bordürlü levha görünür (sahte insan/
  silüet/büst çizilmez).

## 3. Müzik ve efektler

```
assets/library/music/*.ogg | *.mp3 | *.wav   (loop + 1.5 sn crossfade)
assets/library/sfx/*.ogg | *.mp3 | *.wav     (Pomodoro bitişi vb.)
```

Boşsa sessiz kalınır (sıfır hata/popup).

## 4. 3D modeller — `assets/library/` (`environment/`, `furniture/`, `props/`)

Dosya adına slot anahtar kelimesi yazın (ör. `desk.glb`). Aranan slotlar:

**Mimari:** `wall`, `arch`, `pillar`/`column`, `floor`, `ceiling`/`vault`,
`door`/`double_door`, `window`, `fireplace`, `curtain`, `rug`/`carpet`,
`pedestal`.

**Çalışma Odası:** `desk`, `office_chair`, `armchair`, `sofa`/`chesterfield`,
`ottoman`, `coffee_table`, `round_table`, `end_table`, `credenza`/`console`,
`bookshelf`/`bookcase`, `table_lamp`, `floor_lamp`, `wall_sconce`,
`chandelier`, `book`, `open_book`, `globe`, `inkwell`, `bowl`, `tray`,
`frame`, `statue`/`bust`, `firewood_rack`, `basket`.

**Osmanlı eserleri (14 slot):** `kilic_kalkan_migfer`, `sahi_topu`,
`fetih_haritasi`, `kadirga_maketi`, `usturlap`, `iznik_cini_panosu`,
`kulliye_kubbe_maketi`, `ferman_rahlesi`, `dunya_kuresi`, `nisan_kutusu`,
`divit_takimi`, `matbaa_baski`, `hilafet_sancagi`, `hat_levhasi`.

- Model ters/90° dönük gelirse `data/asset_map.json` → `front_yaw_deg`
  alanına slot için derece yazın (ör. `"desk": 90`).
- `.fbx`/`.blend` eklenirse Blender CLI ile `.glb`'ye çevirin
  (bu ortamda Blender yoktu); `.glb` olmadan ilkel obje konulmaz.
- Model yoksa: düşük profilli kaide + "Model Bekleniyor: <slot>" etiketi
  görünür; bu liste güncellenmelidir.

## 5. Kontrol listesi (dosyaları ekledikten sonra)

- [ ] `textures_manifest.json` + slot dokuları eklendi
- [ ] `portraits/01.jpg` … `36.jpg` eklendi
- [ ] `music/` + `sfx/` eklendi (opsiyonel)
- [ ] Mobilya `.glb` dosyaları slot adlarıyla eklendi
- [ ] 14 Osmanlı eseri `.glb` dosyaları eklendi
- [ ] Godot 4.x'te `godot --headless --import --quit` + BuildScenes +
      tekrar import + otomatik sahne testi çalıştırıldı
