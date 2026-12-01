import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/nutrition.dart';
import '../models/protein.dart';

class ProteinController {
  ProteinController(FirebaseFirestore firestore, String uid)
    : _user = firestore.collection('users').doc(uid);

  final DocumentReference<Map<String, dynamic>> _user;
  CollectionReference<Map<String, dynamic>> get _entries =>
      _user.collection('entries');
  CollectionReference<Map<String, dynamic>> get _goals =>
      _user.collection('goals');

  CollectionReference<Map<String, dynamic>> get _nutritionGoals =>
      _user.collection('nutritionGoals');

  ProteinEntry _decode(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return ProteinEntry(
      id: doc.id,
      food: data['food'] as String,
      nutrition: Nutrition.fromMap({
        ...data,
        if (data['proteinUnknown'] == true && data['grams'] == 0) 'grams': null,
      }),
      day: data['day'] as String,
      message: data['message'] as String?,
      estimateNote: data['estimateNote'] as String?,
    );
  }

  Stream<List<ProteinEntry>> entries(({String start, String end}) bounds) {
    return _entries
        .where('day', isGreaterThanOrEqualTo: bounds.start)
        .where('day', isLessThan: bounds.end)
        .orderBy('day', descending: true)
        .snapshots()
        .map((snapshot) {
          final docs = snapshot.docs.toList();
          docs.sort((left, right) {
            final byDay = (right['day'] as String).compareTo(
              left['day'] as String,
            );
            if (byDay != 0) return byDay;
            return (right['loggedAt'] as Timestamp).compareTo(
              left['loggedAt'] as Timestamp,
            );
          });
          return docs.map(_decode).toList();
        });
  }

  Stream<List<ProteinEntry>> recentEntries() => _entries
      .orderBy('loggedAt', descending: true)
      .limit(25)
      .snapshots()
      .map((snapshot) => snapshot.docs.map(_decode).toList());

  Stream<Map<String, Nutrition>> watchGoals() {
    final queries = [_goals.snapshots(), _nutritionGoals.snapshots()];
    late StreamController<Map<String, Nutrition>> controller;
    final snapshots = <int, Map<String, Nutrition>>{};
    final subscriptions =
        <StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>[];
    controller = StreamController(
      onListen: () {
        for (final (index, query) in queries.indexed) {
          subscriptions.add(
            query.listen((snapshot) {
              snapshots[index] = {
                for (final doc in snapshot.docs)
                  doc.id: Nutrition.fromMap(doc.data()),
              };
              if (snapshots.length != queries.length) return;
              controller.add(
                {...snapshots[0]!, ...snapshots[1]!}
                  ..removeWhere((_, nutrition) => nutrition.isEmpty),
              );
            }, onError: controller.addError),
          );
        }
      },
      onCancel: () async {
        for (final subscription in subscriptions) {
          await subscription.cancel();
        }
      },
    );
    return controller.stream;
  }

  Future<void> setGoal(String goalId, Nutrition nutrition) =>
      _nutritionGoals.doc(goalId).set(nutrition.toMap());

  String newEntryId() => _entries.doc().id;

  Future<void> saveEntry({
    required String food,
    required Nutrition nutrition,
    required DateTime day,
    String? id,
    bool editing = false,
    String? message,
    String? estimateNote,
  }) {
    final values = nutrition.toMap();
    final unknownProtein = !values.containsKey('grams');
    values.putIfAbsent('grams', () => 0);
    final fields = <String, dynamic>{
      'food': food,
      'day': dayKey(day),
      'proteinUnknown': unknownProtein,
    };
    if (editing) {
      for (final nutrient in Nutrient.values) {
        fields[nutrient.key] = values[nutrient.key] ?? FieldValue.delete();
      }
      return _entries.doc(id!).update(fields);
    }
    final entry = _entries.doc(id);
    final data = {
      ...fields,
      ...values,
      'message': ?message,
      'estimateNote': ?estimateNote,
      'loggedAt': Timestamp.now(),
    };
    if (id == null) return entry.set(data);
    return entry.firestore.runTransaction((transaction) async {
      if (!(await transaction.get(entry)).exists) transaction.set(entry, data);
    });
  }

  Future<void> deleteEntry(String id) => _entries.doc(id).delete();
}
