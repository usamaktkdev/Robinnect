import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String status;
  final DateTime? lastSeen;
  final List<String> blocked;
  final bool isOnline;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.status,
    required this.lastSeen,
    required this.blocked,
    required this.isOnline,
  });
factory UserModel.fromMap(Map<String, dynamic> map) {
  final ls = map['lastSeen'];
  DateTime? parsedLastSeen;
  if (ls is Timestamp) {
    parsedLastSeen = ls.toDate();
  } else if (ls is DateTime) {
    parsedLastSeen = ls;
  } else if (ls is String) {
    parsedLastSeen = DateTime.tryParse(ls);
  }

  return UserModel(
    uid: map['uid']?.toString() ?? '',
    name: map['name']?.toString() ?? 'Unknown',
    email: map['email']?.toString() ?? '',
    status: map['status']?.toString() ?? '',
    lastSeen: parsedLastSeen,
    blocked: map['blocked'] is List ? List<String>.from(map['blocked']) : <String>[],
    isOnline: (map['isOnline'] ?? false) as bool,
  );
}

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'name': name,
        'email': email,
        'status': status,
        'lastSeen': lastSeen, 
        'blocked': blocked,
        'isOnline': isOnline,
      };
}
// User model helper methods

// delete message function
