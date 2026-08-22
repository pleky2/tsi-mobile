import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../account/presentation/widgets/address_summary.dart';
import '../../data/models/checkout_model.dart';

/// Bottom sheet listing the customer's saved addresses at checkout.
///
/// Radio-style list of compact address cards (label chip, recipient · phone,
/// formatted address) with the selected one outlined, an optional per-card
/// "edit" action, and a sticky "add new address" button. Selection and
/// billing/shipping bookkeeping stay with the caller.
class CheckoutAddressSelectionSheet extends StatelessWidget {
  final String title;
  final String addButtonLabel;
  final List<CheckoutAddress> addresses;
  final String? selectedAddressId;
  final ScrollController? scrollController;
  final ValueChanged<CheckoutAddress> onAddressSelected;
  final VoidCallback onAddNewAddress;
  final ValueChanged<CheckoutAddress>? onEditAddress;
  final String Function(String phone) phoneLabelBuilder;

  /// Badge text for the customer's default address ("Default"/"Utama").
  final String defaultBadgeText;

  const CheckoutAddressSelectionSheet({
    super.key,
    required this.title,
    required this.addButtonLabel,
    required this.addresses,
    required this.onAddressSelected,
    required this.onAddNewAddress,
    required this.phoneLabelBuilder,
    this.onEditAddress,
    this.selectedAddressId,
    this.scrollController,
    this.defaultBadgeText = 'Default',
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.neutral700 : AppColors.neutral300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Text(
            title,
            style: TextStyle(
              fontFamily: 'Roboto',
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: isDark ? AppColors.neutral100 : AppColors.neutral900,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              controller: scrollController,
              itemCount: addresses.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final address = addresses[index];
                final isSelected = selectedAddressId == address.id;
                return _AddressOption(
                  address: address,
                  isSelected: isSelected,
                  isDark: isDark,
                  defaultBadgeText: defaultBadgeText,
                  onTap: () => onAddressSelected(address),
                  onEdit: onEditAddress == null
                      ? null
                      : () => onEditAddress!(address),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          SafeArea(
            top: false,
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onAddNewAddress,
                icon: const Icon(Icons.add, size: 18),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.lime,
                  foregroundColor: AppColors.ink,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(54),
                  ),
                  textStyle: const TextStyle(
                    fontFamily: 'Roboto',
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                label: Text(addButtonLabel),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddressOption extends StatelessWidget {
  final CheckoutAddress address;
  final bool isSelected;
  final bool isDark;
  final String defaultBadgeText;
  final VoidCallback onTap;
  final VoidCallback? onEdit;

  const _AddressOption({
    required this.address,
    required this.isSelected,
    required this.isDark,
    required this.defaultBadgeText,
    required this.onTap,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = isSelected
        ? AppColors.primary500
        : (isDark ? AppColors.neutral700 : AppColors.neutral200);

    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.primary500.withValues(alpha: 0.06)
                  : (isDark ? AppColors.neutral800 : AppColors.neutral50),
              border: Border.all(
                color: borderColor,
                width: isSelected ? 1.5 : 1,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    isSelected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    size: 20,
                    color: isSelected
                        ? AppColors.primary500
                        : (isDark
                              ? AppColors.neutral500
                              : AppColors.neutral400),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AddressSummary(
                    compact: true,
                    label: address.label,
                    isDefault: address.defaultAddress,
                    defaultBadgeText: defaultBadgeText,
                    recipientName: address.displayName,
                    phone: address.phone,
                    addressText: address.fullAddress,
                  ),
                ),
                if (onEdit != null)
                  IconButton(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    color: AppColors.primary500,
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Edit',
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
