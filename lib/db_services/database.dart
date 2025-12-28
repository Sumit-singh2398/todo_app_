// ✅ Auto-fix function: Missing "completed" field ko false set karega
import 'package:cloud_firestore/cloud_firestore.dart';

Future fixMissingCompletedField(String category) async {
  QuerySnapshot snapshot =
      await FirebaseFirestore.instance.collection(category).get();

  for (var doc in snapshot.docs) {
    if (!doc.data().toString().contains("completed")) {
      await FirebaseFirestore.instance
          .collection(category)
          .doc(doc.id)
          .update({"completed": false});
    }
  }
}
