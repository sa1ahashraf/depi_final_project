import 'package:flutter/material.dart';
import 'package:depi_final_project/core/enums/user_role.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/features/chat/data/models/chat_model.dart';
import 'package:depi_final_project/features/chat/data/models/chat_order_summary.dart';
import 'package:depi_final_project/features/chat/presentation/widgets/chat_avatar.dart';

class ChatConversationTile extends StatelessWidget {
  final ChatModel conversation;
  final ChatOrderSummary? order;
  final UserRole role;
  final VoidCallback onTap;

  const ChatConversationTile({
    super.key,
    required this.conversation,
    required this.order,
    required this.role,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final unreadCount = conversation.unreadCountFor(role);
    final timestamp = conversation.lastMessageAt ?? conversation.createdAt;

    return Material(
      color: AppColors.background,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.pageMargin,
            vertical: AppDimensions.spacingMedium,
          ),
          child: Row(
            children: [
              ChatAvatar(
                photoUrl: conversation.otherPhotoUrlFor(role),
                displayName: conversation.otherNameFor(role),
                radius: 25,
              ),
              const SizedBox(width: AppDimensions.spacingMedium),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            conversation.otherNameFor(role),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (order?.orderReference != null) ...[
                          const SizedBox(width: AppDimensions.spacingSmall),
                          _OrderReference(reference: order!.orderReference!),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppDimensions.spacingXSmall),
                    Text(
                      conversation.lastMessage.isEmpty
                          ? 'ابدأ المحادثة'
                          : conversation.lastMessage,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textPrimary.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppDimensions.spacingSmall),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _formatTimestamp(context, timestamp),
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.secondary, fontSize: 11),
                  ),
                  const SizedBox(height: AppDimensions.spacingSmall),
                  if (unreadCount > 0)
                    Container(
                      constraints: const BoxConstraints(
                        minWidth: 20,
                        minHeight: 20,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        unreadCount > 99 ? '99+' : '$unreadCount',
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: AppColors.white),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTimestamp(BuildContext context, DateTime? timestamp) {
    if (timestamp == null) return '';
    final now = DateTime.now();
    final local = timestamp.toLocal();
    final difference = now.difference(local);
    if (difference.inMinutes < 1) return 'الآن';
    if (difference.inHours < 1) return 'منذ ${difference.inMinutes} د';
    if (now.year == local.year &&
        now.month == local.month &&
        now.day == local.day) {
      return TimeOfDay.fromDateTime(local).format(context);
    }
    if (difference.inDays == 1) return 'أمس';
    if (difference.inDays < 7) return 'منذ ${difference.inDays} أيام';
    return '${local.day}/${local.month}';
  }
}

class _OrderReference extends StatelessWidget {
  final String reference;

  const _OrderReference({required this.reference});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: AppColors.warning15,
      borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
    ),
    child: Text(
      reference,
      style: Theme.of(context).textTheme.labelSmall
          ?.copyWith(color: AppColors.warning, fontSize: 9),
    ),
  );
}
