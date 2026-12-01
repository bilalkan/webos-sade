#!/bin/bash
# home-bekci.sh yerel testi (TV gerekmez). Sahte servis: pid + nabiz yazar,
# istenirse bir sure sonra "donar" (nabiz durur, yaninda takili bir cocuk).
# Kullanim: bash servis/test/bekci-testi.sh
set -u
D="$(cd "$(dirname "$0")/.." && pwd)"
T=$(mktemp -d); trap 'pkill -f "$T/" 2>/dev/null; rm -rf "$T"' EXIT
HATA=0
ok() { if eval "$2"; then echo "  OK   $1"; else echo "  HATA $1"; HATA=$((HATA+1)); fi; }

cat > "$T/sahte.sh" <<'S'
#!/bin/bash
# $1 = kac sn saglikli kalsin (0 = hep saglikli), $2 = dizin
echo $$ > "$2/pid"
sleep 1000 &                       # donunca takili kalan catallanmis kopya
echo $! > "$2/cocuk"
i=0
while :; do
  if [ "$1" = 0 ] || [ "$i" -lt "$1" ]; then date +%s%N > "$2/nabiz"; fi
  i=$((i+1)); sleep 0.5
done
S
cat > "$T/baslat.sh" <<S
#!/bin/bash
echo x >> "$T/baslatma"
nohup bash "$T/sahte.sh" "\${SONRAKI:-0}" "$T" >/dev/null 2>&1 &
S
calistir() {  # $1 sahte servis saglikli sure, $2 bekci kac sn izlesin, $3 SONRAKI
  rm -f "$T"/pid "$T"/nabiz "$T"/log "$T"/baslatma "$T"/luna "$T"/cocuk
  bash "$T/sahte.sh" "$1" "$T" >/dev/null 2>&1 &
  sleep 0.3
  ILK=$(cat "$T/pid"); ILK_COCUK=$(cat "$T/cocuk")
  BEKCI_PIDF="$T/pid" BEKCI_NABIZ="$T/nabiz" BEKCI_LOG="$T/log" BEKCI_TUR=1 \
  BEKCI_LUNA="eval echo luna >> $T/luna; true" SONRAKI="$3" \
  BEKCI_BASLAT="bash $T/baslat.sh" sh "$D/home-bekci.sh" &
  BEKCI=$!
  sleep "$2"
}
temizle() { kill -9 $BEKCI 2>/dev/null; pkill -9 -f "$T/sahte.sh" 2>/dev/null; pkill -9 -f "sleep 1000" 2>/dev/null; wait 2>/dev/null; }

echo "A) saglikli servis"
calistir 0 7 0
ok "dokunulmadi" '! [ -s "$T/log" ] && kill -0 $ILK'
temizle

echo "B) 2 sn sonra donan servis"
calistir 4 9 0
ok "donma yazildi" 'grep -q "donmus" "$T/log"'
ok "eski servis olduruldu" '! kill -0 $ILK 2>/dev/null'
ok "takili cocuk olduruldu" '! kill -0 $ILK_COCUK 2>/dev/null'
ok "bir kez yeniden baslatildi" '[ "$(wc -l < "$T/baslatma")" -eq 1 ]'
ok "yeni servis yasiyor" 'kill -0 "$(cat "$T/pid")"'
ok "bekci hala calisiyor" 'kill -0 $BEKCI'
temizle

echo "C) her seferinde yeniden donan servis"
calistir 2 25 2
ok "3. donmada vazgecti" 'grep -q "vazgecildi" "$T/log"'
ok "en fazla 2 yeniden baslatma" '[ "$(wc -l < "$T/baslatma")" -eq 2 ]'
ok "bekci cikti" '! kill -0 $BEKCI 2>/dev/null'
temizle

echo "D) olu servis"
calistir 0 1 0
kill -9 $ILK; sleep 5
ok "HOME LG'ye birakildi" 'grep -q "servis yok" "$T/log" && [ -s "$T/luna" ]'
ok "bekci cikti" '! kill -0 $BEKCI 2>/dev/null'
temizle

echo "E) uyku: bekci ve servis birlikte 8 sn durdu"
calistir 0 2 0
kill -STOP $BEKCI $ILK; sleep 8; kill -CONT $BEKCI $ILK; sleep 4
ok "uyanista yanlis alarm yok" '! [ -s "$T/log" ] && kill -0 $ILK'
temizle

[ $HATA = 0 ] && echo "hepsi gecti" || { echo "$HATA HATA"; exit 1; }
