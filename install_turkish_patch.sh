#!/bin/bash
# =============================================================================
# Civilization VII (Apple Arcade / macOS) — Türkçe Yama Kurulum Scripti
# AKILLI sürüm: Apple Arcade'in orijinal modinfo'sunu korur, sadece tr_TR
# locale satırını ekler. Bu, Steam yamasının dahil ettiği Apple Arcade'de
# OLMAYAN UI dosyalarına yapılan referansları (modding-registry-handler.js,
# icon-fonticons.html, text-scratchpad.html) önler — onlar gameplay
# yüklemesini "Content Configuration Validation Failed" ile bozar.
# =============================================================================
#
# Çalıştırma:    sudo bash install_turkish_patch.sh
# Geri alma:     sudo bash restore_vanilla.sh
# Önkoşullar:
#   - macOS 13+ (Ventura veya üzeri)
#   - App Store'dan Civilization VII (Apple Arcade) kurulu
#   - System Settings > Privacy & Security > App Management > Terminal AÇIK
#   - Terminal'in açma izninden sonra yeniden başlatılmış olması
#   - python3 (macOS'ta default veya Xcode CLT ile gelir; yoksa: xcode-select --install)
# =============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
MOD_SRC="$SCRIPT_DIR/mod_source"
STAMP="$(date +%Y%m%d_%H%M%S)"

# Hangi kullanıcı sudo ile çalıştırıyor — yedek onun home'una gitsin
REAL_USER="${SUDO_USER:-$USER}"
REAL_HOME="$(eval echo "~$REAL_USER")"
BACKUP_ROOT="$REAL_HOME/Civ7_TR_Backup_$STAMP"

# App path otomatik tespit (yeni indirmeler boşluksuz, eskiler boşluklu)
APP=""
for candidate in "/Applications/CivilizationVII.app" "/Applications/Civilization VII.app"; do
  if [ -d "$candidate" ]; then
    APP="$candidate"
    break
  fi
done

echo "==============================================================="
echo "  Civ VII Türkçe Yama — Akıllı Kurulum"
echo "  Stamp: $STAMP"
echo "==============================================================="

# --- Ön kontroller ----------------------------------------------------------
if [ "$EUID" -ne 0 ]; then
  echo "HATA: Root yetki gerekli. Şöyle çalıştır:"
  echo "  sudo bash $0"
  exit 1
fi

if ! command -v python3 >/dev/null 2>&1; then
  echo "HATA: python3 bulunamadı. Kur: xcode-select --install"
  exit 1
fi

if [ -z "$APP" ]; then
  echo "HATA: Civilization VII bulunamadı. App Store'dan kur."
  exit 1
fi
echo "App: $APP"

if pgrep -fl -i "CivilizationVII" >/dev/null; then
  echo "HATA: Oyun çalışıyor. Önce tamamen kapat."
  exit 1
fi

if [ ! -d "$MOD_SRC" ]; then
  echo "HATA: $MOD_SRC bulunamadı (paket bozuk olabilir)."
  exit 1
fi

BASE="$APP/Contents/Resources/Base"

# --- İmza/TeamIdentifier kontrolü -------------------------------------------
echo ""
echo "--- İmza durumu (TeamIdentifier kritik) ---"
codesign -dv "$APP" 2>&1 | grep -E "TeamIdentifier|flags" || true
TEAMID="$(codesign -dv "$APP" 2>&1 | grep TeamIdentifier | awk -F'=' '{print $2}')"
if [ -z "$TEAMID" ] || [ "$TEAMID" = "not set" ]; then
  echo ""
  echo "UYARI: TeamIdentifier kayıp. App muhtemelen daha önce codesign --force"
  echo "       ile bozulmuş. Apple Arcade kontrolü geçmez. Çözüm: App'i sil,"
  echo "       App Store'dan yeniden indir, sonra bu scripti tekrar çalıştır."
  exit 1
