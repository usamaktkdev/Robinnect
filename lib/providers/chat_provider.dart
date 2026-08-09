// // lib/providers/chat_provider.dart
// import 'dart:async';
// import 'package:flutter/foundation.dart';
// import 'package:hive/hive.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import '../models/message_hive_model.dart';
// import '../models/message_model.dart';
// import '../services/chat_service.dart';

// class ChatProvider with ChangeNotifier {
//   final _chat = ChatService();
//   final _auth = FirebaseAuth.instance;

//   // UI data
//   List<MessageModel> _messages = [];
//   List<MessageModel> get messages => _messages;

//   bool _iBlockedThem = false;
//   bool _theyBlockedMe = false;
//   bool get iBlockedThem => _iBlockedThem;
//   bool get theyBlockedMe => _theyBlockedMe;

//   // Online / typing / last seen
//   bool _otherTyping = false;
//   bool get otherTyping => _otherTyping;

//   DateTime? _lastSeenOtherUser;
//   DateTime? get lastSeenOtherUser => _lastSeenOtherUser;

//   String get currentUserId => _auth.currentUser!.uid;

//   StreamSubscription<List<MessageModel>>? _msgSub;
//   StreamSubscription? _myUserSub;
//   StreamSubscription? _otherUserSub;

//   late Box<HiveMessage> _hiveBox;
//   final List<HiveMessage> _offlineQueue = [];

//   String? _currentChatId;
//   String? get currentChatId => _currentChatId;

//   Future<void> initHive() async {
//     _hiveBox = await Hive.openBox<HiveMessage>('messages');
//   }

//   // ---- Hive helpers: we use the Hive BOX KEY as "<chatId>_<messageId>"
//   // The stored HiveMessage.id is ALWAYS the Firestore messageId (NOT prefixed).
//   List<HiveMessage> _hiveMessagesForChat(String chatId) {
//     final map = _hiveBox.toMap(); // key -> value
//     final list = <HiveMessage>[];
//     map.forEach((key, value) {
//       if (key is String && key.startsWith('${chatId}_')) {
//         list.add(value);
//       }
//     });
//     list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
//     return list;
//   }

//   String hiveKey(String chatId, String messageId) => '$chatId$messageId';

//   void _listenToChat(String chatId) {
//     _msgSub?.cancel();
//     _currentChatId = chatId;

//     // 1) load from Hive first (fast offline UI)
//     final local = _hiveMessagesForChat(chatId);
//     _messages = local
//         .map((e) => MessageModel(
//               id: e.id, // messageId (not prefixed)
//               senderId: e.senderId,
//               receiverId: e.receiverId,
//               text: e.text,
//               timestamp: e.timestamp,
//               seen: e.seen,
//               delivered: e.delivered,
//             ))
//         .toList();
//     notifyListeners();

//     // 2) listen to Firestore, mirror to Hive, then rebuild from Hive
//     _msgSub = _chat.messagesStream(chatId).listen((remoteList) async {
//       for (var m in remoteList) {
//         final key = hiveKey(chatId, m.id); // composite key
//         final exists = _hiveBox.containsKey(key);
//         if (!exists) {
//           await _hiveBox.put(
//             key,
//             HiveMessage(
//               id: m.id, // STORE PURE messageId
//               senderId: m.senderId,
//               receiverId: m.receiverId,
//               text: m.text,
//               timestamp: m.timestamp,
//               seen: m.seen,
//               delivered: m.delivered,
//             ),
//           );
//         } else {
//           // keep Hive in sync if flags change (seen/delivered)
//           final cur = _hiveBox.get(key)!;
//           if (cur.seen != m.seen || cur.delivered != m.delivered || cur.text != m.text) {
//             await _hiveBox.put(
//               key,
//               HiveMessage(
//                 id: m.id,
//                 senderId: m.senderId,
//                 receiverId: m.receiverId,
//                 text: m.text,
//                 timestamp: m.timestamp,
//                 seen: m.seen,
//                 delivered: m.delivered,
//               ),
//             );
//           }
//         }
//       }

//       // rebuild messages from Hive
//       final updated = _hiveMessagesForChat(chatId)
//           .map((hm) => MessageModel(
//                 id: hm.id,
//                 senderId: hm.senderId,
//                 receiverId: hm.receiverId,
//                 text: hm.text,
//                 timestamp: hm.timestamp,
//                 seen: hm.seen,
//                 delivered: hm.delivered,
//               ))
//           .toList();

