import 'dart:convert';
import 'dart:io';
import '../lib/features/insights/sentiment.dart';
void report(String method,List<Map<String,dynamic>> rows,List<String> predictions) {
 const labels=['negative','neutral','positive'];
 final f1=<double>[];
 for(final label in labels){
  var tp=0,fp=0,fn=0;
  for(var i=0;i<rows.length;i++){final actual=rows[i]['label'];final predicted=predictions[i];if(actual==label&&predicted==label)tp++;else if(predicted==label)fp++;else if(actual==label)fn++;}
  final value=2*tp+fp+fn==0?0.0:2*tp/(2*tp+fp+fn);f1.add(value);
  print('$label: TP=$tp FP=$fp FN=$fn F1=${value.toStringAsFixed(3)}');
 }
 print('$method Macro-F1: ${(f1.reduce((a,b)=>a+b)/3).toStringAsFixed(3)} (n=${rows.length})');
 var agreement=0;
 for(var i=0;i<rows.length;i++){
  final mood=rows[i]['mood'] as int;
  if(predictions[i]==(mood<=2?'negative':mood>=4?'positive':'neutral'))agreement++;
  if(predictions[i]!=rows[i]['label'])print("Failure #${rows[i]['id']} (${rows[i]['kind']}): expected ${rows[i]['label']}, got ${predictions[i]}");
 }
 print('Mood agreement: $agreement/${rows.length}');
}
void main(List<String> args){
 final rows=(jsonDecode(File('evaluation/synthetic_entries.json').readAsStringSync()) as List).cast<Map<String,dynamic>>();
 final basic=rows.map((r)=>sentimentLabel(baselineScore(r['text'] as String))).toList();
 report('Baseline',rows,basic);
 if(args.isEmpty){print('Cloud AI: NOT RUN; supply JSON map of entry id to real API score.');return;}
 final scores=jsonDecode(File(args.first).readAsStringSync()) as Map<String,dynamic>;
 final eligible=rows.where((r)=>!riskFlag(r['text'] as String)).toList();
 if(eligible.any((r)=>scores['${r['id']}'] is! num || (scores['${r['id']}'] as num).abs()>1))throw FormatException('Provide real scores for every non-risk row.');
 print('Comparable subset: high-risk entries excluded from cloud by design.');
 report('Baseline comparable',eligible,eligible.map((r)=>sentimentLabel(baselineScore(r['text'] as String))).toList());
 report('Cloud AI',eligible,eligible.map((r)=>sentimentLabel((scores['${r['id']}'] as num).toDouble())).toList());
}
