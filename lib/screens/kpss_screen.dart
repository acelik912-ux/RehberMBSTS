import 'package:flutter/material.dart';
import '../kpss.dart';
import '../kpss_sorular.dart';
import '../app_state.dart';
import '../widgets/rich_body.dart';
import '../widgets/context_note_section.dart';
import 'kpss_mulakat_screen.dart';

const _yesil=Color(0xFF174C43),_altin=Color(0xFFC49A3A),_zemin=Color(0xFFF5F3ED),_yazi=Color(0xFF202B27),_soluk=Color(0xFF64716B);
String _anahtar(int gun,String tur,String id)=>'kpss:v1:$gun:$tur:$id';

class KpssScreen extends StatefulWidget {
 const KpssScreen({super.key});
 @override State<KpssScreen> createState()=>_KpssScreenState();
}
class _KpssScreenState extends State<KpssScreen>{
 late int _seciliGun;
 final ScrollController _scrollController=ScrollController();
 @override void initState(){super.initState();_seciliGun=_ilkEksikGun();}
 @override void dispose(){_scrollController.dispose();super.dispose();}
 void _gunSec(int no)=>setState(()=>_seciliGun=no);
 int _ilkEksikGun(){for(final g in kpssGunProgrami){if(_tamamlanan(g)<_toplam(g))return g.no;}return 1;}
 List<KpssSoru> _gunSorulari(KpssGun g)=>[for(final d in g.dersler) for(final s in kpssSorulari) if(s.dersId==d.id)s];
 int _toplam(KpssGun g)=>g.dersler.length+g.gorevler.length+_gunSorulari(g).length;
 int _tamamlanan(KpssGun g){
  var n=0;
  for(final d in g.dersler){if(store.visual[_anahtar(g.no,'ders',d.id)]==true)n++;}
  for(var i=0;i<g.gorevler.length;i++){if(store.visual[_anahtar(g.no,'gorev',i.toString())]==true)n++;}
  for(final s in _gunSorulari(g)){if(store.visual[_anahtar(g.no,'soru','${s.id}:kontrol')]==true)n++;}
  return n;
 }
 double _oran(KpssGun g)=>_toplam(g)==0?0.0:_tamamlanan(g)/_toplam(g);
 void _isaretle(String key,bool v){if(v){store.visual[key]=true;}else{store.visual.remove(key);}store.save();setState((){});}
 @override Widget build(BuildContext context)=>ListenableBuilder(listenable:store,builder:(context,_){
  final tamamGun=kpssGunProgrami.where((g)=>_oran(g)>=1).length;
  final tumIs=kpssGunProgrami.fold<int>(0,(s,g)=>s+_toplam(g));
  final bitenIs=kpssGunProgrami.fold<int>(0,(s,g)=>s+_tamamlanan(g));
  final secili=kpssGunProgrami[_seciliGun-1];
  return Scaffold(backgroundColor:_zemin,appBar:AppBar(backgroundColor:_yesil,foregroundColor:Colors.white,title:const Text('KPSS çalışma merkezi',style:TextStyle(fontWeight:FontWeight.w800)),actions:[IconButton(tooltip:'İlk tamamlanmamış güne git',onPressed:()=>_gunSec(_ilkEksikGun()),icon:const Icon(Icons.flag_outlined))]),
   body:ListView(controller:_scrollController,key:const PageStorageKey('kpss-calisma-merkezi'),padding:const EdgeInsets.fromLTRB(14,12,14,36),children:[
    _ustKart(tamamGun,bitenIs,tumIs),
    const SizedBox(height:9),
    _mulakatKarti(context),
    const SizedBox(height:8),
    _dagilimKarti(),
    const SizedBox(height:14),
    const Text('Çalışma günleri',style:TextStyle(fontSize:19,fontWeight:FontWeight.w900,color:_yazi)),
    const SizedBox(height:4),
    const Text('Bir gün seç. O güne ait bütün ders anlatımları, örnekler ve kontrol görevleri aşağıda açılır. Günler birbirinden bağımsızdır; istediğin güne dönebilirsin.',style:TextStyle(color:_soluk,height:1.4)),
    const SizedBox(height:10),
    for(var hafta=1;hafta<=36;hafta++)...[
     _haftaKart(hafta),
     if(_seciliGun>=((hafta-1)*6+1)&&_seciliGun<=hafta*6)...[
      const SizedBox(height:18),
      _gunIcerigi(secili),
     ],
    ],
   ]));
 });

