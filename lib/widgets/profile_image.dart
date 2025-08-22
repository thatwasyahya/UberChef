import 'dart:io';
import 'package:flutter/material.dart';

class ProfileImage extends StatelessWidget {
  final Map<String, dynamic>? userData;
  final double radius;

  const ProfileImage({
    super.key,
    required this.userData,
    this.radius = 50,
  });

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: Colors.grey[200],
      backgroundImage: _getProfileImage(),
    );
  }

  ImageProvider _getProfileImage() {
    if (userData == null ||
        (userData!['photoUrl'] == null && userData!['profilePicture'] == null)) {
      return const AssetImage('assets/profile_placeholder.png');
    }

    final String? url = userData!['photoUrl'];
    final String? path = userData!['profilePicture'];

    if (url != null && url.startsWith('http')) {
      return NetworkImage(url);
    } else if (path != null) {
      if (path.startsWith('assets/')) {
        return AssetImage(path);
      } else {
        return FileImage(File(path));
      }
    }

    return const AssetImage('assets/profile_placeholder.png');
  }
}