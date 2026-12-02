import 'package:flutter/material.dart';
import 'package:depi_final_project/core/enums/user_role.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';

class ChatMessageComposer extends StatefulWidget {
  final UserRole role;
  final bool isSending;
  final Future<bool> Function(String text) onSend;

  const ChatMessageComposer({
    super.key,
    required this.role,
    required this.isSending,
    required this.onSend,
  });

  @override
  State<ChatMessageComposer> createState() => _ChatMessageComposerState();
}

class _ChatMessageComposerState extends State<ChatMessageComposer> {
  final TextEditingController _controller = TextEditingController();
  bool _hasText = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || widget.isSending) return;
    final sent = await widget.onSend(text);
    if (sent && mounted) {
      _controller.clear();
      setState(() => _hasText = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hint = widget.role == UserRole.customer
        ? 'اكتب رسالتك للصيدلية...'
        : 'اكتب رسالتك للعميل...';

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        decoration: const BoxDecoration(
          color: AppColors.background,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            IconButton(
              onPressed: null,
              tooltip: 'إرفاق الملفات قريبًا',
              icon: const Icon(Icons.attach_file_rounded),
              color: AppColors.secondary,
            ),
            IconButton(
              onPressed: null,
              tooltip: 'إرسال صورة قريبًا',
              icon: const Icon(Icons.camera_alt_outlined),
              color: AppColors.secondary,
            ),
            Expanded(
              child: TextField(
                controller: _controller,
                minLines: 1,
                maxLines: 4,
                maxLength: 2000,
                textInputAction: TextInputAction.newline,
                onChanged: (value) =>
                    setState(() => _hasText = value.trim().isNotEmpty),
                decoration: InputDecoration(
                  hintText: hint,
                  counterText: '',
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spacingMedium,
                    vertical: AppDimensions.spacingSmall + 2,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusXLarge,
                    ),
                    borderSide: BorderSide.none,
                  ),
                ),
                onSubmitted: (_) => _send(),
              ),
            ),
            const SizedBox(width: AppDimensions.spacingXSmall),
            IconButton.filled(
              onPressed: _hasText && !widget.isSending ? _send : null,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.primary,
                disabledBackgroundColor: AppColors.border,
                foregroundColor: AppColors.white,
                minimumSize: const Size(44, 44),
              ),
              icon: widget.isSending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded, size: 20),
              tooltip: 'إرسال',
            ),
          ],
        ),
      ),
    );
  }
}
