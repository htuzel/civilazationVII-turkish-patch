# Yeni bilgisayarda Claude Code'a verilecek prompt

Aşağıdaki PROMPT bölümünü olduğu gibi kopyala-yapıştır.
Paketi yeni Mac'e `~/Downloads/Civ7_TR_Patch_Package/` altına kopyalamış ol.

---

## PROMPT (buradan kopyala)

Selam Claude. **macOS'ta Apple Arcade üzerinden indirilmiş Civilization VII**
oyununa **Türkçe yama** uygulamak istiyorum. Önceki bir makinede seninle bu
süreci tamamladık ve sonunda çalıştı — şimdi aynı süreci yeni Mac'te
tekrarlamamı sağlar mısın?

### Önemli arka plan (lütfen unutma)

1. **Apple Arcade Civ VII mod sistemini desteklemiyor.** Steam/Epic versiyonu
   `~/Library/Application Support/Civilization VII/Mods/Base/` altından mod
   okur, Apple Arcade okumuyor. Çözüm: yama dosyalarını **doğrudan**
   `/Applications/CivilizationVII.app/Contents/Resources/Base/` içine
   kopyalamak.

2. **codesign --force ASLA ÇALIŞTIRMA.** `TeamIdentifier`'ı siler, imzayı
   `adhoc` yapar. Apple Arcade subscription kontrolü TeamIdentifier'a bakıyor;
   bozulursa oyun "Checking for Apple Arcade subscription..." sonrası anında
   çıkar. **xattr -cr de gerekmiyor.** İmzaya ve karantina niteliklerine hiç
   dokunma.

3. `codesign --verify` "sealed resource missing or invalid" warning'i verecek
   — BU BEKLENEN VE ZARARSIZ. Apple Arcade buna bakmaz, sadece
   TeamIdentifier'a bakar.

4. **App Management izni**: `/Applications/` altındaki app'lerin içine yazmak
   için Terminal'in System Settings → Privacy & Security → App Management
   listesinde AÇIK olması şart. Yoksa sudo bile "Operation not permitted"
   verir. İzin verdikten sonra Terminal'i KAPATIP YENİDEN AÇ (TCC izinleri
   yeni process'lerde aktif olur).

5. **App ismi**: Yeni indirmeler `/Applications/CivilizationVII.app`
   (boşluksuz). Eski sürümler `Civilization VII.app` (boşluklu). Scripts
   ikisini de dener.

6. **EN KRİTİK BİLGİ — Steam yaması Apple Arcade'i kıran 3 satır:**
   Yamanın modinfo dosyaları Steam/Epic versiyonunda var olan ama Apple
   Arcade'de **OLMAYAN** 3 UI dosyasına referans içeriyor:
   - `ui/modding-registry-handler/modding-registry-handler.js`
   - `ui/reference/icon-fonticons.html`
   - `ui-next/reference/text-scratchpad/text-scratchpad.html`

   Bu satırlar Apple Arcade'in motorunda "Failed to open file" + "Failed to
   apply enabled components" hatasına yol açıyor → ekranda
   **"Content Configuration Validation Failed"** mesajı çıkıyor, hiçbir oyun
   başlamıyor (single player dahil).

   **Çözüm**: Yamanın modinfo dosyalarını DOĞRUDAN üzerine yazma. Apple
   Arcade'in orijinal modinfo'sunu KORU, sadece her `zh_Hant_HK` satırının
   ardına `<Item locale="tr_TR">l10n/tr_TR_Text.xml</Item>` satırını Python
   regex ile ekle. Pakette `install_turkish_patch.sh` zaten bunu yapıyor.

7. **StartupErrorMessages.xml DEĞİŞTİRME.** Yamada bu dosya var ama orijinali
   bırakmak daha güvenli — motor zaten bu dosyayı "Database root element"
   warning'i ile reddediyor (orijinalde de aynı). Gereksiz risk.

### Paket konumu

Yama paketi: `~/Downloads/Civ7_TR_Patch_Package/` (varsayılan — değişikse
kullanıcıya sor)

```
Civ7_TR_Patch_Package/
├── install_turkish_patch.sh         ← çalıştırılacak smart installer
├── restore_vanilla.sh               ← yamayı kaldırma
├── README.md
├── PROMPT_FOR_CLAUDE.md
└── mod_source/                      ← yama içeriği (7 MB)
    ├── Assets/Text/Languages.json
    ├── Assets/Text/StartupErrorMessages.xml  (kullanılmıyor, referans için)
    ├── Assets/schema/localization/schema-loc-20-languages.sql
    └── modules/{core,age-antiquity,age-modern,age-exploration,base-standard}/
        ├── <module>.modinfo (REFERANS — script doğrudan kullanmaz)
        ├── l10n/tr_TR_Text.xml
        └── l10n/tr_TR/*.vtt
```

