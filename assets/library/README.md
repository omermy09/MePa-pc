# Asset Library (kullanıcı dosyaları)

Bu klasör şu an **boştur**. Proje, dosyalar olmadan da sıfır hata ile açılır
(sıcak mat renk + NoiseTexture2D fallback). Dosyaları eklediğinizde kod
değiştirmeden otomatik algılanır.

Beklenen yapı:

```
assets/library/
  textures/textures_manifest.json   # PBR doku manifesti (bkz. PROJE_DURUMU.md)
  textures/<slot>/albedo.jpg ...    # manifestteki göreli yollar
  environment/  furniture/  props/  # .glb / .gltf modeller
  portraits/01.jpg .. 36.jpg        # 36 padişah portresi
  music/  sfx/                      # .ogg / .mp3 / .wav
```

- Modeller: dosya adına slot anahtar kelimesi yazın (ör. `desk.glb`,
  `armchair.glb`, `kilic_kalkan_migfer.glb`). AssetCatalog TR+EN anahtar
  kelimelerle eşleştirir.
- Portreler: tam olarak `01.jpg` .. `36.jpg` (sultan kodları).
- Müzik: `.ogg`/`.mp3`/`.wav` dosyaları `music/` altına; efektler `sfx/` altına.

Eksik slotların tam listesi için `EKSIK_MODELLER.md` dosyasına bakın.