 Widget _dagilimKarti()=>Card(color:Colors.white,elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15),side:const BorderSide(color:Color(0x223F6D58))),child:ExpansionTile(key:const PageStorageKey('kpss-resmi-dagilimlar'),
  leading:const Icon(Icons.pie_chart_outline,color:_yesil),title:const Text('Resmî sınav dağılımları',style:TextStyle(color:_yazi,fontWeight:FontWeight.w900)),subtitle:const Text('P3 · P32 · Kaymakamlık',style:TextStyle(color:_soluk,fontSize:12)),
  children:[
   const ListTile(title:Text('KPSS P3',style:TextStyle(fontWeight:FontWeight.w800,color:_yazi)),subtitle:Text('Genel Yetenek %50 · Genel Kültür %50',style:TextStyle(color:_soluk))),
   const ListTile(title:Text('KPSS P32 (2026 kılavuzu)',style:TextStyle(fontWeight:FontWeight.w800,color:_yazi)),subtitle:Text('GY %10 · GK %10 · Hukuk %20 · İktisat %15 · Maliye %15 · Kamu Yönetimi %30',style:TextStyle(color:_soluk))),
   const ListTile(title:Text('Kaymakamlık (2027 ilanı)',style:TextStyle(fontWeight:FontWeight.w800,color:_yazi)),subtitle:Text('120 soru · 165 dakika. GYGK 38 soru; alan bilgisi 82 soru. Türkçe 20, Atatürk 5, sosyo-ekonomik yapı 8, demokrasi/insan hakları 5; Anayasa 20, İdare 22, idari yapı 16, mahallî idareler 13, ekonomi 11.',style:TextStyle(color:_soluk))),
   const Padding(padding:EdgeInsets.fromLTRB(16,0,16,12),child:Text('Dağılımlar ilgili yılın resmî kılavuz ve ilanına göredir; yeni sınav yılı için yeniden kontrol et.',style:TextStyle(color:_soluk,fontSize:11.5))),
  ]));

 Widget _mulakatKarti(BuildContext context)=>Card(color:Colors.white,elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15),side:const BorderSide(color:Color(0x223F6D58))),child:ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:14,vertical:5),leading:Container(width:42,height:42,decoration:BoxDecoration(color:_altin.withValues(alpha:.16),borderRadius:BorderRadius.circular(12)),child:const Icon(Icons.record_voice_over_outlined,color:_yesil)),title:const Text('Kaymakamlık sözlü mülakat',style:TextStyle(color:_yazi,fontWeight:FontWeight.w900)),subtitle:const Text('20 örnek soru · cevap iskeletleri · kendini değerlendirme',style:TextStyle(color:_soluk,fontSize:12)),trailing:const Icon(Icons.chevron_right,color:_yesil),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const KpssMulakatScreen()))));
 Widget _ustKart(int tamamGun,int bitenIs,int tumIs){
  final oran=tumIs==0?0.0:bitenIs/tumIs;
  return Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(gradient:const LinearGradient(colors:[_yesil,Color(0xFF276B5D)],begin:Alignment.topLeft,end:Alignment.bottomRight),borderRadius:BorderRadius.circular(22)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   const Text('KPSS P3 / P32 + Kaymakamlık',style:TextStyle(color:Colors.white,fontSize:20,fontWeight:FontWeight.w900)),
   const SizedBox(height:4),const Text('P3 genel yetenek-genel kültür · P32 alan dersleri · Kaymakamlık yazılı ve sözlü hazırlığı',style:TextStyle(color:Color(0xFFE3EFE9),height:1.35)),
   const SizedBox(height:14),Row(children:[_istatistik('$tamamGun/216','Tamamlanan gün'),const SizedBox(width:10),_istatistik('$bitenIs/$tumIs','Tamamlanan görev')]),
   const SizedBox(height:12),ClipRRect(borderRadius:BorderRadius.circular(8),child:LinearProgressIndicator(value:oran,minHeight:9,backgroundColor:Colors.white24,color:_altin)),
   const SizedBox(height:6),Text('Genel ilerleme %${(oran*100).round()}',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700)),
  ]));
 }
 Widget _istatistik(String sayi,String etiket)=>Expanded(child:Container(padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:Colors.white.withValues(alpha:.12),borderRadius:BorderRadius.circular(12)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(sayi,style:const TextStyle(color:Colors.white,fontSize:18,fontWeight:FontWeight.w900)),Text(etiket,style:const TextStyle(color:Color(0xFFE3EFE9),fontSize:11.5))])));
 Widget _haftaKart(int hafta){
  final gunler=kpssGunProgrami.where((g)=>g.hafta==hafta).toList();
  final tamam=gunler.where((g)=>_oran(g)>=1).length;
  final acik=_seciliGun>=((hafta-1)*6+1)&&_seciliGun<=hafta*6;
  final haftaOrani=gunler.fold<double>(0,(s,g)=>s+_oran(g))/6;
  return Card(margin:const EdgeInsets.only(bottom:7),color:Colors.white,elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14),side:BorderSide(color:acik?_altin:const Color(0x1A174C43),width:acik?1.6:1)),child:ExpansionTile(key:PageStorageKey('kpss-hafta-$hafta'),initiallyExpanded:acik,tilePadding:const EdgeInsets.symmetric(horizontal:13,vertical:2),childrenPadding:const EdgeInsets.fromLTRB(10,0,10,12),title:Text('$hafta. Hafta',style:const TextStyle(fontWeight:FontWeight.w800,color:_yazi)),subtitle:Text('$tamam/6 gün tamamlandı',style:const TextStyle(color:_soluk,fontSize:12)),trailing:SizedBox(width:52,child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text('%${(haftaOrani*100).round()}',style:const TextStyle(fontWeight:FontWeight.w800,color:_yesil)),const SizedBox(height:3),ClipRRect(borderRadius:BorderRadius.circular(5),child:LinearProgressIndicator(value:haftaOrani,minHeight:5,color:_yesil,backgroundColor:const Color(0xFFE5E9E5)))])),children:[
   GridView.builder(key:PageStorageKey('kpss-gun-grid-$hafta'),shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),itemCount:gunler.length,gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:3,mainAxisSpacing:8,crossAxisSpacing:8,childAspectRatio:2.25),itemBuilder:(context,i){
    final g=gunler[i];final secili=g.no==_seciliGun;final bitti=_oran(g)>=1;
    return OutlinedButton(style:OutlinedButton.styleFrom(backgroundColor:secili?_yesil:(bitti?const Color(0xFFE6F1EA):Colors.white),foregroundColor:secili?Colors.white:_yazi,side:BorderSide(color:secili?_yesil:(bitti?const Color(0xFF8EB99C):const Color(0xFFD8DED9))),padding:const EdgeInsets.symmetric(horizontal:4,vertical:5),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(11))),onPressed:()=>_gunSec(g.no),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text('${g.no}. Gün',style:const TextStyle(fontWeight:FontWeight.w900,fontSize:14)),const SizedBox(height:2),Row(mainAxisAlignment:MainAxisAlignment.center,children:[Icon(bitti?Icons.check_circle:Icons.circle_outlined,size:12,color:secili?Colors.white:_yesil),const SizedBox(width:4),Text('${_tamamlanan(g)}/${_toplam(g)}',style:TextStyle(fontSize:10.5,color:secili?Colors.white:_soluk))])]));
   })
  ]));
 }
 Widget _gunIcerigi(KpssGun g){
  final tamam=_tamamlanan(g),toplam=_toplam(g),oran=_oran(g);
  return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:_yesil,borderRadius:BorderRadius.circular(18)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[Expanded(child:Text(g.baslik,style:const TextStyle(color:Colors.white,fontSize:19,fontWeight:FontWeight.w900))),Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),decoration:BoxDecoration(color:_altin,borderRadius:BorderRadius.circular(20)),child:Text('$tamam/$toplam',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800)))]),
    const SizedBox(height:5),Text(g.odak,style:const TextStyle(color:Color(0xFFE4EEE8),height:1.35)),
   Align(alignment:Alignment.centerRight,child:TextButton.icon(onPressed:()=>_scrollController.animateTo(0,duration:const Duration(milliseconds:280),curve:Curves.easeInOut),icon:const Icon(Icons.list,color:Colors.white,size:17),label:const Text('Gün listesine dön',style:TextStyle(color:Colors.white,fontSize:12)))),
    const SizedBox(height:10),ClipRRect(borderRadius:BorderRadius.circular(6),child:LinearProgressIndicator(value:oran,minHeight:8,color:_altin,backgroundColor:Colors.white24)),
    const SizedBox(height:5),Text(oran>=1?'Bu günün bütün görevleri tamamlandı.':'Bu günün %${(oran*100).round()} tamamlandı.',style:const TextStyle(color:Colors.white,fontSize:12,fontWeight:FontWeight.w700)),
   ])),
   if(g.tekrarGunu)...[const SizedBox(height:10),_bilgi('Tekrar günü','Yeni konu yükleme; haftanın konularını kitaba bakmadan hatırla, karma test çöz ve eksiklerini belirle.')],
   if(g.denemeGunu)...[const SizedBox(height:10),_bilgi('Deneme haftası','Süre tutarak deneme çöz; yalnızca puana değil yanlışlarının nedenine de bak.')],
   ContextNoteSection(entryId: 'kpss:gun:${g.no}', title: 'KPSS · ${g.no}. Gün notları'),
   const SizedBox(height:14),const Text('Bugünün dersleri',style:TextStyle(fontSize:18,fontWeight:FontWeight.w900,color:_yazi)),const SizedBox(height:8),
   for(final d in g.dersler)_dersKarti(g,d),
   if(_gunSorulari(g).isNotEmpty)...[
    const SizedBox(height:8),
    const Text('Günün soru çalışması',style:TextStyle(fontSize:18,fontWeight:FontWeight.w900,color:_yazi)),
    const SizedBox(height:7),
    for(final s in _gunSorulari(g))_KpssSoruKart(key:ValueKey('kpss-soru-${g.no}-${s.id}'),gun:g,soru:s),
   ],
   const SizedBox(height:8),const Text('Günlük kontrol listem',style:TextStyle(fontSize:18,fontWeight:FontWeight.w900,color:_yazi)),const SizedBox(height:4),
   const Text('Her görevi gerçekten bitirdiğinde işaretle. İşaretler uygulama verilerine kaydedilir.',style:TextStyle(color:_soluk,fontSize:12.5)),
   Card(color:Colors.white,elevation:0,child:Column(children:[...g.gorevler.asMap().entries.map((entry)=>CheckboxListTile(key:ValueKey('kpss-gorev-${g.no}-${entry.key}'),dense:false,activeColor:_yesil,controlAffinity:ListTileControlAffinity.leading,value:store.visual[_anahtar(g.no,'gorev',entry.key.toString())]==true,title:Text(entry.value,style:const TextStyle(color:_yazi,fontSize:14)),onChanged:(v)=>_isaretle(_anahtar(g.no,'gorev',entry.key.toString()),v==true)))])),
   const SizedBox(height:10),Row(children:[
    Expanded(child:OutlinedButton.icon(onPressed:g.no>1?()=>_gunSec(g.no-1):null,icon:const Icon(Icons.chevron_left),label:const Text('Önceki gün'))),
    const SizedBox(width:8),Expanded(child:FilledButton.icon(style:FilledButton.styleFrom(backgroundColor:_yesil),onPressed:g.no<kpssToplamGun?()=>_gunSec(g.no+1):null,icon:const Icon(Icons.chevron_right),label:const Text('Sonraki gün')))
   ])
  ]);
 }
 Widget _dersKarti(KpssGun gun,KpssDers d){
  final key=_anahtar(gun.no,'ders',d.id),bitti=store.visual[key]==true;
  return Card(color:Colors.white,elevation:0,margin:const EdgeInsets.only(bottom:10),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15),side:BorderSide(color:bitti?const Color(0xFF9BC5A8):const Color(0x1A174C43))),child:Padding(padding:const EdgeInsets.fromLTRB(13,11,13,12),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Container(width:38,height:38,decoration:BoxDecoration(color:_yesil.withValues(alpha:.10),borderRadius:BorderRadius.circular(11)),child:const Icon(Icons.menu_book_outlined,color:_yesil)),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(d.alan.toUpperCase(),style:const TextStyle(color:_yesil,fontSize:10.5,fontWeight:FontWeight.w900,letterSpacing:.7)),const SizedBox(height:2),Text(d.baslik,style:const TextStyle(color:_yazi,fontSize:16,fontWeight:FontWeight.w900)),const SizedBox(height:3),Text(d.hedef,style:const TextStyle(color:_soluk,fontSize:12.5,height:1.3))]))]),
   const Divider(height:20),const Text('KONU ANLATIMI',style:TextStyle(color:_yesil,fontSize:11,fontWeight:FontWeight.w900,letterSpacing:.6)),const SizedBox(height:5),
   RichBody(text:d.anlatim,exists:(_)=>false,onLink:(_){},fontSize:14.5),
   const SizedBox(height:10),_bilgi('Örnek',d.ornek),const SizedBox(height:6),_bilgi('Akılda tut',d.hatirla),
   const SizedBox(height:8),const Text('Çalışma adımları',style:TextStyle(fontWeight:FontWeight.w800,color:_yazi)),
   for(final m in d.maddeler)Padding(padding:const EdgeInsets.only(top:4),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[const Icon(Icons.check_circle_outline,size:16,color:_yesil),const SizedBox(width:7),Expanded(child:Text(m,style:const TextStyle(color:_yazi,fontSize:13.2,height:1.3)))])),
   const SizedBox(height:8),Container(padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:const Color(0xFFF2F5F1),borderRadius:BorderRadius.circular(10)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('KENDİNİ YOKLA',style:TextStyle(color:_yesil,fontWeight:FontWeight.w900,fontSize:10.5,letterSpacing:.6)),...List<Widget>.generate(d.kontrol.length,(i)=>Padding(padding:const EdgeInsets.only(top:5),child:Text('${i+1}. ${d.kontrol[i]}',style:const TextStyle(color:_yazi,fontSize:13))))])),
   ContextNoteSection(entryId: 'kpss:ders:${gun.no}:${d.id}', title: 'KPSS · ${gun.no}. Gün · ${d.baslik}'),
   const SizedBox(height:9),CheckboxListTile(contentPadding:EdgeInsets.zero,dense:true,activeColor:_yesil,value:bitti,title:Text(bitti?'Bu dersi tamamladım':'Dersi çalıştım ve kendimi kontrol ettim',style:const TextStyle(color:_yazi,fontWeight:FontWeight.w800,fontSize:13.5)),onChanged:(v)=>_isaretle(key,v==true))
  ])));
 }
 Widget _bilgi(String baslik,String metin)=>Container(padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:const Color(0xFFF5F0E2),borderRadius:BorderRadius.circular(10),border:const Border(left:BorderSide(color:_altin,width:3))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(baslik,style:const TextStyle(color:Color(0xFF805E16),fontWeight:FontWeight.w900,fontSize:12)),const SizedBox(height:3),Text(metin,style:const TextStyle(color:_yazi,fontSize:13.2,height:1.4))]));
}

