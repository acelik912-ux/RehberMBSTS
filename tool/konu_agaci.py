"""MBSTS konu ağacı: alan → alt konu, her alt konuya anahtar kelime kökleri.
Soruları (6000 hazır sınav sorusu + 283 test sorusu) alt konulara eşlemek için kullanılır.

python3 tool/konu_agaci.py          # kapsama raporu
"""
import json, pathlib, re, collections

ROOT = pathlib.Path(__file__).resolve().parents[1]

# (kimlik, ad, anahtar kökler). Kökler normalize edilmiş metnin kelime başlarında aranır ("namaz" → namazın, namazda).
# Çok kelimeli kök: "secde sehv". Başında = olan kök tam kelime ister ("=had").
SURE_ADLARI = 'fatiha sure, bakara sure, al sure, imran sure, nisa sure, maide sure, enam sure, araf sure, enfal sure, tevbe sure, yunus sure, hud sure, yusuf sure, rad sure, ibrahim sure, hicr sure, nahl sure, isra sure, kehf sure, meryem sure, taha sure, enbiya sure, hac sure, muminun sure, nur sure, furkan sure, suara sure, neml sure, kasas sure, ankebut sure, rum sure, lokman sure, secde sure, ahzab sure, sebe sure, fatir sure, yasin sure, saffat sure, sad sure, zumer sure, mumin sure, fussilet sure, sura sure, zuhruf sure, duhan sure, casiye sure, ahkaf sure, muhammed sure, fetih sure, hucurat sure, kaf sure, zariyat sure, tur sure, necm sure, kamer sure, rahman sure, vakia sure, hadid sure, mucadele sure, hasr sure, mumtehine sure, saff sure, cuma sure, munafikun sure, tegabun sure, talak sure, tahrim sure, mulk sure, kalem sure, hakka sure, mearic sure, nuh sure, cin sure, muzzemmil sure, muddessir sure, kiyame sure, insan sure, murselat sure, nebe sure, naziat sure, abese sure, tekvir sure, infitar sure, mutaffifin sure, insikak sure, buruc sure, tarik sure, ala sure, gasiye sure, fecr sure, beled sure, sems sure, leyl sure, duha sure, insirah sure, tin sure, alak sure, kadr sure, beyyine sure, zilzal sure, adiyat sure, karia sure, tekasur sure, asr sure, humeze sure, fil sure, kureys sure, maun sure, kevser sure, kafirun sure, nasr sure, tebbet sure, ihlas sure, felak sure, nas sure'

