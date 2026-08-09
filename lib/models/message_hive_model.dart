// lib\models\message_hive_model.dart
import 'package:hive/hive.dart';

part 'message_hive_model.g.dart'; 

@HiveType(typeId: 0)
class HiveMessage extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String senderId;

  @HiveField(2)
  String receiverId;

  @HiveField(3)
  String text;

  @HiveField(4)
  DateTime timestamp;

  @HiveField(5)
  bool seen;

  @HiveField(6)
  bool delivered;

  HiveMessage({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.text,
    required this.timestamp,
    this.seen = false,
    this.delivered = false,
  });

  factory HiveMessage.fromMap(Map<String, dynamic> data) {
    return HiveMessage(
      id: data['id'] ?? '',
      senderId: data['senderId'] ?? '',
      receiverId: data['receiverId'] ?? '',
      text: data['text'] ?? '',
      timestamp: (data['timestamp'] as DateTime?) ?? DateTime.now(),
      seen: data['seen'] ?? false,
      delivered: data['delivered'] ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'senderId': senderId,
        'receiverId': receiverId,
        'text': text,
        'timestamp': timestamp,
        'seen': seen,
        'delivered': delivered,
      };
}
// whatsapp clone feature
