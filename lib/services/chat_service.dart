// lib/services/chat_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/message_model.dart';

class ChatService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const String kChatsCol = 'chats';
  static const String kUsersCol = 'users';
  static const String kMessagesSubCol = 'messages';

  String buildChatId(String uid1, String uid2) {
    final ids = [uid1, uid2]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  
  String newMessageId(String chatId) {
    return _db.collection(kChatsCol).doc(chatId).collection(kMessagesSubCol).doc().id;
  }

  Future<String> ensureChat(String uid1, String uid2) async {
    final chatId = buildChatId(uid1, uid2);
    final ref = _db.collection(kChatsCol).doc(chatId);
    final snap = await ref.get();

    if (!snap.exists) {
      await ref.set({
        'participants': [uid1, uid2],
        'lastMessage': '',
        'lastUpdated': FieldValue.serverTimestamp(),
        'unreadCounts': {uid1: 0, uid2: 0},
      });
    } else {
      
      final data = snap.data();
      if (data != null) {
        final participants = List<String>.from(data['participants'] ?? []);
        final unreadCounts = Map<String, dynamic>.from(data['unreadCounts'] ?? {});
        var updated = false;
        if (!participants.contains(uid1)) {
          participants.add(uid1);
          updated = true;
        }
        if (!participants.contains(uid2)) {
          participants.add(uid2);
          updated = true;
        }
        if (!unreadCounts.containsKey(uid1)) {
          unreadCounts[uid1] = 0;
          updated = true;
        }
        if (!unreadCounts.containsKey(uid2)) {
          unreadCounts[uid2] = 0;
          updated = true;
        }
        if (updated) {
          await ref.update({
            'participants': participants,
            'unreadCounts': unreadCounts,
          });
        }
      }
    }
    return chatId;
  }

  Stream<List<MessageModel>> messagesStream(String chatId) {
    return _db
        .collection(kChatsCol)
        .doc(chatId)
        .collection(kMessagesSubCol)
        .orderBy('timestamp')
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => MessageModel.fromFirestore(id: d.id, data: d.data()))
            .toList());
  }

  
  Future<void> sendMessage(
    String chatId,
    String receiverId,
    String text, {
    String? clientId,
  }) async {
    final me = FirebaseAuth.instance.currentUser!;
    final chatRef = _db.collection(kChatsCol).doc(chatId);

    final msgId = clientId ?? chatRef.collection(kMessagesSubCol).doc().id;
    final msgRef = chatRef.collection(kMessagesSubCol).doc(msgId);

    
    final recSnap = await _db.collection(kUsersCol).doc(receiverId).get();
    final recipientOnline = recSnap.data()?['isOnline'] == true;

    await msgRef.set({
      'id': msgId,
      'senderId': me.uid,
      'receiverId': receiverId,
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
      'seen': false,
      'delivered': recipientOnline,
    });

    
    await _db.runTransaction((tx) async {
      final snap = await tx.get(chatRef);

      if (!snap.exists) {
        tx.set(chatRef, {
          'participants': [me.uid, receiverId],
          'lastMessage': text,
          'lastUpdated': FieldValue.serverTimestamp(),
          'unreadCounts': {receiverId: 1, me.uid: 0},
        });
      } else {
        final data = snap.data()!;
        final unread = Map<String, dynamic>.from(data['unreadCounts'] ?? {});

        if (!unread.containsKey(me.uid)) unread[me.uid] = 0;
        if (!unread.containsKey(receiverId)) unread[receiverId] = 0;

        unread[receiverId] = (unread[receiverId] ?? 0) + 1;

        tx.update(chatRef, {
          'lastMessage': text,
          'lastUpdated': FieldValue.serverTimestamp(),
          'unreadCounts': unread,
        });
      }
    });
  }

  
  Future<void> markChatAsRead(String chatId, String uid) async {
    final chatRef = _db.collection(kChatsCol).doc(chatId);

    await chatRef.set({
      'unreadCounts': {uid: 0},
    }, SetOptions(merge: true));

    final q = await chatRef
        .collection(kMessagesSubCol)
        .where('receiverId', isEqualTo: uid)
        .where('seen', isEqualTo: false)
        .get();

    final batch = _db.batch();
    for (final doc in q.docs) {
      batch.update(doc.reference, {'seen': true});
    }
    if (q.docs.isNotEmpty) await batch.commit();
  }

  
  Future<void> updateMessageSeen(String chatId, String messageId) async {
    final ref = _db
        .collection(kChatsCol)
        .doc(chatId)
        .collection(kMessagesSubCol)
        .doc(messageId);
    await ref.update({'seen': true});
  }

  
  Future<void> setOnline(String uid, bool isOnline) async {
    await _db.collection(kUsersCol).doc(uid).update({
      'isOnline': isOnline,
      'lastSeen': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setTyping(String uid, String? typingTo) async {
    await _db.collection(kUsersCol).doc(uid).update({'typingTo': typingTo});
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchUser(String uid) {
    return _db.collection(kUsersCol).doc(uid).snapshots();
  }
}
// Added delete chat functionality

// Firestore send message error handling

// fixed variable name
