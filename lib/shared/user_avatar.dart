import 'package:flutter/material.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/user_model.dart';

/// The signed-in user's picture, with initials behind it.
///
/// Every failure path — no URL, a dead URL, a slow one — lands on the same
/// initials avatar, so an account photo can never leave a hole in a header or
/// take the screen down with it.
class UserAvatar extends StatelessWidget {
  final UserModel user;
  final double radius;

  const UserAvatar({super.key, required this.user, this.radius = 26});

  @override
  Widget build(BuildContext context) {
    final photoUrl = user.photoUrl;
    final fallback = CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.chakra,
      child: Text(
        user.initials,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: AppColors.surface,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    if (photoUrl == null || photoUrl.isEmpty) return fallback;

    return ClipOval(
      child: Image.network(
        photoUrl,
        height: radius * 2,
        width: radius * 2,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallback,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : fallback,
      ),
    );
  }
}
