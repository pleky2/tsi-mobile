import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

/// The marketplace-style address block shared by the account address book,
/// the dashboard "default address" card and the checkout address picker:
///
///   [label chip] [Default badge]
///   Recipient name · 08xx xxxx xxxx
///   Street, Kelurahan, Kecamatan, Kota, Provinsi, Postcode
///
/// Pure presentation — takes strings so both `CustomerAddress` and
/// `CheckoutAddress` can feed it.
class AddressSummary extends StatelessWidget {
  final String? label;
  final bool isDefault;
  final String defaultBadgeText;
  final String recipientName;
  final String? phone;
  final String addressText;
  final String? notes;

  /// Tighter type scale for pickers and dashboard cards.
  final bool compact;

  const AddressSummary({
    super.key,
    required this.recipientName,
    required this.addressText,
    required this.defaultBadgeText,
    this.label,
    this.isDefault = false,
    this.phone,
    this.notes,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasLabel = (label ?? '').trim().isNotEmpty;
    final hasPhone = (phone ?? '').trim().isNotEmpty;
    final hasNotes = (notes ?? '').trim().isNotEmpty;

    final nameStyle = TextStyle(
      fontFamily: 'Roboto',
      fontWeight: FontWeight.w700,
      fontSize: compact ? 14 : 16,
      color: isDark ? AppColors.neutral100 : AppColors.neutral900,
    );
    final bodyStyle = TextStyle(
      fontFamily: 'Roboto',
      fontWeight: FontWeight.w400,
      fontSize: compact ? 13 : 14,
      height: 1.4,
      color: isDark ? AppColors.neutral300 : AppColors.neutral800,
    );
    final mutedStyle = bodyStyle.copyWith(
      color: isDark ? AppColors.neutral400 : AppColors.neutral500,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasLabel || isDefault) ...[
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              if (hasLabel) _Chip(text: label!.trim(), isDark: isDark),
              if (isDefault)
                _Chip(text: defaultBadgeText, isDark: isDark, accent: true),
            ],
          ),
          SizedBox(height: compact ? 6 : 10),
        ],
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: recipientName, style: nameStyle),
              if (hasPhone) ...[
                TextSpan(
                  text: '  ·  ',
                  style: nameStyle.copyWith(
                    fontWeight: FontWeight.w400,
                    color: AppColors.neutral400,
                  ),
                ),
                TextSpan(
                  text: phone!.trim(),
                  style: nameStyle.copyWith(fontWeight: FontWeight.w400),
                ),
              ],
            ],
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        SizedBox(height: compact ? 2 : 4),
        Text(
          addressText,
          style: bodyStyle,
          maxLines: compact ? 2 : 4,
          overflow: TextOverflow.ellipsis,
        ),
        if (hasNotes && !compact) ...[
          const SizedBox(height: 2),
          Text(
            notes!.trim(),
            style: mutedStyle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  final bool isDark;
  final bool accent;

  const _Chip({required this.text, required this.isDark, this.accent = false});

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    final Color border;
    if (accent) {
      bg = AppColors.lime;
      fg = AppColors.ink;
      border = AppColors.lime;
    } else {
      bg = isDark ? AppColors.neutral700 : AppColors.white;
      fg = isDark ? AppColors.neutral200 : AppColors.neutral800;
      border = isDark ? AppColors.neutral600 : AppColors.neutral200;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Roboto',
          fontWeight: FontWeight.w600,
          fontSize: 11,
          color: fg,
        ),
      ),
    );
  }
}