AGAC = {
    'fikih': [
        ('f-giris', 'Fıkha giriş, temel kavramlar ve âdâb', 'fikih tanim, fikhin konu, fikih ilmi, ilmihal, mukellef, ehliyet, akil baliğ, akil balig, makasid, bes temel deger, zaruriyat, haciyat, tahsiniyat, zaruri, maksat, makasid seria, mukellefiyet, aksir, camiye gir, adab, edep'),
        ('f-delil', 'Fıkıh usulü: deliller', 'kitap sunnet icma kiyas, =kiyas, kiyasin, istihsan, istislah, mesalih, maslahat, orf, =adet, istishab, sedd zerai, seddu zerai, ser u men kablena, seru men kablena, kavl sahabi, mezhebu sahabi, icma, illet, asil fer, edille, delil, mucmel, mufesser, muhkem, zahir, nass, =has, =am, mutlak, mukayyed, nesh, nasih, mensuh, emir, nehiy, mefhum, delalet, ibaretu nass, isaretu nass, ictihad, muctehid, taklit, fetva, telfik, kulli kaide, kaide, mecelle madde'),
        ('f-hukum', 'Fıkıh usulü: hükümler', 'farz, vacip, sunnet muekked, sunnet gayri, mendup, mustehap, mubah, mekruh, tahrimen, tenzihen, haram, teklifi hukum, vazi hukum, vaz i hukum, sebep sart mani, =sart, =mani, sihhat, butlan, batil, fasit, fesat, azimet, ruhsat, =rukun, ruknu, kaza, eda, iade, ifsat, sevap, hukum koyma, sari, hakim'),
        ('f-taharet', 'Taharet: abdest, gusül, teyemmüm', 'taharet, abdest, gusul, teyemmum, necaset, hades, mest, mesh, =su, kuyu, hayiz, nifas, istihaze, istinca, istibra, misvak, cunup, cenabet, temizlen, pisli, izale, tahare, sargi, suyu, suyla, sular, suyun'),
        ('f-namaz', 'Namaz', 'namaz, =kiyam, kiraat, ruku, secde, kade, tekbir, iftitah, tesbih, tahiyyat, ezan, kamet, kible, imam, cemaat, cuma, bayram namaz, vitir, teravih, kaza namaz, secde sehv, sehiv, tilavet secde, sefer, misafir, seferi, kasr, cem, rekat, sunnet namaz, hutbe, mescid, kavme, celse, tadil erkan, sutre, mukim, mesbuk, lahik, ihtiyat'),
        ('f-cenaze', 'Cenaze', 'cenaze, kefen, kabir, defin, gomul, gasl, yika, telkin, taziye, sehit, ihtizar, mezar'),
        ('f-oruc', 'Oruç ve itikâf', 'oruc, ramazan, sahur, iftar, imsak, fidye, kefaret, itikaf, savm, siyam'),
        ('f-zekat', 'Zekât, öşür, fıtır sadakası', 'zekat, nisap, nisab, osur, fitir, fitre, sadaka, havl, temlik, masraf, zekat verilir, havayici asliye, amil, muellefe kulub, kanmayan, gani, fakir, miskin, garimin, fi sebilillah, ibnussebil, zekat verilecek, zekat verile'),
        ('f-hac', 'Hac ve umre', 'hac, haccin, umre, ihram, tavaf, say, arafat, vakfe, muzdelife, mina, seytan tasla, remy, mikat, telbiye, temettu, kiran, ifrad, hedy, dem, kabe, safa, merve, multezem, hatim, zemzem, hacer esved, hacda, haca, hacta, haci, hacilar'),
        ('f-kurban', 'Kurban, adak, yemin, yiyecekler', 'kurban, adak, nezir, yemin, kesim, kesilen, zebh, besmele, avlan, av, helal, haram yiyecek, eti yenen, eti yenmeyen, icki, sarap, akika, et, hayvan, avci, avi, avin'),
        ('f-aile', 'Aile hukuku', 'nikah, evlen, mehir, mehr, talak, bosan, iddet, zihar, lian, ila, hul, nafaka, velayet, vesayet, sut kardes, rada, muharremat, kefaet, veli, karis, koca, esler, zifaf, ric at, ricat, bain, tefrik, nikah sahit, nikahta, mut a'),
        ('f-miras', 'Miras ve vasiyet', 'miras, feraiz, varis, ashab feraiz, asabe, vasiyet, tereke, hacb, avl, redd, zevil erham, payi, paylar, pay alir, ahyafi, mirastan, mirasta, kelale'),
        ('f-muamelat', 'Muamelât (ticaret ve borçlar)', 'alim satim, satis, bey, riba, faiz, sirket, mudarebe, muzaraa, musakat, selem, istisna, icare, kira, karz, borc, rehin, kefalet, havale, vekalet, vakif, gasp, hibe, ariyet, emanet, vedia, ikale, muhayyerlik, hiyar, akit, akd, sufa, ihtikar, ticaret, mal, sermaye, ortak, malin, mali, mallar, akdi, akitte, alim, satim, satici, alici, musteri, garar, tatfif, sulh, hak allah, hak kul, olcu ve tarti'),
        ('f-ceza', 'Ceza ve yargı', '=had, haddi, hadler, kisas, diyet, tazir, ta zir, hirsiz, zina, kazf, sarhos, irtidat, murted, sahit, sahitlik, kadi, yargi, mahkeme, dava, beyyine, ikrar, bagi'),
        ('f-mezhep', 'Fıkıh mezhepleri ve fıkıh tarihi', 'ebu hanife, imam malik, safii, ahmed b hanbel, imam muhammed, ebu yusuf, zufer, hidaye, mebsut, kuduri, muvatta, el umm, mecelle, fikih tarihi, mezhep imam, zahiru rivaye, kenz, multeka, dürer, durer'),
    ],
    'hadis': [
        ('h-kavram', 'Hadis ve sünnet: temel kavramlar', 'sunnet, kavli, fiili, takriri, haber, eser, sened, isnad, metin, ravi, kudsi, merfu, mevkuf, maktu, sahabi, tabii, muhaddis, hafiz, hadisin tanim, mustalah, rivayet'),
        ('h-sayi', 'Ravi sayısına göre hadisler', 'mutevatir, ahad, ahad, mesh ur, meshur, aziz, garib, ferd'),
        ('h-sihhat', 'Sıhhatine göre hadisler', 'sahih, hasen, zayif, mevzu, makbul, merdud, sahih li gayrihi'),
        ('h-kopukluk', 'Sened kopukluğu', 'mursel, munkati, mudal, mu dal, muallak, mudelles, tedlis, muttasil, kopuk'),
        ('h-kusur', 'Ravideki kusur ve metindeki illetler', 'metruk, munker, muallel, illet, mudrec, maklub, muzdarib, sazz, saz, musahhaf, muharref, muzaraf, mudallas, mutabaat, sahid'),
        ('h-ricâl', 'Cerh-ta\'dil, ricâl, tahammül ve edâ', 'cerh, tadil, ta dil, ricâl, rical, sika, adalet, zabt, tahammul, eda, sema, kiraat, icazet, munavele, mukatebe, vicade, isnad ali, rihle'),
        ('h-tarih', 'Hadis tarihi', 'yazim, yazildi, tedvin, tasnif, sahife, sahabe donem, ikinci asir, ucuncu asir, mevzu hadis uydur, uydurma, hadis uydur, ilk derle, umer b abdulaziz, zuhri, ehl hadis, ehl rey, tavsiye, gonderirken, yemen'),
        ('h-eser', 'Hadis kaynakları ve musannifler', 'buhari, muslim, tirmizi, ebu davud, nesai, ibn mace, kutub sitte, musned, sunen, cami, muvatta, mustedrek, riyaz, nevevi, musannef, mu cem, mucem, erbain, zevaid, sahih buhari, sahih muslim, darimi, hakim, beyhaki, ramhurmuzi, ibnu salah, mukaddime, tecrid, ahmed b hanbel, mustahrec, zahiru rivaye'),
        ('h-ilim', 'Hadis ilimleri', 'garibu hadis, muhtelifu hadis, muskil, nasih mensuh, esbab vurud, ilelu hadis, ilel, hadis ilmi, rivayet ilmi, dirayet ilmi'),
        ('h-metin', 'Hadis metinleri ve öğrettikleri', 'hadisi hangi, hadiste, hadisinde, hadisi ne, buyurmustur, buyurdu, hadisi ogut, deger, ahlak, kanaat, merhamet, cibril hadis, hadise gore, hadis ne, ogutler, ogutle, sevabi devam, hadisi uygula, hadisinde, hadisi hangi deger, uygun hadis, hatirlatilabilecek, en uygun hadis'),
    ],
    'kelam': [
        ('k-giris', 'Kelama giriş ve bilgi', 'kelam ilmi, kelamin, kelamci, bilgi kaynak, akil, haberi sadik, havass selime, ilham, kesf, akaid, tevhid ilmi, usulu din'),
        ('k-iman', 'İman ve İslam', 'iman, mumin, islam sart, imanin sart, iman esas, amel, buyuk gunah, kufur, kafir, sirk, musrik, nifak, munafik, tekfir, tevbe, ehli kible, istisna, ilhad, ihlas, sukur, kufran, murted, irtidat, bid at, bidat'),
        ('k-allah', 'Allah\'ın varlığı ve birliği', 'allahin varlig, delil, hudus, imkan, gaye, nizam, temanu, fitrat, tevhid, varligin delil, kozmoloji, ontolojik, rububiyet, uluhiyet'),
        ('k-sifat', 'Allah\'ın sıfatları ve isimleri', 'sifat, zati, selbi, subuti, haberi sifat, fiili sifat, tekvin, kudret, irade, ilim sifat, semi, basar, kelam sifat, hayat, beka, kidem, vahdaniyet, muhalefetun, kiyam bi nefsihi, esma husna, esma, isimlerinden, ru yetullah, ruyetullah, ehadiyyet'),
        ('k-nubuvvet', 'Peygamberlik, vahiy ve mucize', 'peygamber, nubuvvet, nebi, resul, mucize, vahiy, ismet, fetanet, emanet, tebliğ, teblig, sidk, irhasat, keramet, hatemul enbiya, istidrac, maunet, kavmi, helak, kissa, mirac'),
        ('k-gayb', 'Melekler, cinler, kitaplar', 'melek, cebrail, mikail, israfil, azrail, kiramen katibin, munker nekir, cin, seytan, iblis, kitaplar, tevrat, zebur, incil, suhuf, gayb, kahin, kehanet, sihir, fal, nazar, cinler, cinlerin'),
        ('k-ahiret', 'Ahiret', 'ahiret, kabir, berzah, kiyamet, ba su, hasir, mahser, mizan, sirat, sefaat, cennet, cehennem, havz, amel defter, ruh, ruhu, ruhun, ruhlar, yeniden diril, tekrar diril, dirilis, dirilme'),
        ('k-kader', 'Kader ve insan fiilleri', 'kader, kaza, irade, cuz i irade, cuzi irade, kesb, cebr, cebriye, ihtiyar, hayir ve ser, ecel, rizik, tevekkul, hurriyet, istitaat, husun kubuh, hüsün, salah aslah'),
        ('k-ekol', 'Kelam ekolleri ve kelamcılar', 'mutezile, esari, es ari, maturidi, selef, ehl sunnet, kelamci, gazzali, razi, baklani, cuveyni, nesefi, teftazani, usulu hamse, bes esas, menzile beyne, va d vaid, vaad vaid, haberiyye, mucessime, musebbihe, kerramiyye, cehmiyye, sahabeye bakis, fazilet sira, mihne, halku kuran, kuran mahluk, ahmed b hanbel'),
        ('k-akim', 'Dinî ve felsefi akımlar', 'deizm, ateizm, agnostisizm, pozitivizm, materyalizm, panteizm, sekularizm, laiklik, nihilizm, evrim, determinizm, hümanizm, humanizm, felsefe, filozof'),
    ],
    'kuran': [
        ('q-genel', 'Kur\'an\'ın adları ve genel özellikleri', 'kuran kelime, kuranin adlar, isimlerinden, furkan, zikir, kitap, ayet sayisi, sure sayisi, en uzun sure, en kisa sure, cuz, hizip, mekki, medeni, fatiha, besmele, sure ad, suresinin adi, hangi donemde, inmistir, inen, inis sira, mekke donem, medine donem, hizb, meal, terceme, tercume, secde ayet, fasila, adini hayvan, cuzu, cuzun, sure kelime, kac ayet, muavvizeteyn, kelimesi ne anlama, hafiz, ezber, okuma adab, euzu, istiaze, kuran okuma'),
        ('q-tarih', 'Kur\'an tarihi: vahiy, cem, istinsah', 'vahiy, nuzul, inis, indir, ilk vahiy, son vahiy, cem, toplan, istinsah, cogalt, mushaf, osman donem, ebu bekir donem, zeyd b sabit, yemame, vahiy katib, harekele, noktala, yazi, yedi harf, ahruf, arza, kadir gece, harekele, hareke sistem, nokta sistem, ebul esved, halil b ahmed, haccac'),
        ('q-tecvid', 'Tecvid', 'tecvid, mahrec, harf, sifat harf, med, medd, izhar, idgam, ihfa, iklab, kalkale, gunne, tefhim, terkik, vakf, vakif, sekte, imale, ismam, revm, tenvin, sakin nun, sakin mim, lafzatullah, ra harf, kalin, ince, idgam misleyn, boğaz, bogaz, halk harf, sedde, cezm, hemze'),
        ('q-kiraat', 'Kıraat', 'kiraat, kurra, hafs, asim, nafi, kalun, vers, ibn kesir, ebu amr, ibn amir, hamza, kisai, rivayet, tarik, mutevatir kiraat, sazz kiraat'),
        ('q-kissa', 'Kur\'an kıssaları ve peygamberler', 'kissa, peygamber, nuh, ibrahim, musa, isa, yusuf, yunus, eyyub, davud, suleyman, salih, hud, suayb, lut, adem, idris, ismail, ishak, yakub, zekeriyya, yahya, zulkifl, ilyas, elyesa, uzeyr, lokman, zulkarneyn, ashab kehf, firavun, karun, ad kavmi, semud, medyen, eyke, ashab fil, isa nin, nuh un, lut un, hud un'),
        ('q-sure', 'Sûreler ve âyetlerin yeri', SURE_ADLARI + ', ' + 'suresi hangi, hangi surede, hangi sure, suresinde, suresinin, ayeti hangi, ayet hangi, hangi ayet, surenin, hangi sureye, sure hangi, gectigi sure, suresi hangi olay, olaya isaret'),
    ],
    'tefsir': [
        ('t-usul', 'Kur\'an ilimleri (ulûmü\'l-Kur\'ân)', 'esbab nuzul, sebeb nuzul, nesh, nasih, mensuh, muhkem, mutesabih, mekki, medeni, garib, vucuh, nezair, mubhemat, icaz, i caz, tenasub, munasebet, aksam, emsal, mukatta, hurufu mukattaa, kiraat, ulumul kuran, ulum kuran, =am, =has, mutlak, mukayyed, mucmel, te vil, tevil, mantuk, mefhum, tehaddi, emsal, mesel'),
        ('t-tur', 'Tefsir çeşitleri ve yöntemleri', 'rivayet tefsir, dirayet tefsir, me sur, mesur, re y, rey, isari, ilmi tefsir, fikhi tefsir, lugavi, tematik, konulu, mevzui, tahlili, icmali, mukaren, israiliyyat, tefsir yontem, kuranin kuranla, kuran kuranla, tefsirin kaynak, tefsir cesit, ehl kitap rivayet'),
        ('t-tarih', 'Tefsir tarihi ve ekolleri', 'tefsir ekol, mekke ekol, medine ekol, irak ekol, kufe ekol, ibn abbas, ubey, ibn mesud, mucahid, ikrime, katade, hasan basri, tabiun tefsir, sahabe tefsir, ilk tefsir, tefsir tarih, tedvin donem'),
        ('t-eser', 'Müfessirler ve tefsir eserleri', 'taberi, zemahseri, kessaf, razi, mefatih, beyzavi, kurtubi, ibn kesir, suyuti, celaleyn, alusi, ruhul meani, elmalili, hak dini, menar, tantavi, kutub, zilal, maturidi, te vilat, tevilat, ragib, mufredat, nesefi, medarik, sabuni, mevdudi, tefhim, cevahir, ebussuud, durru mensur, mufessir'),
        ('t-sure', 'Sûrelerin konuları ve âyetlerin yeri', SURE_ADLARI + ', ' + 'suresi, suresinde, suresinin, surenin, hangi surede, hangi sure, ayeti hangi, ayet hangi, hangi ayet, konulari, konusu, sure hangi, gectigi sure, hangi sureni'),
        ('t-kavram', 'Kur\'an kavramları ve âyet mealleri', 'kime denir, ne demektir, ne anlama, kavram, muttaki, muflih, mumin, takva, nur, salih amel, ihsan, tevekkul, sabir, sukur, ayet, ayetinde, ayeti, ayetine, meal'),
    ],
    'siyer': [
        ('s-cahiliye', 'İslam öncesi Arap toplumu', 'cahiliye, islam oncesi, islamdan once, panayir, ukaz, haniflik, hanif, kabe putlar, fil olayi, fil vakasi, ebrehe, kabile, asabiyet, hilfu fudul, nebati, himyer, gassani, hire, lahmi, kusay, hicabe, sikaye, rifade, nedve, ficar, hilful fudul, liva, kiyade'),
        ('s-mekke', 'Hz. Peygamber: doğum ve Mekke dönemi', 'dogum, dogdu, sut anne, halime, abdulmuttalib, ebu talib, hatice, ilk vahiy, hira, gizli davet, acik davet, dar erkam, erkam, habesistan, habese, boykot, huzun yili, taif, isra, mirac, akabe, mekke donem, ilk musluman, sumeyye, yasir, bilal'),
        ('s-medine', 'Medine dönemi ve gazveler', 'hicret, medine donem, yesrib, kuba, mescid nebevi, muahat, medine sozlesme, bedir, uhud, hendek, hudeybiye, rizvan, hayber, mute, mekke fethi, fetih, huneyn, taif kusat, tebuk, veda hacc, veda hutbe, gazve, seriyye, ensar, muhacir, beni kaynuka, nadir, kurayza, ifk, kible degis, medine vesika, tala al bedru, tala bedru, mekke den ayril, ayrilirken, hicret gecesi, sevr'),
        ('s-sahabe', 'Ehl-i beyt ve sahabe', 'hz hatice, hz aise, hz fatima, hz hasan, hz huseyn, zeynep, rukiyye, ummu gulsum, ibrahim, esleri, kizi, oglu, torun, amcasi, hamza, abbas, sahabi, ashab, asere mubessere, bilal, muezzin, katib, mus ab, zeyd b harise, sad b ebi vakkas, halid b velid, ebu ubeyde, selman, ebu hureyre, kunye, lakab, ehl beyt, ummehatul muminin'),
        ('s-halife', 'Dört halife dönemi', 'halife, hilafet, ebu bekir, hz omer, hz osman, hz ali, raşid, rasid, irtidat, yalanci peygamber, divan, cemel, siffin, tahkim, harici, kerbela, kadisiye, yermuk, nihavend, hicri takvim, takvim'),
        ('s-emevi', 'Emevîler ve Abbâsîler', 'emevi, muaviye, yezid, abdulmelik, velid, omer b abdulaziz, abbasi, ebu muslim, harun resid, me mun, memun, beytul hikme, mihne, mutasim, bagdat, endulus'),
        ('s-devlet', 'Diğer İslam devletleri', 'selcuklu, osmanli, eyyubi, selahaddin, memluk, fatimi, gazneli, karahanli, tolunogullari, ihsidi, babur, safevi, hacli, mogol, malazgirt, istanbul fethi'),
    ],
    'mezhep': [
        ('m-giris', 'Mezhepler tarihine giriş', 'mezhepler tarih, mezhep kavram, firka, ayrilik sebep, siyasi sebep, ilk ayrilik, imamet mes, hilafet tartisma'),
        ('m-itikadi', 'İtikadî ve siyasî mezhepler', 'harici, havaric, ezarika, ibadiyye, necdat, sufriyye, mutezile, murcie, cebriyye, kaderiyye, kerramiyye, cehmiyye, esari, maturidi, selef, ehl sunnet, haberiyye'),
        ('m-sia', 'Şîa ve Bâtınî fırkalar', 'sia, si a, imamiyye, isna aseriyye, caferi, zeydiyye, keysaniyye, ismailiyye, batini, nusayri, alevi, durzi, gulat, sebeiyye, mehdi, gaybet, takiyye, rec at, ricat, ehl beyt, ca feri, mut a, muta'),
        ('m-fikhi', 'Fıkhî mezhepler', 'hanefi, maliki, safii, hanbeli, zahiri, evzai, leys, ebu hanife, malik, safii, ahmed b hanbel, ibn hazm, fikhi mezhep, kuduri, hidaye, muvatta, el umm'),
        ('m-tasavvuf', 'Tasavvuf ve tarikatlar', 'tasavvuf, tarikat, sufi, zuhd, zahit, mevlevi, nakşibendi, naksibendi, kadiri, rifai, bektasi, halveti, yesevi, mevlana, hallac, cuneyd, gazzali, vahdet vucud, seyr suluk, mursit, murid, zikir, tekke'),
        ('m-modern', 'Modern dönem akımları', 'vehhabi, selefiyye, bahai, babi, kadiyani, ahmediyye, islamcilik, modernizm, ihvan, nurculuk, cagdas, modern, yenilikci, sekuler'),
    ],
    'dinler': [
        ('d-genel', 'Dinler tarihine giriş', 'dinler tarih, din bilim, ilkel din, totem, tabu, animizm, monoteizm, politeizm, din tanim, mitoloji'),
        ('d-yahudi', 'Yahudilik', 'yahudi, tevrat, talmud, misna, gemara, sabat, hamursuz, kipur, hanuka, sinagog, haham, ortodoks yahudi, reform yahudi, siyonizm, tanah, israil ogul, musa'),
        ('d-hristiyan', 'Hristiyanlık', 'hristiyan, incil, kitabi mukaddes, teslis, pavlus, kilise, katolik, ortodoks, protestan, papa, vaftiz, ekmek sarap, evharistiya, konsil, isa, meryem, yeni ahit, eski ahit, sakrament, luther'),
        ('d-hint', 'Hint dinleri', 'hindu, brahma, visnu, siva, veda, upanisad, karma, samsara, kast, nirvana, buda, budizm, siddhartha, mahayana, theravada, cayn, caynizm, mahavira, sih, sihizm, nanak, beş k, bes k, gurdvara, sihler, sihlerin'),
        ('d-uzakdogu', 'Çin ve Japon dinleri', 'tao, taoizm, lao tzu, konfucyus, konfucyuculuk, sinto, sintoizm, kojiki, kami, yin yang'),
        ('d-iran', 'İran ve diğer dinler', 'zerdust, mazdeizm, ahura mazda, ahriman, avesta, mani, maniheizm, mecusi, dahme, mitra, sabii, sabiilik, yezidi, ezidi'),
    ],
}


