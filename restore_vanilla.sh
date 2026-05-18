#!/bin/bash
# =============================================================================
# Civilization VII — Türkçe yamayı kaldırıp orijinal İngilizce'ye dön
# =============================================================================
# install_turkish_patch.sh çalıştırılırken Civ7_TR_Backup_<tarih>/originals/
# altına yedeklenen orijinal dosyaları geri yükler ve eklenen tr_TR dosyalarını
# siler.
#
# Çalıştırma: sudo bash restore_vanilla.sh
# =============================================================================

set -e

REAL_USER="${SUDO_USER:-$USER}"
REAL_HOME="$(eval echo "~$REAL_USER")"

if [ "$EUID" -ne 0 ]; then
  echo "HATA: sudo ile çalıştır."
  exit 1
fi

# App path tespit
APP=""
for candidate in "/Applications/CivilizationVII.app" "/Applications/Civilization VII.app"; do
  if [ -d "$candidate" ]; then
    APP="$candidate"
    break
  fi
done
if [ -z "$APP" ]; then
  echo "HATA: Civilization VII bulunamadı."
  exit 1
fi
BASE="$APP/Contents/Resources/Base"

if pgrep -fl -i "CivilizationVII" >/dev/null; then
  echo "HATA: Oyun açık. Önce kapat."
  exit 1
fi

# Yedek konumunu bul — önce kayıtlı son yedek, sonra en yeni Civ7_TR_Backup_*
BACKUP=""
if [ -f "$REAL_HOME/.civ7_tr_last_backup" ]; then
  candidate="$(cat "$REAL_HOME/.civ7_tr_last_backup")"
  [ -d "$candidate/originals" ] && BACKUP="$candidate/originals"
fi
if [ -z "$BACKUP" ]; then
  latest="$(ls -td "$REAL_HOME"/Civ7_TR_Backup_*/originals 2>/dev/null | head -1)"
  [ -n "$latest" ] && BACKUP="$latest"
fi
if [ -z "$BACKUP" ] || [ ! -d "$BACKUP" ]; then
  echo "HATA: Yedek bulunamadı. install_turkish_patch.sh önce çalıştırılmış olmalı."
  echo "      Arandı: $REAL_HOME/Civ7_TR_Backup_*/originals/"
  exit 1
fi

echo "==============================================================="
echo "  Civ VII — Vanilla'ya dön"
echo "  Yedek: $BACKUP"
echo "==============================================================="

echo ""
echo "--- 1) Orijinal dosyaları geri yükle ---"
cp -v "$BACKUP/Assets/Text/Languages.json" "$BASE/Assets/Text/" 2>/dev/null || true
cp -v "$BACKUP/Assets/schema/localization/schema-loc-20-languages.sql" \
      "$BASE/Assets/schema/localization/" 2>/dev/null || true
for m in core age-antiquity age-modern age-exploration base-standard; do
  if [ -f "$BACKUP/modules/$m/$m.modinfo" ]; then
    cp -v "$BACKUP/modules/$m/$m.modinfo" "$BASE/modules/$m/$m.modinfo"
  fi
done

echo ""
echo "--- 2) Eklenen tr_TR dosyalarını sil ---"
for m in core age-antiquity age-modern age-exploration base-standard; do
  if [ -f "$BASE/modules/$m/l10n/tr_TR_Text.xml" ]; then
    rm -fv "$BASE/modules/$m/l10n/tr_TR_Text.xml"
  fi
  if [ -d "$BASE/modules/$m/l10n/tr_TR" ]; then
    rm -rf "$BASE/modules/$m/l10n/tr_TR"
    echo "  rm $BASE/modules/$m/l10n/tr_TR/"
  fi
done

echo ""
echo "--- 3) Oyun cache'ini temizle ---"
CONT="$REAL_HOME/Library/Containers/com.2k.civ7aa"
if [ -d "$CONT" ]; then
  rm -rf "$CONT/Data/Library/Caches/com.2k.civ7aa"/* 2>/dev/null || true
  find "$CONT/Data/Library/Application Support/Civilization VII/Logs" \
    -type f -name "*.log" -delete 2>/dev/null || true
  echo "  OK"
fi

echo ""
echo "--- 4) Doğrulama ---"
clean=1
for m in core age-antiquity age-modern age-exploration base-standard; do
  if [ -f "$BASE/modules/$m/l10n/tr_TR_Text.xml" ]; then
    echo "  ✗ $m: tr_TR_Text.xml hala var"
    clean=0
  fi
  if grep -q 'locale="tr_TR"' "$BASE/modules/$m/$m.modinfo" 2>/dev/null; then
    echo "  ✗ $m: modinfo'da hala tr_TR var"
    clean=0
  fi
done
[ "$clean" = "1" ] && echo "  ✓ Tüm modüller temiz (vanilla state)"

echo ""
echo "==============================================================="
echo "  BİTTİ. Oyunu açabilirsin (İngilizce olarak)."
echo "==============================================================="