//       _messages = updated;
//       notifyListeners();

//       // if chat is open, mark incoming unseen as seen immediately
//       await _markMessagesSeen(chatId);

//       // try sending any offline queued messages
//       await _sendOfflineQueue();
//     });
//   }

//   Future<void> _markMessagesSeen(String chatId) async {
//     final myUid = _auth.currentUser!.uid;
//     // important: MessageModel.id is now the Firestore id
//     final unseen = _messages.where((m) => !m.seen && m.senderId != myUid).toList();
//     if (unseen.isEmpty) return;

//     for (var msg in unseen) {
//       await _chat.updateMessageSeen(chatId, msg.id);

//       // update Hive
//       final key = hiveKey(chatId, msg.id);
//       final cur = _hiveBox.get(key);
//       if (cur != null && !cur.seen) {
//         await _hiveBox.put(
//           key,
//           HiveMessage(
//             id: cur.id,
//             senderId: cur.senderId,
//             receiverId: cur.receiverId,
//             text: cur.text,
//             timestamp: cur.timestamp,
//             seen: true,
//             delivered: cur.delivered,
//           ),
//         );
//       }
//     }

//     // also update in-memory list
//     _messages = _messages
//         .map((m) => m.seen
//             ? m
//             : MessageModel(
//                 id: m.id,
//                 senderId: m.senderId,
//                 receiverId: m.receiverId,
//                 text: m.text,
//                 timestamp: m.timestamp,
//                 seen: true,
//                 delivered: m.delivered,
//               ))
//         .toList();

//     notifyListeners();
//   }

//   Future<void> openChat(String chatId, String otherUserId) async {
//     final myUid = _auth.currentUser!.uid;

//     await _chat.setOnline(myUid, true);

//     _listenToChat(chatId);

//     // mark messages seen upon opening
//     await _markMessagesSeen(chatId);

//     // watch my own user for blocked info
//     _myUserSub?.cancel();
//     _myUserSub = _chat.watchUser(myUid).listen((doc) {
//       final data = doc.data();
//       final blocked = List<String>.from(data?['blocked'] ?? []);
//       _iBlockedThem = blocked.contains(otherUserId);
//       notifyListeners();
//     });

//     // watch the other user for typing/online/last seen
//     _otherUserSub?.cancel();
//     _otherUserSub = _chat.watchUser(otherUserId).listen((doc) {
//       final data = doc.data();

//       final blocked = List<String>.from(data?['blocked'] ?? []);
//       _theyBlockedMe = blocked.contains(myUid);

//       _otherTyping = data?['typingTo'] == myUid;

//       // Online & lastSeen
//       if (data?['isOnline'] == true) {
//         _lastSeenOtherUser = DateTime.now();
//       } else {
//         _lastSeenOtherUser =
//             (data?['lastSeen'] as Timestamp?)?.toDate() ?? DateTime.now();
//       }

//       notifyListeners();
//     });
//   }

//   Future<void> sendMessage(
//     String chatId,
//     String otherUserId,
//     String text,
//   ) async {
//     final trimmed = text.trim();
//     if (trimmed.isEmpty || _iBlockedThem || _theyBlockedMe) return;

//     final myUid = _auth.currentUser!.uid;

//     // 1) produce a stable messageId we can also use offline
//     final messageId = _chat.newMessageId();

//     // 2) write to Hive immediately (UI shows instantly)
//     final now = DateTime.now();
//     final localHive = HiveMessage(
//       id: messageId, // pure message id
//       senderId: myUid,
//       receiverId: otherUserId,
//       text: trimmed,
//       timestamp: now,
//       seen: false,
//       delivered: false,
//     );
//     await _hiveBox.put(hiveKey(chatId, messageId), localHive);

//     _messages.add(MessageModel(
//       id: localHive.id,
//       senderId: localHive.senderId,
//       receiverId: localHive.receiverId,
//       text: localHive.text,
//       timestamp: localHive.timestamp,
//       seen: localHive.seen,
//       delivered: localHive.delivered,
//     ));
//     notifyListeners();

