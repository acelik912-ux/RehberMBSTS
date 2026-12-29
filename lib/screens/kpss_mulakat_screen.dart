import 'package:flutter/material.dart';
import '../app_state.dart';

const _mYesil=Color(0xFF174C43);
const _mAltin=Color(0xFFC49A3A);
const _mZemin=Color(0xFFF5F3ED);
const _mYazi=Color(0xFF202B27);
const _mSoluk=Color(0xFF64716B);

class _MulakatKonu {
 final String grup,soru,iskelet,ekSoru;
 const _MulakatKonu(this.grup,this.soru,this.iskelet,this.ekSoru);
}
const _mulakatSorulari=<_MulakatKonu>[
 _MulakatKonu('Motivasyon ve temsil','Neden kaymakam olmak istiyorsunuz?','Kamu hizmeti motivasyonunu kişisel unvan beklentisinden ayır. İlçe düzeyinde koordinasyon, vatandaşla doğrudan temas, hukuka bağlılık ve kamu yararı üzerinden cevapla. Somut bir hizmet örneğiyle bitir.','Kaymakamlığın en zor yönü sizce nedir?'),
 _MulakatKonu('Motivasyon ve temsil','İyi bir mülki idare amirinin üç temel niteliği ne olmalıdır?','Hukuka bağlılık, adalet ve tarafsızlık; kriz anında karar ve koordinasyon; vatandaşla açık iletişim. Her niteliği kısa bir davranış örneğiyle açıkla.','Bu niteliklerden hangisini geliştirmeye çalışıyorsunuz?'),
 _MulakatKonu('Motivasyon ve temsil','Kamu görevlisi siyasi tarafsızlığını nasıl korur?','Anayasal ilkeler ve kanuni görev çerçevesinde hareket et. Hizmette eşitlik, ayrımcılık yapmama, kişisel görüşü kamu kararına taşımama ve kayıtlı/şeffaf süreçleri vurgula.','Taraflı davranmanız istendiğinde ne yaparsınız?'),
 _MulakatKonu('Motivasyon ve temsil','Kamu yararı ile bireysel talep çatışırsa nasıl karar verirsiniz?','Önce hukuki yetki ve dayanağı belirle; sonra somut olguları, ölçülülüğü ve eşitlik ilkesini değerlendir. Kararı gerekçelendir, ilgilisine açıkla ve itiraz yollarını göster.','Acil bir durumda bu değerlendirmeyi nasıl hızlandırırsınız?'),
 _MulakatKonu('Motivasyon ve temsil','Vatandaşın sert ve öfkeli tepkisi karşısında nasıl davranırsınız?','Sakin kal, sözünü kesmeden dinle, sorunu ve aciliyeti netleştir. Yetki alanını açıkla, çözüm takvimi ver, kayıt altına al ve sonucu takip et.','Talep hukuka aykırıysa nasıl açıklarsınız?'),
 _MulakatKonu('İdare ve mevzuat','Merkezden yönetim ile yerinden yönetim arasındaki fark nedir?','Merkezden yönetimde hizmet ve karar yetkisi merkezî idare bünyesinde yürür. Yerinden yönetimde ayrı kamu tüzel kişileri belirli hizmetleri veya yerel ortak ihtiyaçları kendi organlarıyla yürütür. İdarenin bütünlüğü anayasal araçlarla korunur.','Belediye neden bakanlığın taşra birimi değildir?'),
 _MulakatKonu('İdare ve mevzuat','Hiyerarşi ile idari vesayeti nasıl ayırırsınız?','Hiyerarşi aynı kamu tüzel kişiliği içindeki ast-üst ilişkisidir. İdari vesayet farklı kamu tüzel kişileri arasında, yalnızca kanunun verdiği kapsam ve usulle kullanılan sınırlı denetimdir.','Belediye kararları üzerinde vesayet denetimine örnek verin.'),
 _MulakatKonu('İdare ve mevzuat','İdarenin kanuniliği ilkesi ne anlama gelir?','İdarenin kuruluşu, görev ve yetkileri hukuki dayanağa sahip olmalıdır. Kamu gücü keyfî kullanılamaz; yetki, usul, sebep, konu ve amaç yönlerinden hukuk denetimi yapılır.','Yetkisiz bir makamın işlem tesis ettiğini fark ederseniz ne yaparsınız?'),
 _MulakatKonu('İdare ve mevzuat','Kamu hizmetinin temel ilkeleri nelerdir?','Süreklilik, eşitlik, tarafsızlık ve değişen ihtiyaçlara uyarlama ilkelerini açıkla. Hizmetin erişilebilir ve ölçülebilir olmasını, kaynakların etkili kullanılmasını ekle.','Kaynak kısıtlıysa eşit hizmeti nasıl sağlarsınız?'),
 _MulakatKonu('İdare ve mevzuat','Vali ile kaymakamın görev alanını nasıl açıklarsınız?','İkisi de mülki idare amiridir. Vali il düzeyinde, kaymakam ilçe düzeyinde merkezî idareyi temsil eder; görev ve yetkileri Anayasa, 5442 sayılı Kanun ve özel mevzuata dayanır.','Kaymakam belediye başkanının amiri midir?'),
 _MulakatKonu('Yerel yönetimler','Belediyelerle merkezî idare arasındaki görev paylaşımı neden önemlidir?','Mahallî müşterek ihtiyaçlar yerel yönetimlerin; ülke çapında birlik ve merkezî hizmet gerektiren işler merkezî idarenin görev alanındadır. Koordinasyon, kaynak paylaşımı ve yetki sınırlarının açıklığı hizmet tekrarını önler.','İki kurum aynı hizmeti üstlenirse nasıl koordinasyon kurarsınız?'),
 _MulakatKonu('Yerel yönetimler','İlçenizde genç işsizliğiyle mücadele için nasıl bir çalışma yürütürsünüz?','Önce yerel veri ve paydaş haritası çıkar. İŞKUR, belediye, eğitim kurumları, meslek kuruluşları ve özel sektörle beceri-eğitim-istihdam eşleştirmesi kur. Hedef, bütçe, takvim ve ölçülebilir sonuç belirle.','Çalışmanın başarılı olduğunu hangi göstergelerle anlarsınız?'),
 _MulakatKonu('Yerel yönetimler','Yerel kalkınmayı desteklemek için ilk üç önceliğiniz ne olur?','İlçenin güçlü ve zayıf yönlerini veriyle belirle. İstihdam ve üretim, eğitim-beceri, ulaşım ve temel hizmetlere erişim başlıklarını yerel paydaşlarla önceliklendir. Kısa ve uzun vadeli hedefleri ayır.','Kısıtlı bütçede önceliği nasıl belirlersiniz?'),
 _MulakatKonu('Kriz ve koordinasyon','Deprem veya büyük afet anında ilk yönetim öncelikleriniz nelerdir?','Can güvenliği ve arama-kurtarma; kriz merkezi ve görev paylaşımı; haberleşme ve doğru bilgi; sağlık, barınma, beslenme ve lojistik; hassas grupların korunması. Yetkili kurumların plan ve komuta zincirine bağlı kal.','Sosyal medyada yayılan yanlış bilgiye nasıl müdahale edersiniz?'),
 _MulakatKonu('Kriz ve koordinasyon','İlçede toplumsal gerginlik yaşanırsa nasıl hareket edersiniz?','Önce güvenliği ve temel hakları birlikte gözet. Tarafları dinle, doğrulanmış bilgiyle hareket et, ayrımcılığı önle, ilgili kurumlarla koordinasyon kur ve şeffaf bilgilendirme yap. Gereksiz güç kullanımından kaçın.','Barışçıl toplantı ile kamu düzeni ihtiyacını nasıl dengelersiniz?'),
 _MulakatKonu('Kriz ve koordinasyon','Kurumlar arası anlaşmazlık kamu hizmetini aksatıyorsa ne yaparsınız?','Yetki ve sorumlulukları mevzuata göre netleştir. Ortak hedef, sorumlu kurum, takvim ve veri paylaşımı belirle. Görüş ayrılığını yazılı kayda geçir; çözülemeyen yetki uyuşmazlığını usulüne uygun üst makama taşı.','Bir kurum iş birliğine yanaşmazsa hangi adımları atarsınız?'),
 _MulakatKonu('Kriz ve koordinasyon','Göç ve uyum konusunda ilçe düzeyinde nasıl bir yaklaşım izlersiniz?','İnsan onuru ve hukuka uygunluğu esas al. Eğitim, sağlık, sosyal destek, kayıt ve güvenlik hizmetlerinde kurum koordinasyonu kur. Yerel halkla iletişim ve sosyal uyumu destekle; veriye dayalı ihtiyaç analizi yap.','Kaynakların adil dağıtımını nasıl sağlarsınız?'),
 _MulakatKonu('Güncel politika ve etik','Dijitalleşme kamu hizmetlerini nasıl iyileştirir?','Başvuru süresini azaltma, erişilebilirlik, şeffaf takip ve veri temelli karar avantajlarını açıkla. Kişisel verilerin korunması, siber güvenlik, dijital uçurum ve yüz yüze erişim ihtiyacını da belirt.','Dijital hizmet kullanamayan vatandaşlar için ne yaparsınız?'),
 _MulakatKonu('Güncel politika ve etik','Kamu yönetiminde hesap verebilirlik neden önemlidir?','Kamu gücü ve kaynakları toplum adına kullanılır. Kararların gerekçeli, izlenebilir ve denetlenebilir olması güveni artırır; performans ve sonuçların açıklanması kaynak israfını azaltır.','Hesap verebilirlik ile hızlı karar almayı nasıl dengelersiniz?'),
 _MulakatKonu('Güncel politika ve etik','Çıkar çatışmasıyla karşılaşırsanız nasıl davranırsınız?','Durumu erken tespit et, ilgili mevzuat ve etik kuralları uygula, karardan çekilme veya bildirim yükümlülüğünü yerine getir, kayıt ve şeffaflık sağla. Kamu görevi kişisel menfaat için kullanılamaz.','Yakınınızın başvurusu önünüze gelirse ne yaparsınız?'),
];

