import 'package:depi_final_project/core/enums/order_status.dart';
import 'package:depi_final_project/core/routing/app_router.dart';
import 'package:depi_final_project/core/widgets/feedback/app_feedback.dart';
import 'package:depi_final_project/features/chat/data/datasources/firestore_chat_data_source.dart';
import 'package:depi_final_project/features/chat/logic/cubits/chat_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

abstract final class PharmacyContactHelper {
  static String relativeTimeArabic(DateTime date, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(date);
    if (diff.inMinutes < 1) return 'الآن';
    if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
    return 'منذ ${diff.inDays} يوم';
  }

  static Future<void> callCustomer(
    BuildContext context,
    String rawPhone,
  ) async {
    final normalized = rawPhone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(normalized)) {
      AppFeedback.showSnackBar(
        context,
        'رقم الهاتف غير متاح للاتصال',
        type: FeedbackType.error,
      );
      return;
    }
    try {
      final launched = await launchUrl(Uri(scheme: 'tel', path: normalized));
      if (!launched && context.mounted) {
        AppFeedback.showSnackBar(
          context,
          'تعذر فتح تطبيق الاتصال على هذا الجهاز',
          type: FeedbackType.error,
        );
      }
    } on PlatformException {
      if (context.mounted) {
        AppFeedback.showSnackBar(
          context,
          'تعذر فتح تطبيق الاتصال على هذا الجهاز',
          type: FeedbackType.error,
        );
      }
    }
  }

  static Future<void> openCustomerChat(
    BuildContext context, {
    required String customerId,
    required String pharmacyId,
  }) async {
    final chatId = FirestoreChatDataSource.chatIdForPair(
      customerId,
      pharmacyId,
    );
    ChatCubit? chatCubit;
    try {
      chatCubit = context.read<ChatCubit>();
    } catch (_) {
      chatCubit = null;
    }

    if (chatCubit == null) {
      AppFeedback.showSnackBar(
        context,
        'خدمة المحادثات غير متاحة حالياً',
        type: FeedbackType.error,
      );
      return;
    }

    final knownLocally = chatCubit.state.conversations.any(
      (c) => c.id == chatId,
    );
    if (knownLocally) {
      if (context.mounted) {
        context.push('${AppRoutes.chats}/$chatId');
      }
      return;
    }

    try {
      await chatCubit.repository.getConversation(chatId);
      if (context.mounted) {
        context.push('${AppRoutes.chats}/$chatId');
      }
    } on ChatException {
      if (context.mounted) {
        AppFeedback.showSnackBar(
          context,
          'لم يبدأ العميل محادثة مع الصيدلية بعد. يمكنك الاتصال به هاتفياً.',
          type: FeedbackType.information,
        );
      }
    } catch (_) {
      if (context.mounted) {
        AppFeedback.showSnackBar(
          context,
          'تعذر فتح المحادثة مع العميل حالياً',
          type: FeedbackType.error,
        );
      }
    }
  }

  static String? resolvedCustomerName(
    BuildContext context, {
    required String customerId,
    required String pharmacyId,
    required Map<String, dynamic> deliveryAddress,
  }) {
    final fromAddress = deliveryAddress['customerName']?.toString().trim();
    if (fromAddress != null && fromAddress.isNotEmpty) return fromAddress;

    try {
      final chatId = FirestoreChatDataSource.chatIdForPair(
        customerId,
        pharmacyId,
      );
      final chats = context.read<ChatCubit>().state.conversations;
      for (final chat in chats) {
        if (chat.id == chatId && chat.customerName.trim().isNotEmpty) {
          return chat.customerName;
        }
      }
    } catch (_) {
      // ChatCubit not provided in isolated widget tests.
    }
    return null;
  }

  static String paymentBadgeText(String paymentMethod, bool isPaid) {
    switch (paymentMethod) {
      case 'paymob_card':
        return isPaid ? 'مدفوع بالبطاقة' : 'بطاقة بنكية';
      case 'paymob_wallet':
        return isPaid ? 'مدفوع بالمحفظة' : 'محفظة إلكترونية';
      case 'instapay':
        return isPaid ? 'مدفوع إنستاباي' : 'إنستاباي';
      case 'vodafone_cash':
        return isPaid ? 'مدفوع فودافون كاش' : 'فودافون كاش';
      default:
        return 'دفع عند الاستلام';
    }
  }

  static String statusActionConfirmTitle(OrderStatus next) => switch (next) {
    OrderStatus.accepted => 'قبول الطلب',
    OrderStatus.preparing => 'بدء تحضير الطلب',
    OrderStatus.ready => 'تأكيد خروج الأوردر',
    OrderStatus.completed => 'تأكيد تسليم الطلب',
    _ => 'تحديث حالة الطلب',
  };
}
