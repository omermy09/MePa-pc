# ATTRIBUTION / LISANS KAYDI

Bu klasördeki PBR doku seti "Osmanlı Hafıza Sarayı" projesi için hazırlanmıştır.
Hedef: Godot 4.x es://assets/library/textures/ altına taşınabilir yapı.

## Özet
- Toplam slot: 22
- Online indirilen (Poly Haven CC0): 10 slot
- Mevcut kullanıcı varlığı (yerel zip'ten çıkarıldı): 1 slot (wall_wooden_planks)
- .NET prosedürel üretilen (PowerShell 5.1 + System.Drawing, 0 MB indirme): 10 slot
- Yerel kopya + tint: 1 slot (emerald_plaster_late, plaster_vault_warm kopyası)
- Toplam indirilen doku verisi (Poly Haven 1K JPG haritaları): ~16.38 MB
- 200 MB kota aşılmadı.

## CC0 / Kaynaklar (İndirilenler)

### Poly Haven (CC0)
Tüm Poly Haven dokuları CC0 lisanslıdır: https://polyhaven.com/license

1. **Dark Wood** (dark_wood) -> walnut_panel_dark/
   - https://polyhaven.com/a/dark_wood
   - Dosyalar: diff/nor_gl/rough/ao (1K JPG)
2. **Wood Table 001** (wood_table_001) -> walnut_tabletop/
   - https://polyhaven.com/a/wood_table_001
   - Dosyalar: diff/nor_gl/rough/ao (1K JPG)
3. **Herringbone Parquet** (herringbone_parquet) -> wood_floor_parquet/
   - https://polyhaven.com/a/herringbone_parquet
   - Dosyalar: diff/nor_gl/rough/ao (1K JPG)
4. **Beige Wall 001** (eige_wall_001) -> plaster_vault_warm/
   - https://polyhaven.com/a/beige_wall_001
   - Dosyalar: diff/nor_gl/rough/ao (1K JPG)
5. **Slate Floor** (slate_floor) -> slate_stone_fireplace/
   - https://polyhaven.com/a/slate_floor
   - Dosyalar: diff/nor_gl/rough/ao (1K JPG)
6. **Fabric Leather 02** (abric_leather_02) -> leather_cognac/
   - https://polyhaven.com/a/fabric_leather_02
   - Dosyalar: diff/nor_gl/rough/ao (1K JPG)
7. **Brown Leather** (rown_leather) -> leather_espresso/
   - https://polyhaven.com/a/brown_leather
   - Dosyalar: diff/nor_gl/rough/ao (1K JPG)
8. **Sandstone Blocks 05** (sandstone_blocks_05) -> sandstone_kurulus/
   - https://polyhaven.com/a/sandstone_blocks_05
   - Dosyalar: diff/nor_gl/rough/ao (1K JPG)
9. **Marble 01** (marble_01) -> marble_cream_baroque/
   - https://polyhaven.com/a/marble_01
   - Dosyalar: diff/nor_gl/rough/ao (1K JPG)
10. **Grey Cartago 03** (grey_cartago_03) -> marble_dark_bronze/
    - https://polyhaven.com/a/grey_cartago_03
    - Dosyalar: diff/nor_gl/rough/ao (1K JPG)

## Mevcut Kullanıcı Varlığı (İndirilmedi)
- **wall_wooden_planks**: C:\Users\Ömer\Desktop\Rastgele Dosyalar\modeller\wooden_planks_wall.zip içinden gerekli 1K haritalar çıkarıldı (orijinal zip korunmuştur). Zip içi kaynak kimliği: wczjegqs / "Wooden_Planks" (Quixel-style adlandırma). Lisans bu araç tarafından yeniden doğrulanmadı; orijinal paket kullanıcıya aittir.

## Prosedürel / Yerel Üretim (CC0 - bu proje için üretildi)
Aşağıdaki slotlar Python/Pillow olmadan, PowerShell 5.1 + .NET System.Drawing ile 0 MB indirme ile üretildi:
- ook_leather_atlas (albedo/normal_gl/roughness)
- ook_paper_edges (albedo/normal_gl/roughness)
- ug_persian (albedo/normal_gl/roughness)
- curtain_taupe (albedo/normal_gl/roughness)
- pillow_damask (albedo/normal_gl/roughness)
- rass_antique (albedo/normal_gl/roughness/metallic)
- iron_blackened (albedo/normal_gl/roughness/metallic)
- gilt_frame (albedo/normal_gl/roughness/metallic)
- iznik_tile (albedo/normal_gl/roughness)
- corridor_carpet_runner (albedo/normal_gl/roughness)

Yerel kopya:
- emerald_plaster_late: plaster_vault_warm (CC0 Poly Haven beige_wall_001) haritalarının yerel kopyası; renk Godot lbedo_color_tint ile zümrüte çevrilir.

## Notlar
- wall_wooden_planks/normal_gl.jpg: Kaynak dosya adı yalnızca Normal idi (DX/GL eki yok). DX/GL dönüşümü uygulanmadı; Godot'ta ters görünürse normal Y kanalı kontrol edilmelidir. Manifestte 
ormal_convention: unverified_check_in_godot olarak işaretlendi.
- iznik_tile: Otomatik kenar farkı kontrolünde tileable uyarısı verildi (	ileable_warning: true); Godot'ta seam kontrolü önerilir.
- wood_floor_parquet: Ortalama renk referans cevizden daha açık/sarı; manifestte koyulaştırıcı lbedo_color_tint önerildi.
- marble_dark_bronze: Kaynak (grey_cartago_03) gri tonlu; manifestte sıcak koyu bronz tint önerildi.
## Ek Güncelleme (Slot Tamamlama)

11. **Velour Velvet** (elour_velvet) -> curtain_taupe/
    - https://polyhaven.com/a/velour_velvet
    - Lisans: CC0 (Poly Haven)
    - Dosyalar: diff/nor_gl/rough/ao (1K JPG)

12. **Gfp-golden-chinese-fabric-texture.jpg** -> pillow_damask/ (albedo only)
    - https://commons.wikimedia.org/wiki/File:Gfp-golden-chinese-fabric-texture.jpg
    - Lisans: Public Domain (Wikimedia Commons / GFP)
    - Dosya: 1024px thumbnail albedo.jpg

### Önceki değişim turunda eklenenler
- Metal048A (ambientCG, CC0) -> gilt_frame
- Metal052C (ambientCG, CC0) -> iron_blackened
- Metal034 (ambientCG, CC0) -> brass_antique
- Marble006 (ambientCG, CC0) -> marble_dark_bronze
- white_stucco (Poly Haven, CC0) -> plaster_vault_warm
- emerald_plaster_late = plaster_vault_warm kopyası + tint
- "Unknown, Turkey, 1560 - Iznik Tile - Google Art Project.jpg" (Wikimedia Commons, PD-old artwork) -> iznik_tile (albedo + türetilmiş normal/roughness)
- "Small pattern Holbein carpet Anatolia 16th century.jpg" (Wikimedia Commons, PD) -> rug_persian (albedo + türetilmiş normal/roughness)
- Carpet015 (ambientCG, CC0) -> corridor_carpet_runner