//     // 3) try to send to Firestore using SAME id; if it fails, enqueue
//     try {
//       await _chat.sendMessage(
//         chatId,
//         otherUserId,
//         trimmed,
//         clientId: messageId, // keep ids identical
//       );

//       // mark delivered in Hive
//       final deliveredHive = HiveMessage(
//         id: localHive.id,
//         senderId: localHive.senderId,
//         receiverId: localHive.receiverId,
//         text: localHive.text,
//         timestamp: localHive.timestamp,
//         seen: localHive.seen,
//         delivered: true,
//       );
//       await _hiveBox.put(hiveKey(chatId, messageId), deliveredHive);

//       // update in-memory list (delivered)
//       final idx = _messages.indexWhere((m) => m.id == messageId);
//       if (idx != -1) {
//         _messages[idx] = MessageModel(
//           id: _messages[idx].id,
//           senderId: _messages[idx].senderId,
//           receiverId: _messages[idx].receiverId,
//           text: _messages[idx].text,
//           timestamp: _messages[idx].timestamp,
//           seen: _messages[idx].seen,
//           delivered: true,
//         );
//         notifyListeners();
//       }
//     } catch (_) {
//       // offline -> queue it
//       _offlineQueue.add(localHive);
//     }
//   }

//   Future<void> _sendOfflineQueue() async {
//     if (_offlineQueue.isEmpty) return;

//     final queue = List<HiveMessage>.from(_offlineQueue);
//     _offlineQueue.clear();

//     for (var msg in queue) {
//       try {
//         // We need the chatId to send; derive it from Hive key lookup
//         // Since queue contains only message entries (not keys), we scan keys to find a matching one.
//         // (Cheap and safe because volume is small for offline)
//         String? chatIdOfMsg;
//         for (final key in _hiveBox.keys) {
//           if (key is String && key.endsWith('_${msg.id}')) {
//             chatIdOfMsg = key.split('').sublist(0, 2).join(''); // handles uid_uid
//             break;
//           }
//         }
//         if (chatIdOfMsg == null) throw Exception('chatId not found for queued msg');

//         await _chat.sendMessage(
//           chatIdOfMsg,
//           msg.receiverId,
//           msg.text,
//           clientId: msg.id, // same id -> no duplicates
//         );

//         final updatedHive = HiveMessage(
//           id: msg.id,
//           senderId: msg.senderId,
//           receiverId: msg.receiverId,
//           text: msg.text,
//           timestamp: msg.timestamp,
//           seen: msg.seen,
//           delivered: true,
//         );
//         await _hiveBox.put(hiveKey(chatIdOfMsg, msg.id), updatedHive);
//       } catch (_) {
//         // still offline -> keep it queued
//         _offlineQueue.add(msg);
//       }
//     }
//   }

//   Future<void> setTyping(String? typingTo) async {
//     final uid = _auth.currentUser!.uid;
//     await _chat.setTyping(uid, typingTo);
//   }

//   @override
//   void dispose() {
//     _msgSub?.cancel();
//     _myUserSub?.cancel();
//     _otherUserSub?.cancel();
//     super.dispose();
//   }
// }

// lib/providers/chat_provider.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/message_model.dart';
import '../models/message_hive_model.dart';
import '../services/chat_service.dart';
import '../services/firestore_service.dart';

class ChatProvider with ChangeNotifier {
  final ChatService _chat = ChatService();
  final FirestoreService _firestore = FirestoreService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // messages shown in UI
  List<MessageModel> _messages = [];
  List<MessageModel> get messages => _messages;

  // typing/online/lastSeen
  bool _otherTyping = false;
  bool get otherTyping => _otherTyping;

  bool _otherIsOnline = false;
  bool get otherIsOnline => _otherIsOnline;

  DateTime? _lastSeenOtherUser;
  DateTime? get lastSeenOtherUser => _lastSeenOtherUser;

  // block flags
  bool _iBlockedThem = false;
  bool _theyBlockedMe = false;
  bool get iBlockedThem => _iBlockedThem;
  bool get theyBlockedMe => _theyBlockedMe;

  // chat/session state
  String? _currentChatId;
  String? get currentChatId => _currentChatId;
  String get currentUserId => _auth.currentUser?.uid ?? '';

  // Hive storage
  late Box<HiveMessage> _hiveBox;
  bool _hiveOpened = false;