def norm(s):
    s = s.replace('İ', 'i').replace('I', 'ı').lower()
    for a, b in (('â', 'a'), ('î', 'i'), ('û', 'u'), ('ı', 'i'), ('ç', 'c'), ('ğ', 'g'), ('ö', 'o'), ('ş', 's'), ('ü', 'u'), ('ê', 'e')):
        s = s.replace(a, b)
    s = re.sub(r"[’'ʿʾ`]", ' ', s)
    s = re.sub(r'[^a-z0-9]+', ' ', s)
    s = re.sub(r'([a-z])\1+', r'\1', s)
    s = re.sub(r'(?<= )[a-z](?= )', ' ', ' ' + s + ' ')
    return ' ' + ' '.join(s.split()) + ' '


def _derle():
    out = {}
    for alan, subs in AGAC.items():
        l = []
        for kid, ad, kokler in subs:
            pats = []
            for k in kokler.split(','):
                k = k.strip()
                if not k:
                    continue
                tam = k.startswith('=')
                k = norm(k.lstrip('=')).strip()
                if len(k) <= 3:
                    tam = True  # 'say', 'dem', 'et' gibi kısa kökler başka kelimelerin başını yakalamasın
                pats.append((re.compile(r' ' + re.escape(k) + (r' ' if tam else '')), len(k)))
            l.append((kid, ad, pats))
        out[alan] = l
    return out