fi

# --- Daha önce yama uygulanmış mı kontrol et --------------------------------
ALREADY_PATCHED=0
for m in core age-antiquity age-modern age-exploration base-standard; do
  if grep -q 'locale="tr_TR"' "$BASE/modules/$m/$m.modinfo" 2>/dev/null; then
    ALREADY_PATCHED=1
    break
  fi
done
if [ "$ALREADY_PATCHED" = "1" ]; then
  echo ""
  echo "UYARI: Modinfo'larda zaten 'locale=\"tr_TR\"' satırı var. Önceki yama"
  echo "       kalıntıları mevcut. Önce vanilla'ya dön:"
  echo "         sudo bash $SCRIPT_DIR/restore_vanilla.sh"
  echo "       Sonra bu scripti tekrar çalıştır."
  exit 1
fi

# --- Orijinalleri yedekle ---------------------------------------------------
echo ""
echo "--- Orijinalleri yedekliyorum: $BACKUP_ROOT ---"
mkdir -p "$BACKUP_ROOT/originals/Assets/Text"
mkdir -p "$BACKUP_ROOT/originals/Assets/schema/localization"
cp -v "$BASE/Assets/Text/Languages.json" \
      "$BACKUP_ROOT/originals/Assets/Text/" 2>/dev/null || true
cp -v "$BASE/Assets/schema/localization/schema-loc-20-languages.sql" \
      "$BACKUP_ROOT/originals/Assets/schema/localization/" 2>/dev/null || true
for m in core age-antiquity age-modern age-exploration base-standard; do
  mkdir -p "$BACKUP_ROOT/originals/modules/$m"
  [ -f "$BASE/modules/$m/$m.modinfo" ] && \
    cp -v "$BASE/modules/$m/$m.modinfo" \
          "$BACKUP_ROOT/originals/modules/$m/" 2>/dev/null || true
done
chown -R "$REAL_USER" "$BACKUP_ROOT"
echo "$BACKUP_ROOT" > "$REAL_HOME/.civ7_tr_last_backup"
chown "$REAL_USER" "$REAL_HOME/.civ7_tr_last_backup"

# --- 1) Modinfo'lara sadece tr_TR satırını akıllıca ekle --------------------
echo ""
echo "--- 1) Modinfo'lara tr_TR satırı ekleniyor (Apple Arcade orijinali korunuyor) ---"
for m in core age-antiquity age-modern age-exploration base-standard; do
  python3 <<PYEOF
import re
path = "$BASE/modules/$m/$m.modinfo"
with open(path, "rb") as f:
    content = f.read()
# zh_Hant_HK satırının ardına aynı indent ile tr_TR satırı ekle.
pattern = rb'([ \t]*)<Item locale="zh_Hant_HK">l10n/zh_Hant_HK_Text\.xml</Item>(\r?\n)'
def repl(m):
    indent = m.group(1)
    nl = m.group(2)
    return (indent + b'<Item locale="zh_Hant_HK">l10n/zh_Hant_HK_Text.xml</Item>' + nl +
            indent + b'<Item locale="tr_TR">l10n/tr_TR_Text.xml</Item>' + nl)
new_content, n = re.subn(pattern, repl, content)
if n == 0:
    print(f"  HATA $m: zh_Hant_HK satırı bulunamadı")
    raise SystemExit(1)
with open(path, "wb") as f:
    f.write(new_content)
print(f"  + $m: {n} yere tr_TR satırı eklendi")
PYEOF
done