  // offline retry queue
  final List<_QueuedMessage> _offlineQueue = [];

  // Firestore listeners
  StreamSubscription<List<MessageModel>>? _msgsSub;
  StreamSubscription? _myBlockSub;
  StreamSubscription? _theirBlockSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _otherUserSub;

  Future<void> initHive() async {
    if (!Hive.isBoxOpen('messages')) {
      _hiveBox = await Hive.openBox<HiveMessage>('messages');
    } else {
      _hiveBox = Hive.box<HiveMessage>('messages');
    }
    _hiveOpened = true;
  }

  String hiveKey(String chatId, String messageId) => '${chatId}_$messageId';

  List<HiveMessage> _hiveMessagesForChat(String chatId) {
    final list = <HiveMessage>[];
    for (final key in _hiveBox.keys) {
      if (key is String && key.startsWith('${chatId}_')) {
        final v = _hiveBox.get(key);
        if (v != null) list.add(v);
      }
    }
    list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return list;
  }

  MessageModel _fromHive(HiveMessage hm) {
    return MessageModel(
      id: hm.id,
      senderId: hm.senderId,
      receiverId: hm.receiverId,
      text: hm.text,
      timestamp: hm.timestamp,
      seen: hm.seen,
      delivered: hm.delivered,
    );
  }

  Future<void> _listenToChat(String chatId) async {
    if (!_hiveOpened) await initHive();

    _msgsSub?.cancel();
    _currentChatId = chatId;

    // preload from Hive
    _messages = _hiveMessagesForChat(chatId).map(_fromHive).toList();
    notifyListeners();

    // listen Firestore messages
    _msgsSub = _chat.messagesStream(chatId).listen((remoteList) async {
      for (var m in remoteList) {
        final key = hiveKey(chatId, m.id);
        final exists = _hiveBox.containsKey(key);
        if (!exists) {
          await _hiveBox.put(
            key,
            HiveMessage(
              id: m.id,
              senderId: m.senderId,
              receiverId: m.receiverId,
              text: m.text,
              timestamp: m.timestamp,
              seen: m.seen,
              delivered: m.delivered,
            ),
          );
        } else {
          final cur = _hiveBox.get(key)!;
          if (cur.seen != m.seen ||
              cur.delivered != m.delivered ||
              cur.text != m.text) {
            await _hiveBox.put(
              key,
              HiveMessage(
                id: m.id,
                senderId: m.senderId,
                receiverId: m.receiverId,
                text: m.text,
                timestamp: m.timestamp,
                seen: m.seen,
                delivered: m.delivered,
              ),
            );
          }
        }
      }

      _messages = _hiveMessagesForChat(chatId).map(_fromHive).toList();
      notifyListeners();

      await markChatAsRead(chatId);
      await _sendOfflineQueue();
    });
  }

  Future<void> openChat(String chatId, String otherUserId) async {
    final myUid = _auth.currentUser!.uid;

    await _chat.setOnline(myUid, true);
    await _listenToChat(chatId);
    await markChatAsRead(chatId);

    // ✅ listen for block state using subcollections
    _myBlockSub?.cancel();
    _myBlockSub =
        _firestore.isBlocked(myUid, otherUserId).listen((blocked) {
      _iBlockedThem = blocked;
      notifyListeners();
    });

    _theirBlockSub?.cancel();
    _theirBlockSub =
        _firestore.isBlocked(otherUserId, myUid).listen((blocked) {
      _theyBlockedMe = blocked;
      notifyListeners();
    });

    // still listen for presence/typing
    _otherUserSub?.cancel();
    _otherUserSub = _chat.watchUser(otherUserId).listen((doc) {
      final data = doc.data();
      _otherTyping = (data?['typingTo'] == myUid);
      _otherIsOnline = (data?['isOnline'] == true);

      if (data?['isOnline'] == true) {
        _lastSeenOtherUser = DateTime.now();
      } else {
        final ls = data?['lastSeen'];
        _lastSeenOtherUser =
            (ls is Timestamp) ? ls.toDate() : null;
      }
      notifyListeners();
    });
  }

