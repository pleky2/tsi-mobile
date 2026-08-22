import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/models/account_models.dart';
import '../helpers/account_dashboard_helpers.dart';
import 'address_summary.dart';
import 'section_header.dart';

/// Dashboard "default address" section: the resolved default address as a
/// compact card, with the section header's "view all" opening the address
/// book. Shows a tappable empty state when the customer has no address yet.
class DefaultAddressesSection extends StatelessWidget {
  final List<CustomerAddress> addresses;
  final VoidCallback? onViewAll;

  const DefaultAddressesSection({
    super.key,
    required this.addresses,
    this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final defaultAddress = resolveDashboardDefaultAddress(addresses);

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SectionHeader(
              title: l10n.accountDefaultAddresses,
              onViewAll: addresses.isNotEmpty ? onViewAll : null,
            ),
          ),
          const SizedBox(height: 2),
          if (defaultAddress == null)
            _buildEmptyState(context)
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildAddressCard(context, address: defaultAddress),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onViewAll,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? AppColors.neutral800 : AppColors.neutral50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? AppColors.neutral700 : AppColors.neutral200,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.add_location_alt_outlined,
                  color: AppColors.primary500,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.accountNoAddressesSaved,
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: isDark
                              ? AppColors.neutral200
                              : AppColors.neutral900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.accountAddAddressToGetStarted,
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 13,
                          color: isDark
                              ? AppColors.neutral400
                              : AppColors.neutral500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onViewAll != null)
                  Icon(
                    Icons.chevron_right,
                    color: isDark ? AppColors.neutral500 : AppColors.neutral400,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAddressCard(
    BuildContext context, {
    required CustomerAddress address,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.neutral800 : AppColors.neutral50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: address.isDefault
              ? AppColors.lime
              : (isDark ? AppColors.neutral700 : AppColors.neutral200),
          width: address.isDefault ? 1.5 : 1,
        ),
      ),
      child: AddressSummary(
        compact: true,
        label: address.label,
        isDefault: address.isDefault,
        defaultBadgeText: l10n.accountDefault,
        recipientName: address.recipientName,
        phone: address.phone,
        addressText: address.formattedAddress,
      ),
    );
  }
}
