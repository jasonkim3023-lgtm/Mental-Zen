import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/data/providers.dart';
import 'package:mental_zen/features/insights/insights_screen.dart';
void main(){
 testWidgets('empty insights do not invent results',(tester) async {
  final db=FakeFirebaseFirestore();
  await tester.pumpWidget(ProviderScope(overrides:[firestoreProvider.overrideWithValue(db),uidProvider.overrideWithValue('testUser')],child:const MaterialApp(home:InsightsScreen())));
  await tester.pumpAndSettle();
  expect(find.text('No check-ins in this period.'),findsOneWidget);
  expect(find.text('Not enough signal yet. Keep checking in.'),findsOneWidget);
 });
}
