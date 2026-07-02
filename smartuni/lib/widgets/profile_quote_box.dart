import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';
import '../services/auth_service.dart';
import '../utils/app_theme_extensions.dart';

const int kProfileQuoteMaxLength = 120;

Future<bool> editProfileQuote(
  BuildContext context, {
  String? quote,
}) async {
  final controller = TextEditingController(text: quote?.trim() ?? '');
  final saved = await showDialog<String>(
    context: context,
    builder: (ctx) {
      return AlertDialog(
        title: const Text('Your quote'),
        content: TextField(
          controller: controller,
          maxLength: kProfileQuoteMaxLength,
          maxLines: 3,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Write a short quote about yourself…',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      );
    },
  );
  controller.dispose();
  if (saved == null || !context.mounted) return false;

  try {
    await AuthService.updateQuote(saved);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Quote saved')),
      );
    }
    return true;
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save quote: $e')),
      );
    }
    return false;
  }
}

class ProfileQuoteBox extends StatelessWidget {
  final String? quote;
  final VoidCallback? onUpdated;
  final bool compact;

  const ProfileQuoteBox({
    super.key,
    this.quote,
    this.onUpdated,
    this.compact = false,
  });

  String get _displayQuote {
    final value = quote?.trim() ?? '';
    return value.isEmpty ? 'No quote yet' : value;
  }

  bool get _hasQuote => quote?.trim().isNotEmpty == true;

  Future<void> _openEditor(BuildContext context) async {
    final saved = await editProfileQuote(context, quote: quote);
    if (saved) onUpdated?.call();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final borderColor = isDark
        ? Theme.of(context).dividerColor
        : AppColors.border;
    final fill = isDark
        ? context.cardSurface.withValues(alpha: 0.6)
        : AppColors.card;

    return Container(
      constraints: BoxConstraints(
        maxWidth: compact ? 160 : 200,
        minHeight: compact ? 72 : 88,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 8 : 10,
      ),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                'Quote',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.w700,
                  color: context.secondaryText,
                  fontSize: 11,
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: () => _openEditor(context),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.edit_outlined,
                    size: compact ? 16 : 18,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _displayQuote,
            style: AppTextStyles.caption.copyWith(
              color: _hasQuote
                  ? context.primaryText
                  : context.secondaryText,
              fontStyle: _hasQuote ? FontStyle.italic : FontStyle.normal,
              height: 1.35,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// Quote line for the social card gradient panel.
class SocialCardQuote extends StatelessWidget {
  final String? quote;

  const SocialCardQuote({super.key, this.quote});

  @override
  Widget build(BuildContext context) {
    final value = quote?.trim() ?? '';
    final text = value.isEmpty ? 'No quote yet' : '"$value"';

    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 4),
      child: Text(
        text,
        style: AppTextStyles.body.copyWith(
          color: Colors.white.withValues(alpha: value.isEmpty ? 0.55 : 0.9),
          fontStyle: value.isEmpty ? FontStyle.normal : FontStyle.italic,
          height: 1.35,
        ),
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
