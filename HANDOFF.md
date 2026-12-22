# HANDOFF — MePa-pc (Osmanlı Hafıza Sarayı) · Tur 4 düzeltmeleri

Tarih: 22 Aralık 2026 · Godot **4.2.stable.official.46dc27791** · HEAD: `7442c99` (bu çalışma yeni commit'te; **push YAPILMADI**).

Teslim klasörü: `C:\Users\Ömer\Desktop\mepa_fix_v3\` — 22 GPU karesi (JPG 1600×900) + `_ilerleme.log`.
Son doğrulama kaydı: `%TEMP%\opencode\v4_rig7.log` (temiz; 0 SCRIPT ERROR / 0 ERROR / 0 WARNING).

---

## 1. Düzeltilen kusurlar ve kök nedenleri

| # | Kusur | Kök neden (tek satır) | Düzeltme |
|---|---|---|---|
| 1 | `E` etkileşimi ölü | `--headless --script` altında autoload kimlikleri (`GameManager`) derlenmiyordu → `Interactable.set("anchor_id", …)` sessizce no-op kalıyordu | `Interactable.gd` GameManager'ı çalışma anında `Engine.get_main_loop()` ile çözüyor; `.tscn`'e `anchor_id`/`interact_type` yazıldı (oda 5×2, koridor 109×2 alan) |
| 2 | `Esc` menüsünde `Oyundan Çık` yok | UI elle bakımlıydı; çıkış düğmesi `UI.tscn`'de yoktu | `UI.tscn`'e `ExitGameButton` ("Oyundan Çık") + `UIController._exit_game()`; `open_pause()` odadaki `QuitButton`'ı gizler |
| 3 | Güney kapı / lambri z-fighting, moiré, parlama | Per-mesh UV1 yeniden ölçekleme (triplanar yerine) doku tekrarını yüzeyle hizasız bırakıyordu; lambriler duvar düzleminden kaymıştı; pürüzlü olmayan parlak yüzeyler | `MaterialLibrary.WORLD_TRIPLANAR_SLOTS` ile per-mesh UV ölçekleme kapatıldı, slot roughness/specular ayarları (walnut 0.80/0.16/0.50, slate 0.88/0.16/0.52, curtain 0.90/0.09); lambriler duvar düzlemine ortalandı + `WainscotRail*` bantları |
| 4 | Bacada taş derzleri, köşe z-fight'ı, çerçeve lekesi, kiriş taşması | Kirişler 10.06 / kaburgalar 13.06'da duvardan taşıyordu; `FireLintel` 2.66'ya oturmuyordu; `gilt_frame` ayna metalikliğindeydi (0.92) | Kiriş 10.06 / kaburga 13.06; `FireLintel` 2.66; `pbr_slot=gilt_frame` (metallic 0.22 / rough 0.72 / spec 0.20) |
| 5 | Şömine tablosu boş krem dikdörtgen + parlak leke | **İki ayrı neden:** (a) "kademeli çerçeve" iç içe DOLU üç kutuydu, en öndeki kutu tuvali tamamen kapatıyordu; (b) `FireplaceWash` omni ışığı (0, 1.95, −4.45) tam tablonun alt kenarı hizasında ve duvara 1 m uzaklıktaydı → çerçevenin alt ortasında yuvarlak beyaz leke (`PaintingLight` kapatılarak kanıtlandı) | Çerçeve `_picture_frame()` ile 4 çubuklu gerçek HALKA (iç açıklık tuvalden 1–2 cm küçük, tuval kenara 1–2 cm biner); `FireplaceWash` → (0, 2.30, −3.95) enerji 0.5 / menzil 6.0 / atten 1.4; `PaintingLight` E 0.50 / 45° / 4.0 m, tepe noktası tuvalin ortasına yönlendirildi |
| 6 | Perde–denizlik çakışması | Denizlik derinliği 0.30 m + perde kıvrımları pencere hizasındaydı | `Sill` 0.30 m derinlik, lokal −0.07; perde kıvrımları 20 segment, z −6.18 + korniş/çubuk/finial |
| 7 | Kütük gibi kitaplar | Düz kutu sırtlar (tek renk, doku yok) | Çalışma anında üretilen 1024² sırt atlası (`textures_extra/book_spines_atlas.png`, gitignore'lu) + 12 paylaşımlı malzeme + varyant başına `MultiMesh` (birim BoxMesh, `mm.mesh`); yığın kitap kapakları da atlası kullanır |
| 8 | Aplikler 90° yan dönük | Geometri `facing` ile aynalandığı yetmiyormuş gibi düğüm de `90*facing` döndürülüyordu (çift dönüş) | Düğüm dönüşü kaldırıldı; `_sconce()` 24 segmentli pirinç kandil + kendi `LampLight` (0.85 / 5.8 m, kehribar küre α0.34 em 0.58) ile yeniden yazıldı, `meta "faces"` eklendi |
| 9 | Avizeler donuk, aşırı bloom | Marker'lar y=3.36'da değildi; roset + `MainLight` `FallbackBody` içindeydi (`ModelLoader` onu gizliyordu); akşam preset'i `_environment()` değerlerini eziyordu | Marker'lar 3.36; roset + `MainLight` gizlenmeyen `ChandelierMount`'a taşındı; `DayNightController` akşam preset'i builder ile eşitlendi (0.36,0.31,0.28 / exp 1.24 / glow 1.6, 0.18 / white 1.85); ortam ışığı artık Environment başına çarpan (`_ambient_with_base`), koridor tabanı 0.44 |
| 10 | Şömine içi / alev | Ocak içi düz koyu; alevler karışım modu ve ölçek fazla | `StudyRoomSetup._tune_fireplace()` (ertelenmiş, parça başına `.duplicate()`, world triplanar 0.24, ton ×0.76/0.75/0.74 + isim başına jitter, iç yüzey (0.14,0.11,0.09)/0.95/0.10 + 128² prosedürel tuğla normal 0.60); `FireplaceFire.gd` alev MIX, ölçek 0.62–0.85, kor emisyonu 0.40±0.05 |
| 11 | `Camera3D.near` geçersiz | — | 0.080 (hedef 0.05–0.10) |
| 12 | Dummy renderer `mesh_get_surface_count` hatası | Dummy mesh'te yüzey sayısı sorgulanamıyor | `_surface_count()` yardımcısı |

**Korunanlar (dokunulmadı):** `data/sultans.json`, `assets/library/textures/textures_manifest.json`, `ATTRIBUTION.md` (portre klasöründe — `git diff` boş), 36 açık padişah nişi, kapalı koridor uçları, düz kasetli tavan, balıksırtı parke, Türkçe HUD, `SHOW_PLACEHOLDER_LABELS = false`, İstanbul yağlıboya tablosunun yönü/dokusu.
*(Not: `portraits/ATTRIBUTION.md` ve portre JPG'leri daha önce hiç commit edilmemişti; bu commit'te `assets/library/portraits/` ile birlikte ilk kez izlenir. İçerik değiştirilmedi.)*

---

## 2. Motor (Godot 4.2 build) sınırları — uygulanamayan spec maddeleri

Bu binary'de aşağıdakiler **yok** (probe ile hem vulkan hem opengl3'te doğrulandı; korumasız atama `_environment()`'i iptal edip sahneyi `Environment = Nil` ile yazıyordu — gerçek bir kök nedendi):

- `Environment.vignette` / `vignette_enabled` → vinyet uygulanamadı (kod `if "x" in env` korumalı).
- `Environment.dof_*` ve `CameraAttributesPhysical.dof_*` (CAP_COUNT 27) → alan derinliği uygulanamadı.
- `BaseMaterial3D.normal_texture_filter` → yok; `MaterialLibrary` ve `StudyRoomSetup`'tan çıkarıldı.

**Spec çelişkisi:** "Tablo şömine rafının 0.18–0.25 m üzerinde" — tablo 0.16 m indirildi; bu mesafeyle rafın 0.18–0.25 m üstüne çıkmak mümkün değil (tablo üst kenarı rafın ancak ~0.1 m üstünde), bu yüzden 0.18–0.25 değeri uygulanmadı, 0.16 m indirme korundu.

**Bilinen / bilgi:** Koridor duvarlarında (niş içleri dahil, ör. `09_koridor_sag_nis_ic.jpg`) eski "parlama" azaldı ama tamamen gitmedi — `wall_wooden_planks` roughness 0.82 / spec 0.14 ile sınırda kalan yüzey parıltısı; bu turda ek değişiklik yapılmadı.

---

## 3. Varlık notları

| Varlık | Durum | Yedek |
|---|---|---|
| `assets/library/textures/rug_persian/albedo.jpg` | **Önceki turdan** değişmiş (1.13 MB → 1.70 MB, leke temizliği); bu turda dokunulmadı | `C:\Users\Public\mepa_rug\albedo_original.jpg` |
| `assets/library/portraits/19.jpg` | Paletli (8bpp indeksli) JPEG Godot çözemiyordu ("Failed to load image. Error 16"); yerinde baseline JFIF 24bpp RGB'ye yeniden kodlandı, **içerik aynı** | `C:\Users\Public\mepa_portraits\19_orijinal.jpg` |
| `assets/library/textures_extra/book_spines_atlas.png` | Üretilen atlas; `.gitignore`'da, çalışma anında üretiliyor | — |
| `assets/library/portraits/` (36 Wikimedia + `istanbul_view.jpg` + `ATTRIBUTION.md`) | Bu commit'le ilk kez izleniyor (~11.8 MB JPG) | — |

---

## 4. Doğrulama (son rig: `v4_rig7.log`, GPU 1600×900, `hata: 0`)

| Kontrol | Sonuç |
|---|---|
| SCRIPT ERROR / ERROR / WARNING | **0 / 0 / 0** |
| `true_orphan_shapes` | Oda 0 · Koridor 0 |
| Çakışmasız gövde / malzemesiz primitive | 0 / 0 (her iki sahne) |
| `Camera3D.near` | 0.080 → PASS (iki sahne) |
| Aplik yönü | kol-gövde 6/6, duvar içi 6/6 → **%100** PASS |
| Perde–denizlik çakışması | 0 (denizlik 2, perde parça 8) PASS |
| Avize | mount 2 · MainLight 2 · aktif 2 (enerji 2.20) PASS |
| `E` güney kapı (oda→koridor) | PASS |
| `E` kuzey kapı (koridor→oda) | PASS |
| `E` oda dışı etkileşim (loci→panel) | PASS |
| Esc menü "Oyundan Çık" | PASS (`gorunur=true`, 1 press bağlantısı) |
| Koridor uçları kapalı | 5/5 PASS |
| Niş / odacık | 36/36 tam (zemin, arka duvar, bölme eksik 0) |
| Zemin / tavan kaçağı | 0 / 0 (her iki sahne) |
| Etkileşimli `anchor_id` dolu | Oda 5/5 · Koridor 109/109 (kapı 1 + loci 108) |
| FPS — çalışma odası (60 kare) | ort **144.0**, min **144.0** |
| FPS — koridor (60 kare) | ort **90.3**, min **82.0** |
| Düğüm sayısı | Oda 851 (mes 406, ışık 16, bookrows 9) · Koridor 4354 (mesh 2612, ışık 130) |
| Ekran görüntüsü | **22** |

FXAA/V-Sync etkisi FPS'in oda 144'te sabitlenmesi (monitör tavanı) olabilir.

### Kareler (`C:\Users\Ömer\Desktop\mepa_fix_v3\`)

```
01_oda_genel            02_somine_ates          03_somine_yakindan      04_kitaplik_dogu
05_kitaplik_bati        06_tavan_kaset          07_oda_guney_kapisi     08_koridor_ileri
09_koridor_sag_nis_ic   10_koridor_sol_nis_ic   11_nis_agzi_koridordan  12_koridor_uk_duvar
13_koridor_giris_kapisi 14_somine_ocak_gozu     15_koridor_kuzey_kapi   16_nis_agzi_carpraz
17_kitaplik_yan_aci     18_oda_sol_kose_ustten  19_pencere_dis_gece     20_koridor_baslangic_kapisi
21_koridor_uzak_bitis   22_nis_eser_yakin
```

Görsel inceleme: `03` (tablo artık Aivazovsky İstanbul + kademeli çerçeve, leke yok), `02`, `14` (ocak içi), `18` (kiriş/kaburga hizası, kitaplar, avize, aplik), `04`, `06`, `08`, `21` (koridor uçları kapalı, düz kasetli tavan), `09`, `22` (niş içi) kontrol edildi.

---

## 5. Yeniden üretme

```powershell
$exe = "$env:USERPROFILE\Desktop\godot\Godot_v4.2-stable_win64_console.exe"
# 1) Sahneleri üret
& $exe --path . --headless --script res://scripts/builders/BuildScenes.gd 2>&1 | Out-File "$env:TEMP\opencode\build.log" -Encoding utf8
# 2) İçe aktarma (--import ÇALIŞMIYOR; bu yolu kullan)
& $exe --path . --headless --editor --quit 2>&1 | Out-File "$env:TEMP\opencode\import.log" -Encoding utf8
# 3) Doğrulama + yakalama (~52 s, 22 kare)
$env:MEPA_CAPTURE = "C:\Users\Ömer\Desktop\mepa_fix_v3"
& $exe --path . res://scenes/Main.tscn 2>&1 | Out-File "$env:TEMP\opencode\rig.log" -Encoding utf8
rg -n "CHECK|OZET|hata:" "$env:TEMP\opencode\rig.log"
```

Düzenleme sonrası hızlı sözdizimi: `& $exe --headless --path . --check-only --script res://…`.
Not: PowerShell 5.1 yönlendirilmiş Godot çıktısında Türkçe karakterleri bozar (`'Oyundan Ã²k'`); metin doğrulaması `UI.tscn` dosyasından yapılmalı.

---

## 6. Temizlik / silinebilir dosyalar

**Bilerek silinmedi** (istenirse kaldırılabilir, repo dışı):
- `C:\Users\Public\mepa_tur1` … `mepa_tur26`, `mepa_dump`, `mepa_final`, `mepa_final2`, `mepa_final3`, `mepa_final4`, `mepa_gem`, `mepa_light_test`, `mepa_perfA`, `mepa_perfB` — eski döküm klasörleri.
- `C:\Users\Public\mepa_portraits\` ve `C:\Users\Public\mepa_rug\` — **yedekler; silmeyin** (Bölüm 3).
- `%TEMP%\opencode\v4_*.log` — tur geçici logları.
- `scripts/tools/DiagTmp.gd` ve `scripts/tmp_probe_env.gd` silindi.

**Bilinen gürültü (zararsız):** `--headless --script` altında `CorridorSetup.gd:30` `LociManager` uyarısı; dummy renderer'da `Parameter "m" is null. at: mesh_get_surface_count` (GPU rig loglarında 0).