DERLI = _derle()
# Hüküm/kavram adları başka konuların sorularında da cevap olarak geçer: yalnız başka eşleşme yoksa kazansın.
ZAYIF = {'f-hukum': 0.35, 't-kavram': 0.6, 'h-kavram': 0.6}
_IDF = {}


def _idf_hazirla():
    """Kökün özgüllüğü: alan içinde ne kadar az soruda geçiyorsa o kadar ağır (log N/df)."""
    import math
    metin = collections.defaultdict(list)
    for _, q in tum_sorular():
        metin[q['a']].append(norm(q['q']) + norm(q['s'][int(q['c'])]) + norm(q.get('x', '')))
    for alan, subs in DERLI.items():
        N = len(metin[alan]) or 1
        for kid, ad, pats in subs:
            for rx, L in pats:
                df = sum(1 for m in metin[alan] if rx.search(m))
                _IDF[(alan, rx.pattern)] = math.log((N + 1) / (df + 1)) + 0.5


def puanla(alan, soru, secenekler, dogru, aciklama):
    """Alan içindeki alt konulara puan: soru kökü 3, doğru cevap 2, açıklama 1 (eşleşen kökün uzunluğuyla ağırlıklı)."""
    alanlar = [(norm(soru), 3.0), (norm(secenekler[dogru]) if secenekler else ' ', 2.0), (norm(aciklama or ''), 1.0)]
    if not _IDF:
        _idf_hazirla()
    p = {}
    for kid, ad, pats in DERLI[alan]:
        s = 0.0
        z = ZAYIF.get(kid, 1.0)
        for rx, L in pats:
            for i, (metin, w) in enumerate(alanlar):
                if rx.search(metin):
                    s += w * _IDF.get((alan, rx.pattern), 1.0) * (1.0 if i == 0 else z)
        if s:
            p[kid] = s
    return p


