import 'package:flutter/material.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/features/chat/data/models/chat_message_model.dart';

class ChatMessageBubble extends StatelessWidget {
  final ChatMessageModel message;
  final String currentUserId;

  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    final isMine = message.senderId == currentUserId;
    final time = message.createdAt == null
        ? ''
        : TimeOfDay.fromDateTime(message.createdAt!.toLocal()).format(context);

    return Align(
      alignment: isMine
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.centerEnd,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(
            vertical: AppDimensions.spacingXSmall,
            horizontal: AppDimensions.pageMargin,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacingMedium,
            vertical: AppDimensions.spacingSmall + 2,
          ),
          decoration: BoxDecoration(
            color: isMine ? AppColors.primary : AppColors.white,
            borderRadius: BorderRadiusDirectional.only(
              topStart: const Radius.circular(AppDimensions.radiusLarge),
              topEnd: const Radius.circular(AppDimensions.radiusLarge),
              bottomStart: Radius.circular(
                isMine ? AppDimensions.radiusSmall : AppDimensions.radiusLarge,
              ),
              bottomEnd: Radius.circular(
                isMine ? AppDimensions.radiusLarge : AppDimensions.radiusSmall,
              ),
            ),
            border: isMine ? null : Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message.text,
                textAlign: TextAlign.start,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: isMine ? AppColors.white : AppColors.textPrimary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: AppDimensions.spacingXSmall),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    time,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: isMine
                          ? AppColors.white80
                          : AppColors.textPrimary.withValues(alpha: 0.55),
                    ),
                  ),
                  if (isMine) ...[
                    const SizedBox(width: AppDimensions.spacingXSmall),
                    Icon(
                      message.isRead ? Icons.done_all_rounded : Icons.done,
                      size: 15,
                      color: message.isRead
                          ? AppColors.white
                          : AppColors.white70,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