class KpssMulakatScreen extends StatefulWidget{
 const KpssMulakatScreen({super.key});
 @override State<KpssMulakatScreen> createState()=>_KpssMulakatScreenState();
}
class _KpssMulakatScreenState extends State<KpssMulakatScreen>{
 String _key(int i)=>'kpss:v1:mulakat:$i';
 @override Widget build(BuildContext context){
  final tamam=_mulakatSorulari.asMap().entries.where((e)=>store.visual[_key(e.key)]==true).length;
  final gruplar=_mulakatSorulari.map((e)=>e.grup).toSet().toList();
  return Scaffold(backgroundColor:_mZemin,appBar:AppBar(backgroundColor:_mYesil,foregroundColor:Colors.white,title:const Text('Kaymakamlık sözlü mülakat')),body:ListenableBuilder(listenable:store,builder:(context,_)=>ListView(padding:const EdgeInsets.fromLTRB(14,14,14,30),children:[
   Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:_mYesil,borderRadius:BorderRadius.circular(18)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Text('Cevap verirken kullanacağın yöntem',style:TextStyle(color:Colors.white,fontWeight:FontWeight.w900,fontSize:17)),
    const SizedBox(height:7),
    const Text('1. Soruyu doğrudan cevapla. 2. Hukuki ilkeyi veya dayanağı açıkla. 3. İlçe hayatından uygulanabilir bir örnek ver. 4. Kısa bir sonuç cümlesiyle bitir.',style:TextStyle(color:Color(0xFFE6F0EA),height:1.45)),
    const SizedBox(height:12),
    Row(children:[Expanded(child:Text('$tamam/${_mulakatSorulari.length} soru çalışıldı',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800))),Text('%${(tamam/_mulakatSorulari.length*100).round()}',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w900))]),
    const SizedBox(height:6),
    ClipRRect(borderRadius:BorderRadius.circular(6),child:LinearProgressIndicator(value:tamam/_mulakatSorulari.length,minHeight:8,color:_mAltin,backgroundColor:Colors.white24)),
   ])),
   const SizedBox(height:12),
   _rubrik(),
   for(final grup in gruplar)...[
    Padding(padding:const EdgeInsets.fromLTRB(3,16,3,7),child:Text(grup,style:const TextStyle(color:_mYesil,fontSize:17,fontWeight:FontWeight.w900))),
    for(final e in _mulakatSorulari.asMap().entries.where((e)=>e.value.grup==grup))_soruKarti(e.key,e.value),
   ],
  ])));
 }
 Widget _rubrik(){
  const kriterler=['Cevap doğrudan soruya odaklandı.','Hukuki ilke ve yetki sınırı doğru açıklandı.','Somut ve uygulanabilir örnek verildi.','Kısa, anlaşılır ve sakin konuşuldu.','Kamu yararı, tarafsızlık ve eşitlik gözetildi.'];
  return Card(color:Colors.white,elevation:0,child:Padding(padding:const EdgeInsets.all(13),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   const Text('Kendini değerlendirme ölçütleri',style:TextStyle(color:_mYazi,fontWeight:FontWeight.w900,fontSize:15)),
   const SizedBox(height:4),const Text('Her sözlü çalışma sonunda bu ölçütleri kontrol et.',style:TextStyle(color:_mSoluk,fontSize:12.5)),
   ...List<Widget>.generate(kriterler.length,(i)=>CheckboxListTile(dense:true,contentPadding:EdgeInsets.zero,activeColor:_mYesil,value:store.visual['kpss:v1:mulakat:rubrik:$i']==true,title:Text(kriterler[i],style:const TextStyle(color:_mYazi,fontSize:13)),onChanged:(v){final k='kpss:v1:mulakat:rubrik:$i';if(v==true){store.visual[k]=true;}else{store.visual.remove(k);}store.save();})),
  ])));
 }
 Widget _soruKarti(int i,_MulakatKonu e){
  final key=_key(i);final bitti=store.visual[key]==true;
  return Card(color:Colors.white,elevation:0,margin:const EdgeInsets.only(bottom:8),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14),side:BorderSide(color:bitti?const Color(0xFF9BC5A8):const Color(0x1A174C43))),child:ExpansionTile(tilePadding:const EdgeInsets.symmetric(horizontal:13,vertical:3),childrenPadding:const EdgeInsets.fromLTRB(13,0,13,13),leading:CircleAvatar(radius:15,backgroundColor:_mYesil.withValues(alpha:.1),child:Text('${i+1}',style:const TextStyle(color:_mYesil,fontWeight:FontWeight.w900,fontSize:12))),title:Text(e.soru,style:const TextStyle(color:_mYazi,fontWeight:FontWeight.w800,fontSize:14)),subtitle:Text(bitti?'Çalışıldı':'Cevap iskeletini aç',style:TextStyle(color:bitti?_mYesil:_mSoluk,fontSize:11.5)),trailing:Icon(bitti?Icons.check_circle:Icons.keyboard_arrow_down,color:bitti?_mYesil:_mSoluk),children:[
   Container(padding:const EdgeInsets.all(11),decoration:BoxDecoration(color:const Color(0xFFF3F6F3),borderRadius:BorderRadius.circular(10)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Text('CEVAP İSKELETİ',style:TextStyle(color:_mYesil,fontWeight:FontWeight.w900,fontSize:10.5,letterSpacing:.6)),
    const SizedBox(height:5),Text(e.iskelet,style:const TextStyle(color:_mYazi,fontSize:13.2,height:1.45)),
    const SizedBox(height:10),const Text('TAKİP SORUSU',style:TextStyle(color:_mYesil,fontWeight:FontWeight.w900,fontSize:10.5,letterSpacing:.6)),
    const SizedBox(height:4),Text(e.ekSoru,style:const TextStyle(color:_mYazi,fontSize:13.2)),
   ])),
   const SizedBox(height:8),
   CheckboxListTile(contentPadding:EdgeInsets.zero,dense:true,activeColor:_mYesil,value:bitti,title:Text(bitti?'Bu soruyu sözlü olarak çalıştım':'Bu soruya 1–2 dakika cevap verdim',style:const TextStyle(color:_mYazi,fontWeight:FontWeight.w700,fontSize:13)),onChanged:(v){if(v==true){store.visual[key]=true;}else{store.visual.remove(key);}store.save();}),
  ]));
 }
}
