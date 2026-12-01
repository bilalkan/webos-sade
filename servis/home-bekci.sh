#!/bin/sh
# HOME emniyet kemeri + donma bekcisi.
#
# 1) OLU SERVIS: Servis `com.webos.surfacemanager.disableHome=true` yaziyor;
#    o sirada LG kendi ana ekranini HIC acmiyor, tus tamamen servise kaliyor.
#    Servis DUZGUN kapanirsa kendi false'a cekiyor. Ama SERT cokerse (SIGKILL,
#    OOM) bunu yapamaz ve HOME sessiz kalir. Servis gidip de 60 sn icinde
#    geri gelmezse HOME'u LG'ye geri veriyoruz ve cikiyoruz.
#
# 2) DONMUS SERVIS (1 Aralik): surec yasiyor ama olay dongusu kilitli
#    (child_process spawn'u catallanan kopyada takildi, bir gun oyle kaldi).
#    Servis 15 sn'de bir /tmp/sade-svc.nabiz'e yaziyor. Dosya ust uste
#    DONMA_TUR tur (20 sn'lik) hic degismediyse servis ve cocuklari SIGKILL
#    ile kapatilip yeniden baslatiliyor. (SIGTERM ise yaramaz: donuk servis
#    sinyal isleyicisini de calistiramiyor.)
#    Saat farkina degil TUR SAYISINA bakiliyor: TV uyuyunca bekci de donuyor;
#    uyaninca dosya saatlerce eski gorunur ama bu donma degil.
#    Dongu korumasi: yeniden baslatma 5 dk icinde 3. kez gerekirse vazgecip
#    HOME'u LG'ye birakiyoruz.
#
# Quick Start+ acik oldugu icin TV gunlerce yeniden baslamiyor, yani
# "reboot zaten duzeltir" demek yetmiyor.
#
# Ortam degiskenleri yalnizca yerel test icin (servis/test/bekci-testi.sh).
PIDF=${BEKCI_PIDF:-/tmp/sade-svc.pid}
NABIZ=${BEKCI_NABIZ:-/tmp/sade-svc.nabiz}
LOG=${BEKCI_LOG:-/tmp/sade-svc.log}
TUR=${BEKCI_TUR:-20}
DONMA_TUR=${BEKCI_DONMA_TUR:-3}
LUNA=${BEKCI_LUNA:-luna-send}
BASLAT=${BEKCI_BASLAT:-baslat_servis}

baslat_servis() {
  cd /var/lib/webosbrew/sade || return
  NODE_PATH=/usr/lib/node_modules:/usr/lib/nodejs \
    nohup /usr/bin/node service.js --watch >/dev/null 2>&1 &
}

yaz() { echo "[$(date -Iseconds 2>/dev/null || date)] bekci: $1" >> "$LOG" 2>/dev/null; }

home_lgye() {
  $LUNA -n 1 -f luna://com.webos.service.config/setConfigs \
    '{"configs":{"com.webos.surfacemanager.disableHome":false}}' >/dev/null 2>&1
}

cocuklar() {   # $1'in dogrudan cocuklari
  if [ -d /proc/self ] && [ -f /proc/self/status ]; then
    for s in /proc/[0-9]*/status; do
      grep -q "^PPid:[[:space:]]*$1\$" "$s" 2>/dev/null && { d=${s%/status}; echo "${d#/proc/}"; }
    done
  else
    pgrep -P "$1" 2>/dev/null
  fi
}

GEC=0; AYNI=0; ESKI=""; TURNO=0; SON_YB=-100; YB_ART=0
while :; do
  sleep "$TUR"
  TURNO=$((TURNO + 1))
  P=$(cat "$PIDF" 2>/dev/null)
  if [ -z "$P" ] || ! kill -0 "$P" 2>/dev/null; then
    AYNI=0; ESKI=""
    GEC=$((GEC + TUR))
    [ "$GEC" -lt $((TUR * 3)) ] && continue
    home_lgye
    yaz "servis yok -> disableHome=false, HOME LG'ye birakildi"
    exit 0
  fi
  GEC=0
  N=$(cat "$NABIZ" 2>/dev/null)
  if [ -n "$N" ] && [ "$N" != "$ESKI" ]; then ESKI=$N; AYNI=0; continue; fi
  AYNI=$((AYNI + 1))
  [ "$AYNI" -lt "$DONMA_TUR" ] && continue

  # Donmus: 5 dk (15 tur) icinde ust uste yeniden baslatma -> dongu sayaci
  if [ $((TURNO - SON_YB)) -le 15 ]; then YB_ART=$((YB_ART + 1)); else YB_ART=1; fi
  SON_YB=$TURNO
  if [ "$YB_ART" -ge 3 ]; then
    home_lgye
    yaz "servis 5 dk icinde 3. kez dondu -> vazgecildi, disableHome=false"
    exit 0
  fi
  yaz "servis $P donmus (nabiz $((AYNI * TUR)) sn degismedi) -> SIGKILL, yeniden baslatiliyor"
  for c in $(cocuklar "$P"); do kill -9 "$c" 2>/dev/null; done
  kill -9 "$P" 2>/dev/null
  home_lgye
  AYNI=0; ESKI=""
  $BASLAT
done
