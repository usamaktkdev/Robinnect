// lib/services/firestore_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';

class FirestoreService {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String get currentUid => _auth.currentUser!.uid;

  Future<UserModel?> getUserModel(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    final data = doc.data()!;
    return UserModel.fromMap(data);
  }

  Future<void> saveUser(UserModel user) async {
    await _db.collection('users').doc(user.uid).set(user.toMap());
  }

  Future<void> updateUserFields(String uid, Map<String, dynamic> fields) async {
    await _db.collection('users').doc(uid).update(fields);
  }

  Stream<List<Map<String, dynamic>>> chatsStreamForUser(String uid) {
    return _db
        .collection('chats')
        .where('participants', arrayContains: uid)
        .orderBy('lastUpdated', descending: true)
        .snapshots()
        .map((snap) {
          

          final list = snap.docs.map((doc) {
            final data = doc.data();
            print('   🔹 Document ID: ${doc.id}, Data: $data');

            
            final participants = List<String>.from(data['participants'] ?? []);
            final otherId = participants.firstWhere(
              (p) => p != uid,
              orElse: () => '',
            );

            
            final unreadCounts = Map<String, dynamic>.from(
              data['unreadCounts'] ?? {},
            );
            final unread = unreadCounts[uid] ?? 0;

            return {
              'chatId': doc.id,
              'otherId': otherId,
              'lastMessage': data['lastMessage'] ?? '',
              'unread': unread,
            };
          }).toList();

         
          return list;
        });
  }

  Future<List<UserModel>> searchUsers(String query) async {
    final snap = await _db
        .collection('users')
        .where('name', isGreaterThanOrEqualTo: query)
        .where('name', isLessThanOrEqualTo: '$query\uf8ff')
        .get();

    return snap.docs.map((d) => UserModel.fromMap(d.data())).toList();
  }

  Future<void> updatePresence(String uid, bool isOnline) async {
    await _db.collection('users').doc(uid).update({
      'isOnline': isOnline,
      'lastSeen': FieldValue.serverTimestamp(),
    });
  }

  Stream<UserModel?> streamUser(String uid) {
    return _db.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromMap(doc.data()!);
    });
  }

  // Contacts
  Future<void> addContact(String myUid, String otherUid) async {
    await _db
        .collection('users')
        .doc(myUid)
        .collection('contacts')
        .doc(otherUid)
        .set({'uid': otherUid});
  }

  Future<void> removeContact(String myUid, String otherUid) async {
    await _db
        .collection('users')
        .doc(myUid)
        .collection('contacts')
        .doc(otherUid)
        .delete();
  }

  Stream<bool> isInContacts(String myUid, String otherUid) {
    return _db
        .collection('users')
        .doc(myUid)
        .collection('contacts')
        .doc(otherUid)
        .snapshots()
        .map((doc) => doc.exists);
  }

  // Blocking
  Future<void> blockUser(String myUid, String otherUid) async {
    await _db
        .collection('users')
        .doc(myUid)
        .collection('blocked')
        .doc(otherUid)
        .set({'uid': otherUid});
  }

  Future<void> unblockUser(String myUid, String otherUid) async {
    await _db
        .collection('users')
        .doc(myUid)
        .collection('blocked')
        .doc(otherUid)
        .delete();
  }

  Stream<bool> isBlocked(String myUid, String otherUid) {
    return _db
        .collection('users')
        .doc(myUid)
        .collection('blocked')
        .doc(otherUid)
        .snapshots()
        .map((doc) => doc.exists);
  }


  Stream<List<UserModel>> streamBlockedUsers(String myUid) {
    final blockedRef = _db.collection('users').doc(myUid).collection('blocked');

    return blockedRef.snapshots().asyncMap((snap) async {
      final users = <UserModel>[];
      for (final doc in snap.docs) {
        final otherUid = doc.id;
        final other = await getUserModel(otherUid);
        if (other != null) users.add(other);
      }
      return users;
    });
  }

  
  Stream<List<UserModel>> streamContacts(String myUid) {
    final contactsRef = _db.collection('users').doc(myUid).collection('contacts');

    return contactsRef.snapshots().asyncMap((snap) async {
      final users = <UserModel>[];
      for (final doc in snap.docs) {
        final otherUid = doc.id;
        final other = await getUserModel(otherUid);
        if (other != null) users.add(other);
      }
      return users;
    });
  }
  Future<void> markMessageSeen(String chatId, String messageId, String myUid) async {
  final docRef = FirebaseFirestore.instance
      .collection('chats')
      .doc(chatId)
      .collection('messages')
      .doc(messageId);

  await docRef.update({'seen': true});
}
}
// fixed variable name
