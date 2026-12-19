# Osmanlı Hafıza Sarayı — Proje Durumu

Godot 4.x (GDScript) 3D müze / hafıza sarayı. Fotogerçekçi sinematik
sıcak–soğuk aydınlatma. Proje **sıfırdan, kalıcı `.tscn` sahneleriyle**
kuruldu; boş sahnede `_ready()` ile kurulum yoktur.

## Görsel referans

Kullanıcı tarafından yüklenen tek dosya `assets/reference/study_room_reference.png`:
şömineli, koyu ahşap kirişli sıcak çalışma odası; sol tarafta pencere ve
chesterfield kanepe, merkezde desenli halı, şömine ve abajur. Bu görsel
oyun içine düz arka plan/texture olarak konmadı; sahne kompozisyonu ve
ışık tonu için referans alındı. Çalışma odasındaki chesterfield koltuk
referanstaki gibi sol tarafa taşındı; sıcak şömine/abajur, koyu ahşap ve
kırmızı-kahverengi halı yönü korundu. Gerçek model ve dokular henüz
yüklenmemiş; `EKSIK_MODELLER.md` fallback listesini açıklar.

## Açılış

1. Godot 4.x açın (Forward+ önerilir; yoksa Compatibility'ye düşer, bkz. aşağıda).
2. Ana sahne: `res://scenes/Main.tscn` (otomatik açılır).
3. İlk sahne `GrandStudyRoom.tscn` güvenli yükleyiciyle açılır.

## Kontroller

| Tuş | İşlev |
|---|---|
| W A S D | Hareket |
| Shift | Hızlı yürüme |
| Fare | Bakış |
| E | Etkileşim (≤ 3.5 m, nokta imleç + `[E] <Eylem>`) |
| Tab | Sultan İndeksi / Hızlı Geçiş (36 padişah + Çalışma Odası) |
| Q | Quiz |
| T | Zaman/Işık döngüsü (Akşam/Şömine → Gece → Sabah → Gündüz) |
| M | Sessiz |
| Esc | Paneli kapat / Duraklatma ve Ayarlar |

## Sahne ve script haritası

```
scenes/
  Main.tscn              Kök: CurrentScene + Player + FadeLayer (0.35 sn) + Vignette + UI
  GrandStudyRoom.tscn    Ana Çalışma Odası (kalıcı: mimari, ışık, çarpışma)
  SultanCorridor.tscn    36 odacıklı müze koridoru (kalıcı)
  Player.tscn            CharacterBody3D (Layer 3→1) + Camera + RayCast (Layer 1+2)
  UI.tscn                HUD, İndeks, Quiz, Masa/Pomodoro, Loci, Duraklatma/Ayarlar
scripts/
  autoload/  MaterialLibrary, AssetCatalog, LociManager, AudioManager,
             DayNightController, GameManager (sırayla)
  builders/  ModelLoader (güvenli .glb yükleme), BuildScenes (diske .tscn yazar)
  vfx/       FireplaceFire (4 katmanlı GPUParticles3D ateş + titreşen ışık)
  player/    PlayerController (WASD, Shift, fare, E, Y<-2.0 kurtarma)
  interactables/ Interactable (anchor_id, label, type, trigger())
  ui/        UIController (Türkçe arayüz)
  rooms/     StudyRoomSetup, CorridorSetup (yalnızca .glb/portre yerleştirir)
  Main.gd    İlk sahneyi güvenli yükler
data/        sultans.json (36 padişah), asset_map.json (otomatik üretilir)
tools/       generate_scenes.py (.tscn üretici), validate.py (statik doğrulama)
```

## Işık ve atmosfer kilidi (uygulanan değerler)

- Sıcak–soğuk kontrast: pencereden çivit-lacivert ay ışığı (`#4B74B8`,
  SpotLight3D, energy 0.90, gölgeli) + şömine (`#FF852B`), abajur
  (`#FFB562`), avize/aplik (`#FFA84E`).
- Düz/gri aydınlatma yok: `ambient_light_source = COLOR`,
  `ambient_light_color = #181C28`, `ambient_light_energy = 0.08`.
  Beyaz DirectionalLight yoktur (gündüz önayarı hariç, 0.80).
- `omni_attenuation = 1.8`; gölgeli ışıklar yalnızca: şömine, konsol
  abajuru, ana avize (ChandFront), pencere ay ışığı. Diğerleri gölgesiz.
- Renderer: `forward_plus`, MSAA 2x. WorldEnvironment: ACES,
  exposure 1.0, white 5.5; SSAO (0.85/1.85/1.5); SSIL açık; SDFGI açık
  (Yüksek); glow kontrollü (0.42/0.08/1.15, ADDITIVE); adjustment
  (1.07/1.08/1.0). ReflectionProbe her iki sahnede de var.
- Vignette: UI panelinin altında, etkileşimsiz (CanvasLayer 1 < UI 5 < Fade 10).

## Mimari (kalıcı `.tscn` içinde)

- Çalışma Odası: çift zemin (üst Y=0.0), 10×13 m iç ölçü, tonozlu tavan
  (tepe 5.8 m, iki eğimli panel + 7 ahşap kiriş), lambri + süpürgelik,
  girintili şömine ocağı + raf, çok bölmeli pencereler (pervaz + yansımalı
  cam + alacakaranlık arka planı + perde), 8.6×11.8 halı.
- Koridor: tek parça güvenlik zemini (18.4×250 m), 6.4 m genişlik,
  5.6 m yükseklik, 36 odacık (6×5×6 m, 0.8 m bölme duvarı), giriş kemeri
  3.4×3.8 m, 5 dönem PBR teması, yolluk, 36 portre + 72 eser kaidesi.
- Mobilya/kaideler: Layer 1 `StaticBody3D` çarpışmalıdır. **İlkel
  kutu/silindir/küre mobilya yoktur** — `.glb` yoksa düşük profilli müze
  kaidesi + `Marker3D` + "Model Bekleniyor: <slot>" etiketi.

## PBR dokular (`textures_manifest.json`)

Beklenen yol: `res://assets/library/textures/textures_manifest.json`.
Şu an **yoktur** (Senaryo A) — proje NoiseTexture2D bump + sıcak mat renk
fallback ile çalışır. Manifest eklendiğinde kod değiştirmeden algılanır.

Beklenen format (tolerant parser; aşağıdaki varyantların hepsi çalışır):

```json
{
  "wall_wooden_planks": {
    "albedo": "wall_wooden_planks/albedo.jpg",
    "normal": "wall_wooden_planks/normal.jpg",
    "roughness": "wall_wooden_planks/roughness.jpg",
    "albedo_color_tint": "#6B4A2F"
  },
  "wood_floor_parquet": { "albedo": "wood_floor_parquet/albedo.jpg" }
}
```

Göreli yollar `res://assets/library/textures/` tabanıyla birleşir.
Slot bazlı özel ayarlar `MaterialLibrary.gd` içinde uygulanır
(roughness aralıkları, clearcoat, triplanar UV ölçekleri, metalik vb.).

**`wall_wooden_planks` normal notu:** manifestteki `normal_convention`
`"unverified_check_in_godot"` işaretlidir. Kabartma ters görünürse
Ayarlar → "Duvar Normal Y Çevir" anahtarıyla (veya
`user://settings.json` → `invert_normal_y`) tek tıkla yeşil kanal ters
çevrilir; kod değişikliği gerekmez.

## Asset kütüphanesi

`res://assets/library/` (`environment/`, `furniture/`, `props/`,
`portraits/`, `music/`, `sfx/`) açılışta ve sahne geçişinde taranır.
Modeller TR+EN anahtar kelimelerle slotlara eşleşir; `front_yaw_deg`
ile ters/90° dönük modeller düzeltilir. `.fbx`/`.blend` varsa Blender CLI
ile `.glb`'ye çevrilir (Blender yoksa kullanılmaz, raporlanır).
Ayrıntılar: `EKSIK_MODELLER.md`.

## Loci, Quiz, Ses, Ayarlar

- 109 Loci noktası (`study_niche_L2` + 36×3), `user://loci_save.json`.
  Leitner: Tekrar 1g, Zor ×1.3, Biliyorum 1→3→7→14→30g. 3D durum
  lambaları: gri=boş, amber=atandı, zümrüt=öğrenildi.
- Ses: `music/` + `sfx/` taranır; varsa loop + 1.5 sn crossfade.
  Yoksa sessiz (sıfır hata/popup); Pomodoro'da görsel bildirim.
- Ayarlar: `user://settings.json` (hassasiyet, FOV, sesler, kalite,
  zaman önayarı, normal çevir, kayıt sıfırlama/dışa aktarma).

## Boşluğa düşme ve kilit koruması

1. Sahne geçişi öncesi hedef sahnede Layer 1 zemin doğrulanır; bozuksa
   geçiş iptal + Türkçe uyarı.
2. Spawn/ışınlamada Y+1.5 → −4.0 Layer 1 raycast; yoksa yedek SpawnPoint.
3. `Y < −2.0` → anında SpawnPoint'e dönüş + velocity sıfırlama.
4. Kapı Area3D 1.5 sn cooldown; spawnlar kapıdan ≥ 1.8 m uzakta.

## Builder ve doğrulama

```bash
# .tscn dosyalarını yeniden üret (dağıtılanlarla aynı koordinatlar):
python3 tools/generate_scenes.py
# veya Godot içinde:
godot --headless --script res://scripts/builders/BuildScenes.gd
# Statik doğrulama (Godot CLI yokken):
python3 tools/validate.py
```

## Bilinen durumlar ve sapmalar (gizlenmeden)

1. **Godot CLI bu ortamda yok** (Senaryo L): `godot --headless --import`,
   BuildScenes çalıştırma ve otomatik sahne testi yapılamadı. Yerine
   `tools/validate.py` statik doğrulaması çalıştı: **0 hata** (JSON,
   .tscn referans/parent/load_steps, GDScript `$` yolları, `res://`
   yolları, project.godot). Godot 4.x'te açıp headless testin tekrarı
   önerilir.
2. **`textures_manifest.json` yok** (Senaryo A): tüm mimari/ışık/UI/Loci
   fallback ile çalışır. Beklenen yol yukarıda.
3. **`.glb` / portre / müzik yok** (Senaryo B): kaide/parşömen fallback;
   Roblox obje yoktur. Tam liste `EKSIK_MODELLER.md`.
4. **Şömine üstü tablo Z:** spec `[0, 2.48, -5.98]` şömine gövdesinin
   içinde kalıyordu (ön yüz −5.575); görünmesi için **Z = −5.52** kullanıldı.
5. **Tavan:** tonozlu inşa edildi (tepe 5.8 m); avize Y=3.85 ve pencere
   (sill 0.70, yükseklik 3.00) spec değerleriyle korundu.
6. **Ek scriptler:** spec listesinde olmayan `scripts/Main.gd`,
   `scripts/rooms/StudyRoomSetup.gd`, `scripts/rooms/CorridorSetup.gd`
   mimari gereği eklendi (sahneler kalıcıdır; bu scriptler yalnızca
   kullanıcı `.glb`/portrelerini yerleştirir).
7. **Koridor ışık optimizasyonu:** 12 koridor ışığı (her 3. ışık gölgeli)
   + odacık başına 1 gölgesiz ışık (Senaryo N).
8. **`pillow_damask` / `corridor_carpet_runner`:** eksik normal/roughness
   haritasında hata üretilmez; güvenli sabit PBR değerleri kullanılır.
9. **Vulkan/Forward+ yoksa** (Senaryo J): Compatibility'ye düşülür;
   SDFGI/SSIL kapanır ve konsola açıkça loglanır.
10. **`.fbx`/`.blend`:** bu ortamda Blender CLI da yok (Senaryo D);
    kullanıcı dosyaları eklerse `EKSIK_MODELLER.md`'deki talimata göre
    `.glb`'ye çevrilmelidir.
11. **Çoklu kit `.glb`:** alt meshler `ModelLoader.list_submeshes()` ile
    ayrıştırılabilir; bağıl yollar bozulmaz (Senaryo C).
12. **Bozuk ölçek/origin:** uniform AABB ölçekleme + `min_y = 0.0`
    düzeltir (Senaryo E).
