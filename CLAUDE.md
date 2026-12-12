# Rehber MBSTS — çalışma notları

- Flutter uygulaması; `android/` klasörü derlemede `flutter create` + `tool/patch_android.py` ile oluşturulur (depoda yok).
- Yerelde Flutter yok: kod kontrolü ve testler GitHub Actions'ta (`.github/workflows/apk.yml`) çalışır. Push'tan sonra Actions sonucunu takip et.
- İmza anahtarı `tool/rehber.keystore` (şifre rehber2026). ASLA değiştirme/silme; yoksa telefonda güncelleme üstüne kurulmaz.
- İçerik kaynağı `content/*.txt`; değişiklikten sonra mutlaka `python3 tool/build_content.py` çalıştır (JSON üretir + bağlantı doğrular). Üretilen `assets/content/*.json` da commit edilir.
- Şemalar `assets/sema/*.png` (çalışma PDF'inden alınmış görseller).
- Kullanıcı verisi telefonda `rehber_veri.json` + `gorseller/` klasöründe; veri biçimini değiştirirsen eski veriyi okuyabilmeye dikkat et.
- Kullanıcıyla Türkçe konuş; kullanıcı Samsung S25 kullanıyor, APK'yı Releases sayfasından indiriyor.
- Özetler kaynak kitaplardan kopyalanmaz; kendi cümlelerimizle yazılır.
- Tablolar bölümü: `content/tablolar/*.txt` (DKAB ÖABT görsellerinden yazıya aktarılan tablolar; `@tablo id | ad | emoji | alan/oabt`, `!sutun`, `## bölüm`, `no | emoji | hücreler`) + uygulamanın kendi maddeleri/terimleri/soruları → `build_content.py` → `tablolar.json`. Ekran yakınlaştırılabilir gerçek yazıdır (resim değil).
- Dil kart görselleri: kullanıcı Gemini'den 20'li sayfalar (4×5, Kart 1–1085, sıra = `python3 tool/resim_kes.py --liste`) gönderiyor → `python3 tool/resim_kes.py --sayfa <ilk-kart> <resim> [--onizle x.png]` (fazla çizim `--atla`, yanlış sıradaki `--ata kart:çizim`, hatalı `--bos kart`) → `assets/dil_resim/<anahtar>.webp` → `build_content.py`. Dosya adındaki sayfa numarasına güvenme, içeriği önizlemeyle karşılaştır; sayı kartlarında adedi say.
  - 12 Aralık 2026: 1085 görselin hepsi yerleşti (1225 kartın hepsinde resim). Tek tek değiştirmek için `python3 tool/resim_kes.py --kartlar <no,no,…> <resim>` (çizimler okuma sırasıyla bu kartlara).
- Ana ekran 5 sekme (12 Aralık 2026, `home_screen.dart`): Bugün (haftanın planı → tekrar kartları → yanlışlar), Konular (alanlar + tablolar/bağlantı/kaynak + VHKİ), Sınav (`TestMerkezi`: ÖSYM 100 sınav, deneme, karışık, alana göre, tek Yanlışlarım), Hafıza (kartlar, şema, saray, tahta, bahçe, defter), Dil (Ayarlar'dan gizlenir: `store.dilGizli` = visual['ayar:dil_gizli']). Baloncuk notları sekme başına: Bugün = 'home' (eski ana sayfa notları), diğerleri 'home:<sekme>'.
- Yanlışlarım (`yanlislar_screen.dart`): test/deneme (`quizWrong`) + hazır sınavlar (`store.sinav`'dan hesaplanır, "öğrendim" = visual['sy:n:i']). Yanlış test sorusunun konusu kendiliğinden tekrar kartına girer (`yanlisKonu`). ÖSYM sorularının madde bağı yok (anahtar kelimeyle otomatik eşleme denendi: %29 kapsam, isabet zayıf → kullanılmadı); yerine bağlantı haritası çipleri (`SoruBaglantilari`).