def sinifla(alan, soru, secenekler, dogru, aciklama):
    p = puanla(alan, soru, secenekler, dogru, aciklama)
    if not p:
        return None, 0.0, p
    k = max(p, key=p.get)
    return k, p[k], p


def tum_sorular():
    out = []
    for n in range(1, 101):
        for i, q in enumerate(json.loads((ROOT / f'assets/content/sinav_{n:03d}.json').read_text(encoding='utf-8'))):
            out.append((f's:{n}:{i}', q))
    for i, q in enumerate(json.loads((ROOT / 'assets/content/sorular.json').read_text(encoding='utf-8'))):
        out.append((f'q:{i}', q))
    return out


if __name__ == '__main__':
    say = collections.Counter(); bos = collections.Counter(); alt = collections.Counter()
    for kid, q in tum_sorular():
        k, s, _ = sinifla(q['a'], q['q'], q['s'], int(q['c']), q.get('x', ''))
        say[q['a']] += 1
        if k is None:
            bos[q['a']] += 1
        else:
            alt[k] += 1
    for a in AGAC:
        print(f'{a:7s} {say[a]:5d} soru, eşleşmeyen {bos[a]:4d} (%{100 * bos[a] / say[a]:.0f})')
    print(sum(bos.values()), 'eşleşmeyen /', sum(say.values()))
    for a, subs in AGAC.items():
        print(a, ' · '.join(f'{kid}:{alt[kid]}' for kid, _, _ in subs))


