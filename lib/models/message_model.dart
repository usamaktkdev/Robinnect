import 'package:cloud_firestore/cloud_firestore.dart'; 

class MessageModel {
  final String id;
  final String senderId;
  final String receiverId;
  final String text;
  final DateTime timestamp;
  final bool seen;
  final bool delivered;

  MessageModel({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.text,
    required this.timestamp,
    this.seen = false,
    this.delivered = false,
  });

  factory MessageModel.fromFirestore({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return MessageModel(
      id: id,
      senderId: data['senderId'] ?? '',
      receiverId: data['receiverId'] ?? '',
      text: data['text'] ?? '',
      timestamp: (data['timestamp'] is Timestamp)
          ? (data['timestamp'] as Timestamp).toDate()
          : DateTime.now(),
      seen: data['seen'] ?? false,
      delivered: data['delivered'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'senderId': senderId,
      'receiverId': receiverId,
      'text': text,
      'timestamp': timestamp,
      'seen': seen,
      'delivered': delivered,
    };
  }
}
// auth bug fix

// auth bug fix
