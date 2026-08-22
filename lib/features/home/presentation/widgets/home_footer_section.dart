import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';

/// Homepage footer band: available payments, shipping options, and store
/// branches, closed by a copyright line. Dark ink band with lime headings,
/// matching the TSI brand pairing.
///
/// The entries are static storefront chrome for now, kept consistent with
/// what the mock checkout and inventory-source fixtures actually offer;
/// replace them with store-config data once the backend exposes it.
class HomeFooterSection extends StatelessWidget {
  const HomeFooterSection({super.key});

  static const List<String> _payments = [
    'Cash On Delivery',
    'Bank Transfer',
    'Card / Money Transfer',
  ];

  static const List<String> _shipping = [
    'Flat Rate',
    'Express Delivery',
    'Store Pickup',
  ];

  static const List<String> _branches = [
    'Jakarta Flagship Store — Jakarta',
    'Bekasi Store — Bekasi',
    'Bandung Store — Bandung',
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      color: isDark ? AppColors.neutral800 : AppColors.ink,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _group(l10n.footerPayments, _payments, asChips: true),
          const SizedBox(height: 20),
          _group(l10n.footerShipping, _shipping, asChips: true),
          const SizedBox(height: 20),
          _group(l10n.footerStores, _branches),
          const SizedBox(height: 24),
          Center(
            child: Text(
              '© 2026 TSI Sports Indonesia',
              style: TextStyle(
                fontFamily: 'Roboto',
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: isDark ? AppColors.neutral500 : AppColors.neutral400,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _group(String title, List<String> entries, {bool asChips = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'Roboto',
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.lime,
          ),
        ),
        const SizedBox(height: 10),
        if (asChips)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in entries)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.neutral600),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    entry,
                    style: const TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.neutral200,
                    ),
                  ),
                ),
            ],
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final entry in entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(
                          Icons.storefront_outlined,
                          size: 14,
                          color: AppColors.neutral400,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          entry,
                          style: const TextStyle(
                            fontFamily: 'Roboto',
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            color: AppColors.neutral200,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
