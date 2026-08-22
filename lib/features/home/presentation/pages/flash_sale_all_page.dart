import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/wishlist/wishlist_cubit.dart';
import '../../../product/presentation/pages/product_detail_page.dart';
import '../../data/models/home_models.dart';
import '../widgets/flash_sale_section.dart';
import '../widgets/product_card_small.dart';

/// "See all" page for the flash sale: the event's promo banner, a centered
/// compact countdown, and the full product list as a 3-column grid.
///
/// Products are curated by the `flashSale` query (not reproducible via a
/// listing filter), so the already-fetched [event] is passed in whole. When
/// the countdown hits zero the page pops — the homepage underneath refetches
/// through its own section.
class FlashSaleAllPage extends StatelessWidget {
  final FlashSaleEvent event;

  const FlashSaleAllPage({super.key, required this.event});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.neutral900 : AppColors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const AppBackButton(),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      event.title.isNotEmpty
                          ? event.title
                          : AppLocalizations.of(context)!.homeFlashSale,
                      style: AppTextStyles.text3(context),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final cardWidth = (constraints.maxWidth - 40 - 24) / 3;
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Event promo banner
                        if (event.banner != null)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: AspectRatio(
                              aspectRatio: 12 / 5,
                              child: CachedNetworkImage(
                                imageUrl: event.banner!,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => Container(
                                  color: isDark
                                      ? AppColors.neutral800
                                      : AppColors.neutral100,
                                ),
                                errorWidget: (context, url, error) =>
                                    Container(
                                  color: isDark
                                      ? AppColors.neutral800
                                      : AppColors.neutral100,
                                  child: const Icon(
                                    Icons.image_outlined,
                                    color: AppColors.neutral400,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 14),

                        // Centered compact countdown
                        Center(
                          child: FlashSaleCountdown(
                            endsAt: event.endsAt,
                            compact: true,
                            separatorColor: isDark
                                ? AppColors.neutral300
                                : AppColors.neutral700,
                            onExpired: () {
                              if (Navigator.of(context).canPop()) {
                                Navigator.of(context).pop();
                              }
                            },
                          ),
                        ),
                        const SizedBox(height: 16),

                        _buildProductGrid(context, cardWidth),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductGrid(BuildContext context, double cardWidth) {
    return Wrap(
      spacing: 12,
      runSpacing: 18,
      children: [
        for (final product in event.products)
          BlocBuilder<WishlistCubit, WishlistCubitState>(
            builder: (context, wishlistState) {
              final pid = product.numericId ??
                  int.tryParse(product.id.split('/').last) ??
                  0;
              return ProductCardSmall(
                key: ValueKey('flash_all_${product.id}'),
                product: product,
                cardWidth: cardWidth,
                onTap: () => _openProductDetail(context, product),
                isWishlisted: pid > 0 && wishlistState.isWishlisted(pid),
                isWishlistProcessing:
                    pid > 0 && wishlistState.isProcessing(pid),
                onWishlistTap: () => context
                    .read<WishlistCubit>()
                    .toggleWishlist(productId: pid),
              );
            },
          ),
      ],
    );
  }

  void _openProductDetail(BuildContext context, HomeProduct product) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProductDetailPage(
          urlKey: product.urlKey,
          productId: product.numericId?.toString() ?? product.id,
          productName: product.name,
          productType: product.type,
        ),
      ),
    );
  }
}
