var tekrarla = require('../tekrarla.js');
var hata = 0;
function esit(ad, g, b) {
  var ok = JSON.stringify(g) === JSON.stringify(b);
  if (!ok) hata++;
  console.log((ok ? '  OK   ' : '  HATA ') + ad + (ok ? '' : '  (beklenen ' + JSON.stringify(b) + ', gercek ' + JSON.stringify(g) + ')'));
}
/* Sahte saat: zamanlananlari sirayla calistir, beklenen gecikmeleri kaydet. */
function kos(sonuclar, surmeli) {
  var kuyruk = [], beklemeler = [], olaylar = [], cagri = 0;
  tekrarla(function (geri) { var s = sonuclar[cagri++]; geri(s ? null : new Error('x'), s ? 'ok' : ''); },
    surmeli || function () { return true; }, [500, 1000, 2000],
    function (fn, ms) { beklemeler.push(ms); kuyruk.push(fn); },
    function (tur) { olaylar.push(tur); });
  while (kuyruk.length) kuyruk.shift()();
  return { cagri: cagri, beklemeler: beklemeler, olaylar: olaylar };
}

var r = kos([true]);
esit('ilk denemede basari -> tekrar yok', [r.cagri, r.olaylar], [1, ['tamam']]);

r = kos([false, true]);
esit('15 Kasim: ilk hata, ikinci basari', [r.cagri, r.beklemeler, r.olaylar], [2, [500], ['hata', 'tamam']]);

r = kos([false, false, false, false, false]);
esit('surekli hata: 1 + 3 deneme, sonra durur', [r.cagri, r.beklemeler, r.olaylar[r.olaylar.length - 1]], [4, [500, 1000, 2000], 'tukendi']);

r = kos([false, true], function () { return false; });
esit('LG artik onde degilse tekrar yok', [r.cagri, r.olaylar], [1, ['hata', 'vazgecildi']]);

console.log(hata ? '\n' + hata + ' HATA' : '\nhepsi gecti');
process.exit(hata ? 1 : 0);
