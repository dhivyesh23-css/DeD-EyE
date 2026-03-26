import 'package:cloud_firestore/cloud_firestore.dart';

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> addDedEndUser(String uid, Map<String, dynamic> data) async {
    await _db.collection('ded_end_users').doc(uid).set(data);
  }

  Stream<QuerySnapshot> get dedEndData {
    return _db.collection('ded_end_data').snapshots();
  }

  Future<void> pushTelemetry(Map<String, dynamic> telemetryData) async {
    await _db.collection('ded_end_telemetry').add(telemetryData);
  }
}
