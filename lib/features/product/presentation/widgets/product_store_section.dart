import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../category/data/models/inventory_source_model.dart';
import '../bloc/product_detail_bloc.dart';

/// "Choose Store" section on the product detail page.
///
/// Physical products must ship from a store the customer consciously picks:
/// no default selection, all stores listed in a capped scrollable card,
/// availability badge per store following the selected variant. Hidden for
/// virtual, downloadable and booking products, and when the backend has no
/// stores configured.
class ProductStoreSection extends StatelessWidget {
  const ProductStoreSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocBuilder<ProductDetailBloc, ProductDetailState>(
      builder: (context, state) {
        if (!state.requiresStoreSelection) return const SizedBox.shrink();

        final hasContent = state.isInventorySourcesLoading ||
            state.inventorySourcesError != null ||
            state.inventorySources.isNotEmpty;
        if (!hasContent) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.neutral800 : AppColors.neutral50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? AppColors.neutral700 : AppColors.neutral200,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.productChooseStore,
                  style: TextStyle(
                    fontFamily: 'Roboto',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.neutral100 : AppColors.neutral900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.productChooseStoreDescription,
                  style: TextStyle(
                    fontFamily: 'Roboto',
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: isDark ? AppColors.neutral300 : AppColors.neutral600,
                  ),
                ),
                if (state.storeSelectionNotice != StoreSelectionNotice.none) ...[
                  const SizedBox(height: 8),
                  Text(
                    state.storeSelectionNotice == StoreSelectionNotice.required
                        ? l10n.productChooseStoreFirst
                        : l10n.productStoreReselect,
                    style: const TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.red,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                _buildBody(context, state, l10n, isDark),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    ProductDetailState state,
    AppLocalizations l10n,
    bool isDark,
  ) {
    if (state.isInventorySourcesLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primary500,
            ),
          ),
        ),
      );
    }

    if (state.inventorySourcesError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.productStoresFailedToLoad,
            style: TextStyle(
              fontFamily: 'Roboto',
              fontSize: 14,
              color: isDark ? AppColors.neutral300 : AppColors.neutral600,
            ),
          ),
          TextButton(
            onPressed: () => context
                .read<ProductDetailBloc>()
                .add(const LoadInventorySources()),
            child: Text(
              l10n.commonRetry,
              style: const TextStyle(
                fontFamily: 'Roboto',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.primary500,
              ),
            ),
          ),
        ],
      );
    }

    // All stores, scrollable inside a capped card.
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 280),
      child: ListView.separated(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        itemCount: state.inventorySources.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) => _buildStoreRow(
          context,
          state,
          state.inventorySources[index],
          l10n,
          isDark,
        ),
      ),
    );
  }

  Widget _buildStoreRow(
    BuildContext context,
    ProductDetailState state,
    InventorySourceModel source,
    AppLocalizations l10n,
    bool isDark,
  ) {
    final isAvailable =
        source.isAvailableForProduct(state.availabilityProductId);
    final isSelected = state.selectedInventorySourceId == source.id;

    return Opacity(
      opacity: isAvailable ? 1.0 : 0.55,
      child: GestureDetector(
        onTap: isAvailable
            ? () => context
                .read<ProductDetailBloc>()
                .add(SelectInventorySource(source.id))
            : null,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isDark ? AppColors.neutral900 : AppColors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected
                  ? AppColors.primary500
                  : (isDark ? AppColors.neutral700 : AppColors.neutral200),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(
                  isSelected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  size: 18,
                  color: isSelected
                      ? AppColors.primary500
                      : (isDark ? AppColors.neutral500 : AppColors.neutral400),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      source.name,
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppColors.neutral100
                            : AppColors.neutral900,
                      ),
                    ),
                    if (source.addressLine.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        source.addressLine,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: isDark
                              ? AppColors.neutral400
                              : AppColors.neutral500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isAvailable
                      ? AppColors.successGreen
                      : (isDark ? AppColors.neutral700 : AppColors.neutral200),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isAvailable
                      ? l10n.productStoreAvailable
                      : l10n.productStoreUnavailable,
                  style: TextStyle(
                    fontFamily: 'Roboto',
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: isAvailable
                        ? AppColors.white
                        : (isDark
                            ? AppColors.neutral300
                            : AppColors.neutral600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