# Konu bağlantıları: on = ön koşul, ilg = ilişkili (başka alandan olabilir), kars = karşılaştırılacak.
# "Sonra öğrenilecek" konular ön koşul ilişkisinin tersinden hesaplanır.
BAG = {
    'f-giris': dict(on=[], ilg=['k-giris']),
    'f-hukum': dict(on=['f-giris'], ilg=['f-delil']),
    'f-delil': dict(on=['f-hukum'], ilg=['h-kavram', 't-usul'], kars=['t-usul']),
    'f-taharet': dict(on=['f-hukum'], ilg=['f-namaz']),
    'f-namaz': dict(on=['f-taharet'], ilg=['f-cenaze', 'f-hac']),
    'f-cenaze': dict(on=['f-namaz'], ilg=['k-ahiret']),
    'f-oruc': dict(on=['f-hukum'], ilg=['f-zekat', 'f-kurban']),
    'f-zekat': dict(on=['f-hukum'], ilg=['f-oruc', 'f-muamelat']),
    'f-hac': dict(on=['f-namaz'], ilg=['f-kurban', 's-medine']),
    'f-kurban': dict(on=['f-hukum'], ilg=['f-hac', 'f-oruc']),
    'f-aile': dict(on=['f-hukum'], ilg=['f-miras', 'f-ceza']),
    'f-miras': dict(on=['f-aile'], ilg=['f-muamelat']),
    'f-muamelat': dict(on=['f-hukum'], ilg=['f-zekat', 'f-ceza']),
    'f-ceza': dict(on=['f-hukum'], ilg=['f-aile']),
    'f-mezhep': dict(on=['f-delil'], ilg=['m-fikhi']),
    'q-genel': dict(on=[], ilg=['t-usul']),
    'q-tarih': dict(on=['q-genel'], ilg=['s-halife', 'k-nubuvvet']),
    'q-tecvid': dict(on=['q-genel'], ilg=['q-kiraat']),
    'q-kiraat': dict(on=['q-tecvid', 'q-tarih'], ilg=['t-usul']),
    'q-kissa': dict(on=['q-genel'], ilg=['k-nubuvvet', 'd-yahudi']),
    'q-sure': dict(on=['q-genel'], ilg=['t-sure', 's-medine']),
    't-usul': dict(on=['q-tarih'], ilg=['f-delil'], kars=['f-delil']),
    't-tur': dict(on=['t-usul'], ilg=['t-tarih']),
    't-tarih': dict(on=['t-tur'], ilg=['t-eser', 'h-tarih']),
    't-eser': dict(on=['t-tarih'], ilg=['k-ekol']),
    't-sure': dict(on=['q-sure'], ilg=['q-kissa']),
    't-kavram': dict(on=['t-sure'], ilg=['k-iman']),
    'k-giris': dict(on=[], ilg=['f-giris']),
    'k-iman': dict(on=['k-giris'], ilg=['m-itikadi'], kars=['m-itikadi']),
    'k-allah': dict(on=['k-giris'], ilg=['k-akim']),
    'k-sifat': dict(on=['k-allah'], ilg=['k-ekol'], kars=['k-ekol']),
    'k-nubuvvet': dict(on=['k-allah'], ilg=['q-kissa', 'q-tarih']),
    'k-gayb': dict(on=['k-nubuvvet'], ilg=['k-ahiret']),
    'k-ahiret': dict(on=['k-gayb'], ilg=['f-cenaze']),
    'k-kader': dict(on=['k-sifat'], ilg=['k-ekol', 'm-itikadi']),
    'k-ekol': dict(on=['k-sifat', 'k-kader'], ilg=['m-itikadi', 't-eser'], kars=['m-itikadi']),
    'k-akim': dict(on=['k-allah'], ilg=['d-genel']),
    'h-kavram': dict(on=[], ilg=['f-delil']),
    'h-sayi': dict(on=['h-kavram'], kars=['h-sihhat']),
    'h-sihhat': dict(on=['h-kavram'], ilg=['h-ricâl'], kars=['h-sayi']),
    'h-ricâl': dict(on=['h-kavram'], ilg=['h-kusur']),
    'h-kopukluk': dict(on=['h-sihhat'], kars=['h-kusur']),
    'h-kusur': dict(on=['h-sihhat', 'h-ricâl'], kars=['h-kopukluk']),
    'h-tarih': dict(on=['h-kavram'], ilg=['s-emevi', 't-tarih']),
    'h-eser': dict(on=['h-tarih'], ilg=['h-metin']),
    'h-ilim': dict(on=['h-sihhat'], ilg=['h-eser']),
    'h-metin': dict(on=['h-kavram'], ilg=['h-eser']),
    's-cahiliye': dict(on=[], ilg=['d-genel']),
    's-mekke': dict(on=['s-cahiliye'], ilg=['s-sahabe']),
    's-medine': dict(on=['s-mekke'], ilg=['q-sure', 'f-hac']),
    's-sahabe': dict(on=['s-mekke'], ilg=['s-medine', 's-halife']),
    's-halife': dict(on=['s-medine'], ilg=['q-tarih', 'm-giris']),
    's-emevi': dict(on=['s-halife'], ilg=['m-itikadi', 'h-tarih']),
    's-devlet': dict(on=['s-emevi']),
    'm-giris': dict(on=['s-halife']),
    'm-itikadi': dict(on=['m-giris'], ilg=['k-ekol', 'k-iman', 'k-kader'], kars=['k-ekol']),
    'm-sia': dict(on=['m-giris'], ilg=['s-halife'], kars=['m-itikadi']),
    'm-fikhi': dict(on=['m-giris', 'f-delil'], ilg=['f-mezhep']),
    'm-tasavvuf': dict(on=['m-giris']),
    'm-modern': dict(on=['m-itikadi']),
    'd-genel': dict(on=[], ilg=['k-akim']),
    'd-yahudi': dict(on=['d-genel'], ilg=['q-kissa'], kars=['d-hristiyan']),
    'd-hristiyan': dict(on=['d-yahudi'], kars=['d-yahudi']),
    'd-hint': dict(on=['d-genel'], kars=['d-uzakdogu']),
    'd-uzakdogu': dict(on=['d-hint'], kars=['d-hint']),
    'd-iran': dict(on=['d-genel']),
}


def sira(alan):
    """Alan içi öğrenme sırası: ön koşullar önce (topolojik), eşitlikte ağaçtaki sıra."""
    ids = [kid for kid, _, _ in AGAC[alan]]
    kalan, out = list(ids), []
    while kalan:
        for k in kalan:
            if all(o in out or o not in ids for o in BAG[k].get('on', [])):
                out.append(k); kalan.remove(k); break
        else:
            raise ValueError(f'döngü: {kalan}')
    return out
