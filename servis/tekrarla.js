/* ===========================================================================
   Basarisiz komutu sinirli sayida yeniden dene (saf mantik, test edilebilir).

   15 Kasim olayi: YouTube'dayken HOME -> Sade one geldi, 0,9 sn sonra LG'nin
   ana ekrani ustune cikti, "Sade'yi one al" launch'u 50 ms icinde HATA
   dondu. Ayni milisaniyede setConfigs de dustu — TV o an LG ekranini
   acmakla mesguldu. Tepki tek atislikti; LG ekrani onde kaldi ve on plan
   bir daha degismedigi icin tepki-mantigi.js'e yeni olay da gelmedi.

   dene(geri)        : islemi yapar, geri(hata, cikti) cagirir
   surmeli()         : her denemeden once — hala gerekli mi (LG hala onde mi)
   gecikmeler        : ms dizisi, ornek [500, 1000, 2000] -> en fazla 3 tekrar
   zamanla(fn, ms)   : setTimeout (testte sahte saat)
   olay(tur, ayrinti): 'tamam' | 'hata' | 'vazgecildi' | 'tukendi'
   =========================================================================== */
'use strict';

function tekrarla(dene, surmeli, gecikmeler, zamanla, olay) {
  var i = 0;
  function bir() {
    dene(function (hata, cikti) {
      if (!hata) { olay('tamam', { deneme: i + 1, cikti: cikti }); return; }
      olay('hata', { deneme: i + 1, hata: hata, cikti: cikti });
      if (i >= gecikmeler.length) { olay('tukendi', { deneme: i + 1 }); return; }
      zamanla(function () {
        if (!surmeli()) { olay('vazgecildi', { deneme: i + 1 }); return; }
        i++;
        bir();
      }, gecikmeler[i]);
    });
  }
  bir();
}

module.exports = tekrarla;