### Yapacakların

1. **App kontrolü**:
   ```bash
   ls /Applications/ | grep -i civ
   ```
   `CivilizationVII.app` veya `Civilization VII.app` var mı? Yoksa App
   Store'dan indirmemi söyle, bekle.

2. **İmza kontrolü** (kritik):
   ```bash
   codesign -dv "/Applications/CivilizationVII.app" 2>&1 | grep -E "TeamIdentifier|flags"
   ```
   - `TeamIdentifier=28584H69WZ` olmalı
   - `flags=0x0(none)` olmalı (adhoc DEĞİL)
   - Eğer `TeamIdentifier=not set` veya `flags=0x2(adhoc)` çıkarsa: app
     bozulmuş, sil ve App Store'dan yeniden indir.

3. **Oyun kapalı mı**:
   ```bash
   pgrep -fl -i "CivilizationVII"
   ```

4. **Paket konumunu doğrula**:
   ```bash
   ls ~/Downloads/Civ7_TR_Patch_Package/
   ```

5. **Yamayı uygula** (script kendi içinde tüm kontroller yapıyor):
   ```bash
   cd ~/Downloads/Civ7_TR_Patch_Package
   sudo bash install_turkish_patch.sh
   ```

   Eğer "Operation not permitted" çıkarsa:
   - System Settings → Privacy & Security → App Management → Terminal AÇ
   - Terminal'i kapat ve yeniden aç
   - Tekrar dene

6. **Script tamamlandıktan sonra doğrulamayı yap**:
   - Tüm modüllerde `tr_TR_Text.xml` yerinde
   - Her modinfo'da `locale="tr_TR"` satırı sayısı 2 olmalı (shell + game
     scope)
   - Her modinfo'da `modding-registry-handler|icon-fonticons|text-scratchpad`
     sayısı **0** olmalı (yoksa hala Steam yama dosyası yazılmış demek)
   - `TeamIdentifier=28584H69WZ` korunmuş olmalı

7. **Kullanıcıya test rehberi**:
   - Oyunu aç (Settings'e GİTMEDEN ÖNCE)
   - **Tek-kişilik bir oyun başlatmayı dene** → harita ayarla → Begin Game
   - "Content Configuration Validation Failed" çıkmamalı
   - Çıkmıyorsa: ana menüye dön → Settings → Game → Display Language →
     Türkçe (Turkish)
   - Çıkıyorsa: yama düzgün uygulanmamış, `restore_vanilla.sh` ile vanilla'ya
     dön, log'ları (`~/Library/Containers/com.2k.civ7aa/Data/Library/Application Support/Civilization VII/Logs/Modding.log`)
     analiz et

### Sorun çıkarsa geri alma

```bash
sudo bash ~/Downloads/Civ7_TR_Patch_Package/restore_vanilla.sh
```

Script `~/Civ7_TR_Backup_<tarih>/originals/` yedeğini bulup geri yükler.

### Diagnostik log'lar

Sorun olursa şu dosyaları incele:
```
~/Library/Containers/com.2k.civ7aa/Data/Library/Application Support/Civilization VII/Logs/Modding.log
~/Library/Containers/com.2k.civ7aa/Data/Library/Application Support/Civilization VII/Logs/Database.log
~/Library/Containers/com.2k.civ7aa/Data/Library/Application Support/Civilization VII/Logs/UI.log
```

Aranacak hata pattern'leri:
- `ERROR: Modding Framework Apply Actions - Fatal Error when calling Action::Apply`
- `ERROR: Failed to apply enabled components`
- `Failed to open file - .../modding-registry-handler.js` (Steam modinfo kullanılmış demek)

### Başarı kriterleri

- Oyun açılıyor (TeamIdentifier sağlam → Apple Arcade kontrolü geçiyor)
- Tek-kişilik oyun başlatılabiliyor (Content Configuration hatası yok →
  modinfo doğru merge edilmiş)
- Settings > Display Language listesinde "Türkçe (Turkish)" görünüyor
- Türkçe seçilince UI Türkçe geliyor (bazı menüler restart sonrası
  çevrilebilir)

Hadi başla. Önce paketin yerini ve app durumunu kontrol et.

---

## Prompt sonu
