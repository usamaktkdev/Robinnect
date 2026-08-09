import 'package:flutter/material.dart';

/// Same chatId no matter who starts the chat
String buildChatId(String uid1, String uid2) {
  final list = [uid1, uid2]..sort();
  return '${list.first}_${list.last}';
}

/// Displays a simple text SnackBar to the user.
/// Useful for error handling and quick feedback.
void showSnack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}

// Global loading indicator helper

// delete message function
