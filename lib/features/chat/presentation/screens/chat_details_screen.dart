import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/core/widgets/feedback/app_feedback.dart';
import 'package:depi_final_project/features/chat/logic/cubits/chat_cubit.dart';
import 'package:depi_final_project/features/chat/logic/cubits/chat_state.dart';
import 'package:depi_final_project/features/chat/presentation/widgets/chat_avatar.dart';
import 'package:depi_final_project/features/chat/presentation/widgets/chat_message_bubble.dart';
import 'package:depi_final_project/features/chat/presentation/widgets/chat_message_composer.dart';

class ChatDetailsScreen extends StatefulWidget {
  final String chatId;

  const ChatDetailsScreen({super.key, required this.chatId});

  @override
  State<ChatDetailsScreen> createState() => _ChatDetailsScreenState();
}

class _ChatDetailsScreenState extends State<ChatDetailsScreen> {
  final ScrollController _scrollController = ScrollController();
  late final ChatCubit _chatCubit;
  String? _newestMessageId;

  @override
  void initState() {
    super.initState();
    _chatCubit = context.read<ChatCubit>();
    _scrollController.addListener(_loadOlderWhenNeeded);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _chatCubit.openConversation(widget.chatId);
    });
  }

  @override
  void dispose() {
    unawaited(_chatCubit.closeConversation());
    _scrollController
      ..removeListener(_loadOlderWhenNeeded)
      ..dispose();
    super.dispose();
  }

  void _loadOlderWhenNeeded() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 80) {
      context.read<ChatCubit>().loadOlderMessages();
    }
  }

  Future<void> _call(String? rawPhone) async {
    if (rawPhone == null) return;
    final phone = rawPhone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(phone)) return;
    try {
      final launched = await launchUrl(Uri(scheme: 'tel', path: phone));
      if (launched || !mounted) return;
      AppFeedback.showSnackBar(
        context,
        'تعذر بدء المكالمة من هذا الجهاز',
        type: FeedbackType.error,
      );
    } on PlatformException {
      if (!mounted) return;
      AppFeedback.showSnackBar(
        context,
        'تعذر بدء المكالمة من هذا الجهاز',
        type: FeedbackType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 0,
        title: BlocBuilder<ChatCubit, ChatState>(
          builder: (context, state) {
            final chat = state.activeConversation;
            final role = state.role;
            final name = chat != null && role != null
                ? chat.otherNameFor(role)
                : 'المحادثة';
            return Row(
              children: [
                IconButton(
                  onPressed: () => context.pop(),
                  tooltip: 'رجوع',
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
                ChatAvatar(
                  photoUrl: chat == null || role == null
                      ? null
                      : chat.otherPhotoUrlFor(role),
                  displayName: name,
                  radius: 20,
                ),
                const SizedBox(width: AppDimensions.spacingSmall),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      if (chat != null)
                        Text(
                          _orderReference(state, chat.id) ?? 'محادثة طبية',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: AppColors.secondary),
                        ),
                    ],
                  ),
                ),
                if (chat != null && role != null)
                  _CallButton(
                    phone: chat.otherPhoneFor(role),
                    onCall: () => _call(chat.otherPhoneFor(role)),
                  ),
                const SizedBox(width: AppDimensions.spacingSmall),
              ],
            );
          },
        ),
      ),
      body: BlocConsumer<ChatCubit, ChatState>(
        listenWhen: (previous, current) =>
            _newestMessageIdOf(previous) != _newestMessageIdOf(current) ||
            (previous.sendErrorMessage != current.sendErrorMessage &&
                current.sendErrorMessage != null) ||
            (previous.detailsErrorMessage != current.detailsErrorMessage &&
                current.detailsErrorMessage != null &&
                current.detailsStatus != ChatStatus.error),
        listener: (context, state) {
          final error = state.sendErrorMessage ?? state.detailsErrorMessage;
          if (error != null) {
            AppFeedback.showSnackBar(context, error, type: FeedbackType.error);
          }
          final newestId = _newestMessageIdOf(state);
          if (newestId != null && newestId != _newestMessageId) {
            _newestMessageId = newestId;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!_scrollController.hasClients) return;
              _scrollController.animateTo(
                0,
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
              );
            });
          }
        },
        builder: (context, state) {
          if (state.detailsStatus == ChatStatus.loading ||
              state.detailsStatus == ChatStatus.initial) {
            return const AppLoadingIndicator();
          }
          if (state.detailsStatus == ChatStatus.error) {
            return AppErrorWidget(
              message: state.detailsErrorMessage ?? 'تعذر فتح المحادثة',
              onRetry: () =>
                  context.read<ChatCubit>().openConversation(widget.chatId),
            );
          }

          final role = state.role;
          final userId = state.currentUser?.id;
          if (role == null || userId == null) {
            return const AppErrorWidget(
              message: 'تعذر التحقق من الحساب الحالي',
            );
          }

          return Column(
            children: [
              Expanded(
                child: state.messages.isEmpty
                    ? const _EmptyMessages()
                    : ListView.builder(
                        controller: _scrollController,
                        reverse: true,
                        padding: const EdgeInsets.symmetric(
                          vertical: AppDimensions.spacingSmall,
                        ),
                        itemCount:
                            state.messages.length +
                            (state.isLoadingOlderMessages ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index >= state.messages.length) {
                            return const Padding(
                              padding: EdgeInsets.all(
                                AppDimensions.spacingMedium,
                              ),
                              child: Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            );
                          }
                          final message = state.messages[index];
                          return ChatMessageBubble(
                            key: ValueKey(message.id),
                            message: message,
                            currentUserId: userId,
                          );
                        },
                      ),
              ),
              ChatMessageComposer(
                role: role,
                isSending: state.isSending,
                onSend: context.read<ChatCubit>().sendMessage,
              ),
            ],
          );
        },
      ),
    );
  }

  String? _orderReference(ChatState state, String chatId) =>
      state.orderSummaries[chatId]?.orderReference ??
      state.activeConversation?.orderReference;

  String? _newestMessageIdOf(ChatState state) =>
      state.messages.isEmpty ? null : state.messages.first.id;
}

class _CallButton extends StatelessWidget {
  final String? phone;
  final VoidCallback onCall;

  const _CallButton({required this.phone, required this.onCall});

  @override
  Widget build(BuildContext context) {
    final normalized = phone?.replaceAll(RegExp(r'[^0-9+]'), '') ?? '';
    final valid = RegExp(r'^\+?[0-9]{7,15}$').hasMatch(normalized);
    if (!valid) return const SizedBox.shrink();
    return IconButton(
      onPressed: onCall,
      tooltip: 'اتصال',
      icon: const Icon(Icons.call_outlined, color: AppColors.primary),
    );
  }
}

class _EmptyMessages extends StatelessWidget {
  const _EmptyMessages();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppDimensions.spacingLarge),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.forum_outlined,
            size: 48,
            color: AppColors.secondary,
          ),
          const SizedBox(height: AppDimensions.spacingMedium),
          Text(
            'ابدأ المحادثة برسالة للصيدلية',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    ),
  );
}
