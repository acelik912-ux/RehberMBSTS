import 'kpss.dart';

class KpssSoru {
 final String id,dersId,soru,aciklama;
 final List<String> secenekler;
 final int dogru;
 const KpssSoru(this.id,this.dersId,this.soru,this.secenekler,this.dogru,this.aciklama);
}

const kpssSorulari=<KpssSoru>[
 KpssSoru('tr1','tr-anlam','“Soğuk bir tavırla konuştu.” cümlesinde “soğuk” sözcüğü hangi anlamda kullanılmıştır?',['Gerçek','Yan','Mecaz','Terim'],2,'Sıcaklık bildirmeyip ilgisiz ve mesafeli davranışı anlattığı için mecaz anlamdadır.'),
 KpssSoru('tr2','tr-cumle','“Sınavı kazanmak için her gün soru çözüyor.” cümlesinde hangi anlam ilişkisi vardır?',['Neden-sonuç','Amaç-sonuç','Koşul-sonuç','Karşılaştırma'],1,'Soru çözmenin hedefi sınavı kazanmaktır; amaç-sonuç ilişkisi vardır.'),
 KpssSoru('tr3','tr-paragraf','Paragrafın ana düşüncesi aşağıdakilerden hangisini ifade eder?',['Yalnızca örnekleri','Yazarın temel yargısını','Paragraftaki ilk cümleyi','Metindeki bütün özel adları'],1,'Ana düşünce paragrafın tamamını kapsayan temel yargıdır.'),
 KpssSoru('tr4','tr-yazim','Bağlaç olan “de/da”nın yazımı için hangisi doğrudur?',['Kendinden önceki sözcüğe bitişir','Ayrı yazılır','Her zaman kesmeyle ayrılır','Yalnızca cümle sonunda yazılır'],1,'Bağlaç olan de/da ayrı yazılır; bulunma hâli eki bitişiktir.'),
 KpssSoru('tr5','tr-dil','“Çocuk hızlı koştu.” cümlesinde “hızlı” sözcüğünün türü nedir?',['İsim','Sıfat','Zarf','Zamir'],2,'Hızlı sözcüğü koşma eyleminin nasıl yapıldığını bildirdiği için zarftır.'),
 KpssSoru('tr6','tr-mantik','A, B’den önce gelmektedir. Bu bilgi tek başına aşağıdakilerden hangisini kesinleştirir?',['A’nın C’den önce olduğunu','B’nin D’den önce olduğunu','A’nın B’den önce olduğunu','C’nin A’dan önce olduğunu'],2,'Verilen tek kesin ilişki A’nın B’den önce gelmesidir; başka ilişki varsayılamaz.'),
 KpssSoru('mat1','mat-sayi','|−8| işleminin sonucu kaçtır?',['−8','0','8','16'],2,'Mutlak değer sayının sıfıra uzaklığıdır; sonuç 8’dir.'),
 KpssSoru('mat2','mat-bolunme','Bir sayının 9 ile bölünebilmesi için hangi koşul gerekir?',['Son rakamı 9 olmalı','Rakamları toplamı 9’un katı olmalı','Son iki rakamı 9 olmalı','Sayı çift olmalı'],1,'9 ile bölünebilme kuralı rakamlar toplamının 9’un katı olmasıdır.'),
 KpssSoru('mat3','mat-oran','200 sayısının %15’i kaçtır?',['15','20','30','35'],2,'200×15/100=30.'),
 KpssSoru('mat4','mat-problem','3x+5=26 denkleminde x kaçtır?',['5','6','7','8'],2,'3x=21 olduğundan x=7’dir.'),
 KpssSoru('mat5','mat-geo','Bir üçgenin iç açılarının toplamı kaç derecedir?',['90','180','270','360'],1,'Öklid düzleminde üçgenin iç açıları toplamı 180 derecedir.'),
 KpssSoru('mat6','mat-veri','5 sayının aritmetik ortalaması 12 ise bu sayıların toplamı kaçtır?',['17','50','60','72'],2,'Toplam=ortalama×sayı adedi=12×5=60.'),
 KpssSoru('tar1','tar-turk','Türk adını devlet adı olarak kullanan ilk Türk devleti hangisidir?',['Asya Hun','Göktürk','Uygur','Karahanlı'],1,'Göktürkler Türk adını devlet adı olarak kullanan ilk devlet kabul edilir.'),
 KpssSoru('tar2','tar-islam','Dandanakan Savaşı hangi yılda yapılmıştır?',['751','1040','1071','1176'],1,'1040 Dandanakan Savaşı, Büyük Selçuklu Devleti’nin yükselişinde dönüm noktasıdır.'),
 KpssSoru('tar3','tar-osmanli','İstanbul’un fethi hangi yılda gerçekleşmiştir?',['1299','1402','1453','1517'],2,'İstanbul 1453 yılında Fatih Sultan Mehmet tarafından fethedilmiştir.'),
 KpssSoru('tar4','tar-islahat','Nizam-ı Cedid hareketi hangi padişah döneminde başlatılmıştır?',['II. Mahmut','III. Selim','Abdülmecit','II. Abdülhamit'],1,'Nizam-ı Cedid yenilikleri III. Selim dönemindedir.'),
 KpssSoru('tar5','tar-milli','Türkiye Büyük Millet Meclisi hangi tarihte açılmıştır?',['19 Mayıs 1919','23 Nisan 1920','29 Ekim 1923','24 Temmuz 1923'],1,'TBMM 23 Nisan 1920’de açılmıştır.'),
 KpssSoru('tar6','tar-ilke','Toplumda sınıf ve zümre ayrıcalıklarının reddedilmesi hangi Atatürk ilkesiyle doğrudan ilişkilidir?',['Devletçilik','Halkçılık','Milliyetçilik','İnkılapçılık'],1,'Halkçılık eşit yurttaşlık ve ayrıcalıkların reddi anlayışını içerir.'),
 KpssSoru('cog1','cog-konum','İki meridyen arasındaki yerel saat farkı yaklaşık kaç dakikadır?',['2','4','10','15'],1,'Dünya 24 saatte 360 derece döndüğünden her boylam derecesi 4 dakikaya karşılık gelir.'),
 KpssSoru('cog2','cog-iklim','Maki bitki örtüsü en çok hangi iklim tipiyle ilişkilidir?',['Karasal','Akdeniz','Tundra','Ekvatoral'],1,'Maki, Akdeniz ikliminin yaz kuraklığına uyum sağlamış çalı formasyonudur.'),
 KpssSoru('cog3','cog-nufus','Nüfus yoğunluğu hangi işlemle bulunur?',['Doğum sayısı / ölüm sayısı','Toplam nüfus / yüzölçümü','Göç / iş gücü','Nüfus artışı / doğum oranı'],1,'Aritmetik nüfus yoğunluğu toplam nüfusun yüzölçümüne bölünmesidir.'),
 KpssSoru('cog4','cog-ekonomi','Nadas uygulamasının temel nedenlerinden biri hangisidir?',['Aşırı nem','Yağış yetersizliği','Don olayının hiç görülmemesi','Toprağın tuzsuz olması'],1,'Yağışın yetersiz olduğu alanlarda toprağın su biriktirmesi için bir süre ekilmemesi nadas olarak adlandırılır.'),
 KpssSoru('ana1','anayasa-temel','Devletin klasik üç unsuru aşağıdakilerden hangisidir?',['Millet, hükümet, başkent','İnsan topluluğu, ülke, egemenlik','Anayasa, parlamento, mahkeme','Dil, din, kültür'],1,'Devletin temel unsurları insan topluluğu, ülke ve egemenliktir.'),
 KpssSoru('ana2','anayasa-hak','Seçme ve seçilme hakkı hangi hak grubundadır?',['Kişi hakları','Sosyal haklar','Siyasi haklar','Ekonomik haklar'],2,'Seçme ve seçilme hakkı kişinin devlet yönetimine katılımını sağlayan siyasi haktır.'),
 KpssSoru('ana3','anayasa-yasama','Kanun teklifi verme yetkisi kime aittir?',['Cumhurbaşkanına','Milletvekillerine','Danıştaya','Anayasa Mahkemesine'],1,'Mevcut anayasal sistemde kanun teklif etme yetkisi milletvekillerine aittir.'),
 KpssSoru('ana4','anayasa-yurutme','Kanun ile Cumhurbaşkanlığı kararnamesi çatışırsa hangisi uygulanır?',['Kararname','Kanun','İkisi de uygulanmaz','İlk çıkarılan düzenleme'],1,'Anayasa gereği kanun ile kararname çatışmasında kanun hükümleri uygulanır.'),
 KpssSoru('ana5','anayasa-yargi','İdari yargı alanındaki en yüksek mahkeme hangisidir?',['Yargıtay','Danıştay','Sayıştay','Uyuşmazlık Mahkemesi'],1,'Danıştay idari yargının en yüksek mahkemesidir.'),
 KpssSoru('ida1','idare-islem','İdari işlemin klasik unsurları arasında hangisi bulunmaz?',['Yetki','Şekil','Sebep','Kamuoyu'],3,'Klasik beş unsur yetki, şekil, sebep, konu ve amaçtır.'),
 KpssSoru('ida2','idare-faaliyet','İdari kolluğun temel amacı nedir?',['Suçtan sonra ceza vermek','Kamu düzenini önleyici biçimde korumak','Mahkeme kararı vermek','Kanun yapmak'],1,'İdari kolluk kamu düzenini korumaya yönelik önleyici faaliyettir.'),
 KpssSoru('ida3','idare-yargi','Hukuka aykırı idari işlemin ortadan kaldırılmasını amaçlayan dava hangisidir?',['Tam yargı','İptal','Ceza','Tespit'],1,'İptal davası hukuka aykırı idari işlemin ortadan kaldırılmasını amaçlar.'),
 KpssSoru('ida4','idare-merkez','İlçenin mülki idare amiri kimdir?',['Belediye başkanı','Vali','Kaymakam','İl genel meclisi başkanı'],2,'İlçede merkezî idarenin mülki idare amiri kaymakamdır.'),
 KpssSoru('ida5','idare-yerel','Anayasa’da sayılan mahallî idare türleri hangileridir?',['Bakanlık, valilik, kaymakamlık','İl özel idaresi, belediye, köy','Üniversite, belediye, bakanlık','Valilik, belediye, muhtarlık'],1,'Anayasa’nın 127. maddesinde il özel idaresi, belediye ve köy mahallî idareler olarak sayılır.'),
 KpssSoru('ida6','idare-belediye','Belediyenin karar organı hangisidir?',['Belediye başkanı','Belediye meclisi','Belediye encümeni','Valilik'],1,'Belediye meclisi belediyenin karar organıdır.'),
 KpssSoru('ida7','idare-memur','657 sayılı Devlet Memurları Kanunu hangi konuyu düzenler?',['Yalnızca belediye vergilerini','Devlet memurlarının statü, hak ve yükümlülüklerini','Ceza mahkemelerinin görevlerini','Siyasi partilerin kuruluşunu'],1,'657 sayılı Kanun memurların hizmet sınıfları, ödevleri, hakları, yasakları ve disiplin rejimini düzenler.'),
 KpssSoru('eko1','ekonomi-temel','Fırsat maliyeti neyi ifade eder?',['Üretim için ödenen toplam vergi','Vazgeçilen en iyi alternatifin değeri','Bir malın piyasa fiyatı','Toplam sabit maliyet'],1,'Fırsat maliyeti, seçim nedeniyle vazgeçilen en iyi alternatifin değeridir.'),
 KpssSoru('eko2','ekonomi-makro','Enflasyon aşağıdakilerden hangisidir?',['Tek bir malın fiyatının artması','Genel fiyat düzeyinin sürekli artması','Üretimin bir dönem azalması','İşsizliğin sıfırlanması'],1,'Enflasyon genel fiyat düzeyindeki sürekli artıştır.'),
 KpssSoru('eko3','ekonomi-para','Para politikasını yürüten temel kurum hangisidir?',['Belediye','Merkez bankası','Sayıştay','TBMM komisyonu'],1,'Para politikası merkez bankası tarafından yürütülür.'),
 KpssSoru('mal1','maliye-butce','Bütçe açığı hangi durumda ortaya çıkar?',['Gelirler giderlerden fazla olduğunda','Giderler gelirleri aştığında','Vergiler kaldırıldığında','Borç stoku sıfır olduğunda'],1,'Kamu giderlerinin gelirleri aşması bütçe açığı doğurur.'),
 KpssSoru('mal2','maliye-vergi','Katma Değer Vergisi hangi gruptadır?',['Doğrudan vergi','Dolaylı vergi','Servet vergisi','Gelir vergisi'],1,'KDV tüketim üzerinden alınan dolaylı vergidir.'),
 KpssSoru('yon1','kamu-yonetim','Weberyen bürokrasinin temel özelliklerinden biri hangisidir?',['Kişisel sadakat','Yazılı kurallar ve hiyerarşi','Kuralsızlık','Görevlerin belirsizliği'],1,'Weberyen bürokrasi yazılı kurallar, uzmanlaşma, hiyerarşi ve liyakate dayanır.'),
 KpssSoru('yon2','yonetim-politika','Kamu politikası sürecinin son aşamalarından biri hangisidir?',['Sorunun yok sayılması','Değerlendirme','Seçim kampanyası','Özel hukuk sözleşmesi'],1,'Politika uygulamasından sonra çıktı ve sonuçların değerlendirilmesi yapılır.'),
 KpssSoru('hak1','insan-haklari','İnsan Hakları Evrensel Bildirgesi hangi yıl kabul edilmiştir?',['1919','1945','1948','1950'],2,'Birleşmiş Milletler Genel Kurulu Bildirgeyi 1948’de kabul etmiştir.'),
 KpssSoru('ulus1','uluslararasi','NATO’nun temel niteliği hangisidir?',['Ekonomik bütünleşme birliği','Kolektif savunma örgütü','İnsan hakları mahkemesi','Küresel ticaret mahkemesi'],1,'NATO kolektif savunma esasına dayanan uluslararası örgüttür.'),
];