  Future<void> markChatAsRead(String chatId) async {
    final myUid = _auth.currentUser!.uid;
    await _chat.markChatAsRead(chatId, myUid);

    for (final key in _hiveBox.keys) {
      if (key is String && key.startsWith('${chatId}_')) {
        final cur = _hiveBox.get(key);
        if (cur != null && !cur.seen && cur.receiverId == myUid) {
          await _hiveBox.put(
            key,
            HiveMessage(
              id: cur.id,
              senderId: cur.senderId,
              receiverId: cur.receiverId,
              text: cur.text,
              timestamp: cur.timestamp,
              seen: true,
              delivered: cur.delivered,
            ),
          );
        }
      }
    }
    _messages = _hiveMessagesForChat(chatId).map(_fromHive).toList();
    notifyListeners();
  }

  Future<void> sendMessage(
    String chatId,
    String otherUserId,
    String text,
  ) async {
    final myUid = _auth.currentUser!.uid;
    if (text.trim().isEmpty || _iBlockedThem || _theyBlockedMe) return;
    if (!_hiveOpened) await initHive();

    final msgId = _chat.newMessageId(chatId);
    final hm = HiveMessage(
      id: msgId,
      senderId: myUid,
      receiverId: otherUserId,
      text: text,
      timestamp: DateTime.now(),
      seen: false,
      delivered: false,
    );
    final key = hiveKey(chatId, msgId);
    await _hiveBox.put(key, hm);

    _messages = _hiveMessagesForChat(chatId).map(_fromHive).toList();
    notifyListeners();

    try {
      await _chat.sendMessage(chatId, otherUserId, text, clientId: msgId);

      final cur = _hiveBox.get(key);
      if (cur != null && !cur.delivered) {
        await _hiveBox.put(
          key,
          HiveMessage(
            id: cur.id,
            senderId: cur.senderId,
            receiverId: cur.receiverId,
            text: cur.text,
            timestamp: cur.timestamp,
            seen: cur.seen,
            delivered: true,
          ),
        );
      }

      _messages = _hiveMessagesForChat(chatId).map(_fromHive).toList();
      notifyListeners();
    } catch (_) {
      _offlineQueue.add(_QueuedMessage(chatId, hm));
    }
  }

  Future<void> _sendOfflineQueue() async {
    if (_offlineQueue.isEmpty) return;
    final copy = List<_QueuedMessage>.from(_offlineQueue);
    _offlineQueue.clear();

    for (var q in copy) {
      final chatId = q.chatId;
      final msg = q.msg;
      try {
        await _chat.sendMessage(
          chatId,
          msg.receiverId,
          msg.text,
          clientId: msg.id,
        );

        final key = hiveKey(chatId, msg.id);
        final cur = _hiveBox.get(key);
        if (cur != null && !cur.delivered) {
          await _hiveBox.put(
            key,
            HiveMessage(
              id: cur.id,
              senderId: cur.senderId,
              receiverId: cur.receiverId,
              text: cur.text,
              timestamp: cur.timestamp,
              seen: cur.seen,
              delivered: true,
            ),
          );
        }
      } catch (_) {
        _offlineQueue.add(q);
      }
    }

    if (_currentChatId != null) {
      _messages = _hiveMessagesForChat(_currentChatId!).map(_fromHive).toList();
      notifyListeners();
    }
  }

  Future<void> setTyping(String? typingTo, bool bool) async {
    final uid = _auth.currentUser!.uid;
    await _chat.setTyping(uid, typingTo);
  }

  @override
  void dispose() {
    _msgsSub?.cancel();
    _myBlockSub?.cancel();
    _theirBlockSub?.cancel();
    _otherUserSub?.cancel();
    super.dispose();
  }
  // Add this method to your ChatProvider
Future<void> refreshBlockStatus(String otherUserId) async {
  final myUid = _auth.currentUser!.uid;
  
  // Manually check and update block status
  final iBlocked = await _firestore.isBlocked(myUid, otherUserId).first;
  final theyBlocked = await _firestore.isBlocked(otherUserId, myUid).first;
  
  _iBlockedThem = iBlocked;
  _theyBlockedMe = theyBlocked;
  
  notifyListeners();
}
}

class _QueuedMessage {
  final String chatId;
  final HiveMessage msg;
  _QueuedMessage(this.chatId, this.msg);
}





// State management cleanup

// ChatProvider documentation

// whatsapp clone feature

// added layout container

// updated logic
