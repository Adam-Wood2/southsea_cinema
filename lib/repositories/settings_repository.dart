import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:southsea_cinema/models/user_settings.dart';

class SettingsRepository {
  SettingsRepository._instance();

  static final SettingsRepository instance = SettingsRepository._instance();

  FirebaseFirestore? _firestore;

  void setFirestore(FirebaseFirestore firestore) {
    _firestore = firestore;
  }

  FirebaseFirestore get firestore {
    final FirebaseFirestore? existingFirestore = _firestore;
    if (existingFirestore != null) {
      return existingFirestore;
    }
    return FirebaseFirestore.instance;
  }

  Future<UserSettings?> loadSettings(String userID) async {
    final CollectionReference<Map<String, dynamic>> usersCollection =
        firestore.collection("users");
    final DocumentReference<Map<String, dynamic>> userDocument =
        usersCollection.doc(userID);
    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await userDocument.get();

    final Map<String, dynamic>? documentData = snapshot.data();
    if (!snapshot.exists || documentData == null) {
      return null;
    }
    return UserSettings.fromMap(documentData);
  }

  Future<void> saveSettings(String userID, UserSettings settings) async {
    final CollectionReference<Map<String, dynamic>> usersCollection =
        firestore.collection('users');
    final DocumentReference<Map<String, dynamic>> userDocument =
        usersCollection.doc(userID);
    final Map<String, dynamic> settingsData = settings.toMap();
    await userDocument.set(settingsData);
  }
}
