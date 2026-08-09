import 'package:flutter/material.dart';
import '../utils/constants.dart';

class UserTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const UserTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const CircleAvatar(radius: kAvatarRadius, child: Icon(Icons.person)),
      title: Text(title),
      subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      onTap: onTap,
    );
  }
}

// delete message function

// auth bug fix
