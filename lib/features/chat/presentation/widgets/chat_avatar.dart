import 'package:flutter/material.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';

class ChatAvatar extends StatelessWidget {
  final String? photoUrl;
  final String displayName;
  final double radius;

  const ChatAvatar({
    super.key,
    required this.photoUrl,
    required this.displayName,
    this.radius = 24,
  });

  @override
  Widget build(BuildContext context) {
    final url = photoUrl?.trim();
    return Semantics(
      label: displayName,
      image: true,
      child: CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.surface,
        child: url == null || url.isEmpty
            ? _fallback()
            : ClipOval(
                child: Image.network(
                  url,
                  width: radius * 2,
                  height: radius * 2,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => _fallback(),
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return _fallback();
                  },
                ),
              ),
      ),
    );
  }

  Widget _fallback() => Icon(
    Icons.person_outline_rounded,
    size: radius * 1.15,
    color: AppColors.primary,
  );
}
