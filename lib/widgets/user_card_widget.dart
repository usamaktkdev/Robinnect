import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../services/chat_service.dart';
import '../screens/chat_screen.dart';

class UserCardWidget extends StatelessWidget {
  final UserModel user;
  final bool isBlocked; 

  const UserCardWidget({
    super.key,
    required this.user,
    required this.isBlocked,
  });

  @override
  Widget build(BuildContext context) {
    final fs = FirestoreService();
    final myUid = fs.currentUid; 

    return Card(
      child: ListTile(
        title: Text(user.name),
        subtitle: Text(isBlocked ? "Blocked" : "Contact"),
        onTap: () async {
          if (isBlocked) return; 
          final chatService = ChatService();
          final chatId = await chatService.ensureChat(myUid, user.uid); 
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatScreen(
                chatId: chatId,
                otherUserId: user.uid,
                otherName: user.name,
                otherUid: user.uid, otherUserName: '', 
              ),
            ),
          );
        },
        trailing: isBlocked
            ? ElevatedButton(
                onPressed: () async {
                  await fs.unblockUser(myUid, user.uid); 
                },
                child: const Text("Unblock"),
              )
            : ElevatedButton(
                onPressed: () async {
                  await fs.removeContact(myUid, user.uid);
                },
                child: const Text("Remove"),
              ),
      ),
    );
  }
}
// Avatar border radius improvement

// updated logic
