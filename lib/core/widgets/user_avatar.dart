import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Round profile photo with a colored ring. Shows a person icon if no photo.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.size, this.photo});

  final double size;
  final Uint8List? photo;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Semantics(
      label: 'Profile photo',
      image: true,
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: c.primary, width: 3),
        ),
        child: CircleAvatar(
          radius: (size - 12) / 2,
          backgroundColor: c.tint,
          backgroundImage: photo != null ? MemoryImage(photo!) : null,
          child: photo == null
              ? Icon(Icons.person_outline, size: size * 0.5, color: c.primary)
              : null,
        ),
      ),
    );
  }
}