# --- 2) tr_TR_Text.xml + tr_TR/ klasörlerini kopyala ------------------------
echo ""
echo "--- 2) Türkçe metin dosyaları ---"
for m in core age-antiquity age-modern age-exploration base-standard; do
  src_xml="$MOD_SRC/modules/$m/l10n/tr_TR_Text.xml"
  src_dir="$MOD_SRC/modules/$m/l10n/tr_TR"
  dst="$BASE/modules/$m/l10n"
  if [ -f "$src_xml" ]; then
    cp "$src_xml" "$dst/"
    echo "  + $m/l10n/tr_TR_Text.xml ($(stat -f '%z' "$src_xml") byte)"
  fi
  if [ -d "$src_dir" ]; then
    rm -rf "$dst/tr_TR"
    cp -R "$src_dir" "$dst/"
    n=$(find "$src_dir" -name "*.vtt" | wc -l | tr -d ' ')
    echo "  + $m/l10n/tr_TR/ ($n altyazı dosyası)"
  fi
done

# --- 3) Languages.json + schema-loc-20-languages.sql ------------------------
echo ""
echo "--- 3) Dil tanımları ---"
cp -v "$MOD_SRC/Assets/Text/Languages.json" "$BASE/Assets/Text/"
cp -v "$MOD_SRC/Assets/schema/localization/schema-loc-20-languages.sql" \
      "$BASE/Assets/schema/localization/"

# --- 4) StartupErrorMessages.xml ATLANIYOR (orijinal kalsın) ----------------
echo ""
echo "--- 4) StartupErrorMessages.xml dokunulmuyor (zararsız ama gereksiz risk) ---"

# --- 5) Modding cache'ini temizle -------------------------------------------
echo ""
echo "--- 5) Oyun cache'ini temizle (eski state'i sıfırla) ---"
CONT="$REAL_HOME/Library/Containers/com.2k.civ7aa"
if [ -d "$CONT" ]; then
  rm -rf "$CONT/Data/Library/Caches/com.2k.civ7aa"/* 2>/dev/null || true
  find "$CONT/Data/Library/Application Support/Civilization VII/Logs" \
    -type f -name "*.log" -delete 2>/dev/null || true
  echo "  Cache ve log dosyaları temizlendi."
else
  echo "  Container yok (oyun hiç açılmamış olabilir) — atlanıyor."
fi

# --- 6) Doğrulama -----------------------------------------------------------
echo ""
echo "--- 6) Doğrulama ---"
all_ok=1
for m in core age-antiquity age-modern age-exploration base-standard; do
  xml_ok=0
  modinfo_ok=0
  bad_lines=0
  [ -f "$BASE/modules/$m/l10n/tr_TR_Text.xml" ] && xml_ok=1
  modinfo_ok=$(grep -c 'locale="tr_TR"' "$BASE/modules/$m/$m.modinfo" 2>/dev/null || echo 0)
  bad_lines=$(grep -c "modding-registry-handler\|icon-fonticons\|text-scratchpad" \
              "$BASE/modules/$m/$m.modinfo" 2>/dev/null || echo 0)
  status="✓"
  [ "$xml_ok" = "0" ] && status="✗" && all_ok=0
  [ "$modinfo_ok" = "0" ] && status="✗" && all_ok=0
  [ "$bad_lines" != "0" ] && status="⚠️" && all_ok=0
  echo "  $status $m: XML=$xml_ok, modinfo_tr_TR=$modinfo_ok, kötü_satır=$bad_lines"
done

echo ""
codesign -dv "$APP" 2>&1 | grep -E "TeamIdentifier|flags"

echo ""
echo "==============================================================="
if [ "$all_ok" = "1" ]; then
  echo "  BİTTİ. Oyunu aç:"
  echo "    1. Tek-kişilik oyunda 'Begin Game' denemesi yap"
  echo "    2. Content Configuration hatası çıkmamalı"
  echo "    3. Settings > Game > Display Language > Türkçe (Turkish)"
else
  echo "  UYARI: Bazı kontroller fail. Yukarıdaki çıktıyı incele."
fi
echo ""
echo "  Yedek konumu: $BACKUP_ROOT"
echo "  Geri yükleme: sudo bash $SCRIPT_DIR/restore_vanilla.sh"
echo "==============================================================="
