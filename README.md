# Civilization VII (Apple Arcade / macOS) — Türkçe Yama

Apple Arcade'den indirilen **Civilization VII**'ye Steam/Epic için hazırlanmış
Türkçe yamayı Apple Arcade'le uyumlu şekilde uygular.

## Paket içeriği

```
Civ7_TR_Patch_Package/
├── README.md                        ← bu dosya
├── PROMPT_FOR_CLAUDE.md             ← başka bir bilgisayardaki Claude'a verilecek prompt
├── install_turkish_patch.sh         ← AKILLI kurulum scripti
├── restore_vanilla.sh               ← yamayı kaldırıp İngilizce'ye dön
└── mod_source/                      ← yama dosyaları (Steam/Epic mod yapısında)
    ├── Assets/Text/{Languages.json, StartupErrorMessages.xml}
    ├── Assets/schema/localization/schema-loc-20-languages.sql
    └── modules/{core,age-antiquity,age-modern,age-exploration,base-standard}/
        ├── <module>.modinfo                  (referans için — DOĞRUDAN kullanılmıyor)
        └── l10n/tr_TR_Text.xml + tr_TR/      (Türkçe metin + altyazı)
```

## Önemli: Neden "akıllı" sürüm?

Steam/Epic için hazırlanmış orijinal yama, **modinfo dosyalarının tamamını
üzerine yazıyor**. Steam versiyonunun modinfo'ları, Apple Arcade'de **OLMAYAN**
3 UI dosyasına referans içeriyor:

- `ui/modding-registry-handler/modding-registry-handler.js`
- `ui/reference/icon-fonticons.html`
- `ui-next/reference/text-scratchpad/text-scratchpad.html`

Apple Arcade motoru bu dosyaları yüklemeye çalıştığında:
- `[UI.log] Failed to open file`
- `[Modding] ERROR: Failed to apply enabled components`
- Oyun ekranında: **"Content Configuration Validation Failed"**

Bu paket bu sorunu çözer: **Apple Arcade'in orijinal modinfo dosyasını korur**,
sadece `<Item locale="tr_TR">l10n/tr_TR_Text.xml</Item>` satırını her
modinfo'da uygun yere (her `zh_Hant_HK` satırından sonra) Python regex ile
ekler.

## Ön koşullar

1. **macOS 13+** (Ventura veya üzeri)
2. **App Store**'dan Civilization VII (Apple Arcade) kurulu
3. **App Management izni**:
   - System Settings → Privacy & Security → App Management
   - Terminal (veya iTerm) AÇIK olmalı
   - Listede yoksa **+** ile ekle: `/System/Applications/Utilities/Terminal.app`
   - **Terminal'i kapatıp yeniden aç** (izinler yeni process'lerde geçerli)
4. **python3** (macOS Xcode CLT ile gelir; yoksa: `xcode-select --install`)

## Kurulum

```bash
cd ~/Downloads/Civ7_TR_Patch_Package
sudo bash install_turkish_patch.sh
```

Script şu kontrolleri yapar:
- Root yetki var mı
- python3 var mı
- App `/Applications/` altında mı
- Oyun kapalı mı
- TeamIdentifier sağlam mı (Apple Arcade lisans doğrulaması için kritik)
- Modinfo'larda zaten `tr_TR` var mı (önceki yama kalıntısı)

Sonra:
- Mevcut orijinal dosyaları `~/Civ7_TR_Backup_<tarih>/originals/` altına yedekler
- Modinfo'lara Python ile sadece `tr_TR` satırı ekler (Apple Arcade orijinali
  korunur)
- `tr_TR_Text.xml` + `tr_TR/` altyazı klasörlerini her modüle kopyalar
- `Languages.json` + `schema-loc-20-languages.sql` günceller
- Oyun cache ve log'larını temizler (eski state'i sıfırlar)
- `codesign` ve `xattr`'a **dokunmaz** (TeamIdentifier korunur)

## Test

1. Civilization VII'yi aç
2. **Tek-kişilik oyun başlat** → harita oluştur → Begin
3. "Content Configuration Validation Failed" çıkmamalı, oyun yüklenmeli
4. Geri dön → **Settings → Game → Display Language → Türkçe (Turkish)**
5. Oyun arayüzü Türkçe gelmeli

## Geri alma

```bash
sudo bash restore_vanilla.sh
```

Script son yedeği bulup orijinal dosyaları geri yükler ve eklenen tr_TR
dosyalarını siler.

## Sorun giderme

### "Operation not permitted"
App Management izni yok. Ön koşul 3'ü yap, Terminal'i kapatıp aç, tekrar dene.

### "Content Configuration Validation Failed" yine çıkıyor
1. `sudo bash restore_vanilla.sh` çalıştır
2. Oyunu aç, vanilla'da çalıştığını doğrula
3. Oyunu kapat, `sudo bash install_turkish_patch.sh` tekrar çalıştır

### "Checking for Apple Arcade subscription..." sonrası anında çıkıyor
TeamIdentifier bozulmuş. Genelde birisi `codesign --force` çalıştırmış demektir
(bu paket bunu yapmaz). Çözüm:
1. `sudo rm -rf /Applications/CivilizationVII.app`
2. App Store'dan yeniden indir
3. `sudo bash install_turkish_patch.sh`

### Multiplayer'da hata
Multiplayer'da host ile aynı dosya hash'lerine sahip olunmalı. Eğer karşı taraf
da bu yamayı kullanıyorsa sorun olmamalı; ama yine de fail ediyorsa multiplayer
için `restore_vanilla.sh` ile İngilizce'ye dön.

## Teknik detay — yama ne değiştiriyor

Modinfo'lara her `<UpdateText>` action'ı içinde, `zh_Hant_HK` satırının
ardına şu satır eklenir:
```xml
<Item locale="tr_TR">l10n/tr_TR_Text.xml</Item>
```

Modül başına kopyalanan dosyalar:
- `<module>/l10n/tr_TR_Text.xml` — Türkçe çevirilmiş metin
- `<module>/l10n/tr_TR/*.vtt` — Türkçe altyazı (4 modülde)

Üst seviyede değişen:
- `Assets/Text/Languages.json` — `tr_TR` locale haritası eklenir
- `Assets/schema/localization/schema-loc-20-languages.sql` — Languages tablosuna
  `tr_TR` kaydı eklenir, dil seçim menüsüne çıkar

DEĞİŞTİRİLMEYEN:
- `Assets/Text/StartupErrorMessages.xml` (orijinal kalır; yamadaki sürüm
  zararsız ama gereksiz, motor bunu zaten "Database root element" warning'i
  ile reddediyor)
- Modinfo'lardaki UI script ve shortcut listeleri (Apple Arcade'de olmayan
  dosyalara referans verilmez)
