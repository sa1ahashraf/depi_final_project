import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:depi_final_project/core/enums/user_role.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/core/widgets/feedback/app_feedback.dart';
import 'package:depi_final_project/features/chat/logic/cubits/chat_cubit.dart';
import 'package:depi_final_project/features/chat/logic/cubits/chat_state.dart';
import 'package:depi_final_project/features/chat/presentation/widgets/chat_conversation_tile.dart';
import 'package:depi_final_project/core/routing/app_router.dart';
import 'package:depi_final_project/features/customer/shared/widgets/customer_bottom_nav_bar.dart';

class ConversationsScreen extends StatefulWidget {
  const ConversationsScreen({super.key});

  @override
  State<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends State<ConversationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ChatCubit>().loadConversations();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        titleSpacing: AppDimensions.pageMargin,
        title: BlocBuilder<ChatCubit, ChatState>(
          builder: (context, state) => Row(
            children: [
              const CircleAvatar(
                radius: 19,
                backgroundColor: AppColors.primary,
                child: Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 20,
                  color: AppColors.white,
                ),
              ),
              const SizedBox(width: AppDimensions.spacingSmall),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'المحادثات الطبية',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (state.role != null)
                      Text(
                        state.role == UserRole.customer
                            ? 'محادثاتك مع الصيدليات'
                            : 'محادثات العملاء مع صيدليتك',
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: AppColors.secondary),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            onPressed: () =>
                context.read<ChatCubit>().loadConversations(refresh: true),
            tooltip: 'تحديث المحادثات',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      bottomNavigationBar: const CustomerBottomNavBar(currentIndex: 2),
      body: SafeArea(
        top: false,
        child: BlocConsumer<ChatCubit, ChatState>(
          listenWhen: (previous, current) =>
              previous.orderErrorMessage != current.orderErrorMessage &&
              current.orderErrorMessage != null,
          listener: (context, state) => AppFeedback.showSnackBar(
            context,
            state.orderErrorMessage!,
            type: FeedbackType.error,
          ),
          builder: (context, state) {
            if (state.status == ChatStatus.loading &&
                state.conversations.isEmpty) {
              return const AppLoadingIndicator();
            }
            if (state.status == ChatStatus.error &&
                state.conversations.isEmpty) {
              return AppErrorWidget(
                message: state.errorMessage ?? 'تعذر تحميل المحادثات',
                onRetry: () =>
                    context.read<ChatCubit>().loadConversations(refresh: true),
              );
            }
            final role = state.role;
            if (role == null) {
              return const AppErrorWidget(message: 'تعذر تحديد نوع الحساب');
            }

            final visibleChats = state.visibleConversations;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.pageMargin,
                    AppDimensions.spacingSmall,
                    AppDimensions.pageMargin,
                    0,
                  ),
                  child: TextField(
                    onChanged: context.read<ChatCubit>().updateSearchQuery,
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(
                      hintText: 'ابحث في المحادثات أو اسم الصيدلية والدواء...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                ),
                _ChatFilters(state: state),
                const Divider(height: 1),
                if (state.status == ChatStatus.error &&
                    state.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.all(AppDimensions.spacingSmall),
                    child: Text(
                      state.errorMessage!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.error),
                    ),
                  ),
                Expanded(
                  child: visibleChats.isEmpty
                      ? _EmptyConversations(
                          hasConversations: state.conversations.isNotEmpty,
                          role: role,
                          onReset: () {
                            context.read<ChatCubit>()
                              ..updateSearchQuery('')
                              ..selectFilter(ChatFilter.all);
                          },
                        )
                      : ListView.separated(
                          itemCount: visibleChats.length,
                          separatorBuilder: (context, index) =>
                              const Divider(height: 1, indent: 84),
                          itemBuilder: (context, index) {
                            final chat = visibleChats[index];
                            return ChatConversationTile(
                              conversation: chat,
                              order: state.orderSummaries[chat.id],
                              role: role,
                              onTap: () =>
                                  context.push('${AppRoutes.chats}/${chat.id}'),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ChatFilters extends StatelessWidget {
  final ChatState state;

  const _ChatFilters({required this.state});

  @override
  Widget build(BuildContext context) {
    final filters = [
      (ChatFilter.all, 'الكل', state.conversations.length),
      (ChatFilter.unread, 'غير مقروءة', state.unreadConversationCount),
      (
        ChatFilter.activeOrders,
        'طلبات جارية',
        state.activeOrderConversationCount,
      ),
    ];

    return SizedBox(
      height: 54,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.pageMargin,
          vertical: AppDimensions.spacingSmall,
        ),
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (context, index) =>
            const SizedBox(width: AppDimensions.spacingSmall),
        itemBuilder: (context, index) {
          final (filter, label, count) = filters[index];
          final selected = state.filter == filter;
          return ChoiceChip(
            selected: selected,
            label: Text('$label ($count)'),
            onSelected: (_) => context.read<ChatCubit>().selectFilter(filter),
            selectedColor: AppColors.primary,
            backgroundColor: AppColors.white,
            labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: selected ? AppColors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            side: BorderSide(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          );
        },
      ),
    );
  }
}

class _EmptyConversations extends StatelessWidget {
  final bool hasConversations;
  final UserRole role;
  final VoidCallback onReset;

  const _EmptyConversations({
    required this.hasConversations,
    required this.role,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final message = hasConversations
        ? 'لا توجد محادثات تطابق البحث أو التصفية'
        : role == UserRole.customer
        ? 'لا توجد محادثات بعد. ابدأ محادثة من صفحة الصيدلية.'
        : 'لا توجد محادثات مع العملاء حتى الآن';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spacingLarge),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasConversations
                  ? Icons.search_off_rounded
                  : Icons.forum_outlined,
              size: 52,
              color: AppColors.secondary,
            ),
            const SizedBox(height: AppDimensions.spacingMedium),
            Text(message, textAlign: TextAlign.center),
            if (hasConversations)
              TextButton(
                onPressed: onReset,
                child: const Text('مسح البحث والفلاتر'),
              ),
          ],
        ),
      ),
    );
  }
}
