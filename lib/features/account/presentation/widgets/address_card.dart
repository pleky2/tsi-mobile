import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/account_models.dart';
import '../../../../l10n/app_localizations.dart';
import 'address_summary.dart';

/// Address book card.
///
/// Label chip + default badge, recipient · phone, the formatted address, and
/// a row of text actions: Set as Default (hidden on the default address),
/// Edit, Delete. Pass `null` for an action to hide it.
class AddressCard extends StatelessWidget {
  final CustomerAddress address;
  final VoidCallback? onSetDefault;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const AddressCard({
    super.key,
    required this.address,
    this.onSetDefault,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final showActions =
        (!address.isDefault && onSetDefault != null) ||
        onEdit != null ||
        onDelete != null;

    return Semantics(
      label:
          'Address for ${address.recipientName}'
          '${address.isDefault ? ', ${l10n.accountDefault}' : ''}',
      container: true,
      child: Container(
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AddressSummary(
              label: address.label,
              isDefault: address.isDefault,
              defaultBadgeText: l10n.accountDefault,
              recipientName: address.recipientName,
              phone: address.phone,
              addressText: address.formattedAddress,
            ),
            if (showActions) ...[
              const SizedBox(height: 12),
              Divider(
                height: 1,
                color: isDark ? AppColors.neutral700 : AppColors.neutral200,
              ),
              const SizedBox(height: 4),
              _buildActionsRow(l10n),
            ],
          ],
        ),
      ),
    );
  }

  /// Action buttons: Set as Default | Edit | Delete
  Widget _buildActionsRow(AppLocalizations l10n) {
    return Wrap(
      spacing: 20,
      runSpacing: 4,
      children: [
        if (!address.isDefault && onSetDefault != null)
          _ActionButton(
            label: l10n.accountSetAsDefault,
            icon: Icons.check_circle_outline,
            onTap: onSetDefault!,
          ),
        if (onEdit != null)
          _ActionButton(
            label: l10n.commonEdit,
            icon: Icons.edit_outlined,
            onTap: onEdit!,
          ),
        if (onDelete != null)
          _ActionButton(
            label: l10n.accountDelete,
            icon: Icons.delete_outline,
            onTap: onDelete!,
            isDestructive: true,
          ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool isDestructive;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? Colors.red.shade600 : AppColors.primary500;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          splashColor: color.withAlpha(30),
          highlightColor: color.withAlpha(15),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Roboto',
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