class _KpssSoruKart extends StatefulWidget{
 final KpssGun gun;
 final KpssSoru soru;
 const _KpssSoruKart({super.key,required this.gun,required this.soru});
 @override State<_KpssSoruKart> createState()=>_KpssSoruKartState();
}
class _KpssSoruKartState extends State<_KpssSoruKart>{
 int? _secim;
 bool _kontrol=false;
 bool _dogru=false;
 String _anahtar(String parca)=>'kpss:v1:${widget.gun.no}:soru:${widget.soru.id}:$parca';
 @override void initState(){
  super.initState();
  for(var i=0;i<widget.soru.secenekler.length;i++){if(store.visual[_anahtar('secim:$i')]==true)_secim=i;}
  _kontrol=store.visual[_anahtar('kontrol')]==true;
  _dogru=store.visual[_anahtar('dogru')]==true;
 }
 void _sec(int? i){
  if(i==null)return;
  setState(()=>_secim=i);
  for(var j=0;j<widget.soru.secenekler.length;j++){store.visual.remove(_anahtar('secim:$j'));}
  store.visual[_anahtar('secim:$i')]=true;
  store.visual.remove(_anahtar('kontrol'));
  store.visual.remove(_anahtar('dogru'));
  _kontrol=false;_dogru=false;
  store.save();
 }
 void _kontrolEt(){
  if(_secim==null)return;
  final dogru=_secim==widget.soru.dogru;
  setState((){_kontrol=true;_dogru=dogru;});
  store.visual[_anahtar('kontrol')]=true;
  if(dogru){store.visual[_anahtar('dogru')]=true;}else{store.visual.remove(_anahtar('dogru'));}
  store.save();
 }
 @override Widget build(BuildContext context)=>Card(
  color:Colors.white,elevation:0,margin:const EdgeInsets.only(bottom:9),
  shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14),side:BorderSide(color:_kontrol?(_dogru?const Color(0xFF8EB99C):const Color(0xFFD8A49C)):const Color(0x1A174C43))),
  child:Padding(padding:const EdgeInsets.fromLTRB(12,12,12,10),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   Row(children:[const Icon(Icons.quiz_outlined,color:_yesil,size:19),const SizedBox(width:7),const Text('UYGULAMA SORUSU',style:TextStyle(color:_yesil,fontWeight:FontWeight.w900,fontSize:10.5,letterSpacing:.6)),const Spacer(),if(_kontrol)Icon(_dogru?Icons.check_circle:Icons.error_outline,color:_dogru?_yesil:const Color(0xFFB04436),size:18)]),
   const SizedBox(height:7),
   Text(widget.soru.soru,style:const TextStyle(color:_yazi,fontSize:14.5,fontWeight:FontWeight.w700,height:1.35)),
   const SizedBox(height:5),
   ...List<Widget>.generate(widget.soru.secenekler.length,(i)=>RadioListTile<int>(
    value:i,groupValue:_secim,activeColor:_yesil,contentPadding:EdgeInsets.zero,dense:true,visualDensity:VisualDensity.compact,
    title:Text('${String.fromCharCode(65+i)}) ${widget.soru.secenekler[i]}',style:const TextStyle(color:_yazi,fontSize:13.5)),
    onChanged:_sec,
   )),
   if(_kontrol)...[
    Container(padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:_dogru?const Color(0xFFE8F3EB):const Color(0xFFF9EAE7),borderRadius:BorderRadius.circular(10)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
     Text(_dogru?'Doğru cevap.':'Bu cevap doğru değil. Doğru seçenek: ${String.fromCharCode(65+widget.soru.dogru)}',style:TextStyle(color:_dogru?_yesil:const Color(0xFF9D3C31),fontWeight:FontWeight.w900,fontSize:13)),
     const SizedBox(height:4),Text(widget.soru.aciklama,style:const TextStyle(color:_yazi,fontSize:12.8,height:1.4)),
    ])),
    const SizedBox(height:6),
   ],
   Align(alignment:Alignment.centerRight,child:FilledButton.tonal(onPressed:_secim==null?null:(_kontrol?()=>_sec(_secim):_kontrolEt),child:Text(_kontrol?'Yeniden dene':'Cevabı kontrol et'))),
  ])),
 );
}
