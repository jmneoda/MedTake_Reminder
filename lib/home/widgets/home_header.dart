import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/user_avatar.dart';
import '../../profile/profile_provider.dart';

/// Profile photo, "Welcome back," and the user's name.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>();
    final c = context.colors;
    final name = profile.fullName.trim();

    return Row(
      children: [
        UserAvatar(size: 60, photo: profile.photoBytes),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Welcome back,', style: TextStyle(color: c.muted)),
              Text(
                name.isEmpty ? 'User' : name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
    );
  }
}