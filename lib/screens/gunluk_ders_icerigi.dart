import 'package:flutter/material.dart';

import '../app_state.dart';
import '../content.dart';
import '../gunluk.dart';
import '../widgets/rich_body.dart';

const _gunlukYesil=Color(0xFF173F33);
const _gunlukYazi=Color(0xFF1E2A26);
const _gunlukSoluk=Color(0xFF5E6B66);

String _dersAnahtari(int gun,String id)=>'mbsts:gunluk:v1:$gun:$id';

class GunlukDersIcerigi extends StatelessWidget {
 final GunlukPlan plan;
 final GunlukRota rota;
 const GunlukDersIcerigi({super.key,required this.plan,required this.rota});

 @override Widget build(BuildContext context){
  final konuIds=<String>[];
  final planliMaddeler=<String>[];
  for(final islem in rota.hepsi){
   if(islem.id.startsWith('konu:')){
    final id=islem.id.substring(5);
    if(!konuIds.contains(id))konuIds.add(id);
   }else if(islem.id.startsWith('madde:')){
    final id=islem.id.substring(6);
    if(!planliMaddeler.contains(id))planliMaddeler.add(id);
   }
  }
  final gruplar=<({String baslik,String? konu,List<Entry> maddeler})>[];
  final atanan=<String>{};
  for(final id in konuIds){
   final k=plan.agac.konu(id);
   if(k==null)continue;
   final maddeler=<Entry>[];
   for(final mid in planliMaddeler){
    if(k.maddeler.contains(mid)&&atanan.add(mid)&&entryExists(mid)){
     final e=store.resolve(content,mid);
     if(e!=null)maddeler.add(e);
    }
   }
   gruplar.add((baslik:k.ad,konu:id,maddeler:maddeler));
  }
  for(final mid in planliMaddeler){
   if(atanan.add(mid)&&entryExists(mid)){
    final e=store.resolve(content,mid);
    if(e!=null)gruplar.add((baslik:e.title,konu:null,maddeler:[e]));
   }
  }
  final toplam=gruplar.fold<int>(0,(s,g)=>s+g.maddeler.length+(g.konu==null?0:1));
  final tamam=gruplar.fold<int>(0,(s,g)=>s+g.maddeler.where((e)=>store.visual[_dersAnahtari(rota.bugun,'madde:${e.id}')]==true).length+(g.konu!=null&&store.visual[_dersAnahtari(rota.bugun,'konu:${g.konu}')]==true?1:0));
  final oran=toplam==0?0.0:tamam/toplam;
  return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16),border:Border.all(color:const Color(0x223F6D58))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[const Icon(Icons.menu_book_rounded,color:_gunlukYesil),const SizedBox(width:8),const Expanded(child:Text('Bugünün konu anlatımları',style:TextStyle(color:_gunlukYazi,fontWeight:FontWeight.w900,fontSize:16))),Text('$tamam/$toplam',style:const TextStyle(color:_gunlukYesil,fontWeight:FontWeight.w900))]),
    const SizedBox(height:5),
    const Text('Bugün çalışman gereken maddeler bu ekranda. Konuyu okuyup öğrendiğinde kutusunu işaretle; başka menüde aramana gerek yok.',style:TextStyle(color:_gunlukSoluk,fontSize:12.5,height:1.35)),
    const SizedBox(height:9),
    ClipRRect(borderRadius:BorderRadius.circular(6),child:LinearProgressIndicator(value:oran,minHeight:7,color:_gunlukYesil,backgroundColor:const Color(0xFFE5EBE7))),
   ])),
   if(gruplar.isEmpty)
    const Padding(padding:EdgeInsets.symmetric(vertical:14),child:Text('Bu gün için yeni konu maddesi tanımlanmamış. Soru çözümü ve tekrar görevlerini aşağıdan sürdürebilirsin.',style:TextStyle(color:_gunlukSoluk)))
   else
    for(final g in gruplar)_grup(context,g),
  ]);
 }

 Widget _grup(BuildContext context,({String baslik,String? konu,List<Entry> maddeler}) g){
  final konuKey=g.konu==null?null:_dersAnahtari(rota.bugun,'konu:${g.konu}');
  final konuBitti=konuKey!=null&&store.visual[konuKey]==true;
  return Card(
   key:ValueKey('gunluk-inline-grup-${g.konu??g.baslik}'),
   color:Colors.white,elevation:0,margin:const EdgeInsets.only(top:9),
   shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15),side:const BorderSide(color:Color(0x1A173F33))),
   child:Padding(padding:const EdgeInsets.fromLTRB(12,10,12,8),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    if(g.konu!=null)CheckboxListTile(
     contentPadding:EdgeInsets.zero,dense:true,activeColor:_gunlukYesil,
     value:konuBitti,title:Text(g.baslik,style:const TextStyle(color:_gunlukYazi,fontSize:15,fontWeight:FontWeight.w900)),
     subtitle:Text('${g.maddeler.length} konu maddesi',style:const TextStyle(color:_gunlukSoluk,fontSize:11.5)),
     onChanged:(v){
      if(v==true){store.visual[konuKey!]=true;store.gunKaydi(rota.bugun).konular.add(g.konu!);}else{store.visual.remove(konuKey);store.gunKaydi(rota.bugun).konular.remove(g.konu!);}
      store.save();
     },
    )else Text(g.baslik,style:const TextStyle(color:_gunlukYesil,fontWeight:FontWeight.w900,fontSize:15)),
    for(final e in g.maddeler)_madde(context,e),
    if(g.maddeler.isEmpty)const Padding(padding:EdgeInsets.only(bottom:8),child:Text('Bu başlığa bağlı ayrı madde bulunmuyor.',style:TextStyle(color:_gunlukSoluk,fontSize:12))),
   ])),
  );
 }

 Widget _madde(BuildContext context,Entry e){
  final key=_dersAnahtari(rota.bugun,'madde:${e.id}');
  final bitti=store.visual[key]==true;
  return Container(
   margin:const EdgeInsets.only(top:7),
   padding:const EdgeInsets.fromLTRB(10,9,10,8),
   decoration:BoxDecoration(color:const Color(0xFFF8FAF8),borderRadius:BorderRadius.circular(11),border:Border.all(color:const Color(0xFFE4EAE5))),
   child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
     Expanded(child:Text(e.title,style:const TextStyle(color:_gunlukYazi,fontSize:14,fontWeight:FontWeight.w800))),
     Checkbox(value:bitti,activeColor:_gunlukYesil,visualDensity:VisualDensity.compact,onChanged:(v){
      if(v==true){store.visual[key]=true;store.read.add(e.id);store.gunKaydi(rota.bugun).maddeler.add(e.id);store.history.remove(e.id);store.history.insert(0,e.id);if(store.history.length>30)store.history.removeLast();store.save();}else{store.visual.remove(key);store.save();}
     })
    ]),
    if(e.summary.isNotEmpty)...[
     const Text('KISA ÖZET',style:TextStyle(color:_gunlukYesil,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:.6)),
     const SizedBox(height:3),
     RichBody(text:e.summary,exists:(_)=>false,onLink:(_){},fontSize:13.5),
    ],
    if(e.body.trim().isNotEmpty)...[
     const SizedBox(height:7),
     const Divider(height:8),
     const Text('KONU ANLATIMI',style:TextStyle(color:_gunlukYesil,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:.6)),
     const SizedBox(height:3),
     RichBody(text:e.body,exists:(_)=>false,onLink:(_){},fontSize:14),
    ],
    if(e.body.trim().isEmpty&&e.summary.isEmpty)const Text('Bu madde için henüz ayrıntılı metin eklenmemiş.',style:TextStyle(color:_gunlukSoluk,fontSize:12)),
   ]),
  );
 }
}
