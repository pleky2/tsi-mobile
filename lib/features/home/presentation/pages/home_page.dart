import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../../core/wishlist/wishlist_cubit.dart';
import '../../data/models/home_models.dart';
import '../../../product/presentation/pages/product_detail_page.dart';
import '../../../category/presentation/pages/category_products_grid_page.dart';
import '../../../category/data/models/category_model.dart';
import '../../../category/data/repository/category_repository.dart';
import '../../../cart/presentation/bloc/cart_bloc.dart';
import '../../../search/presentation/pages/search_page.dart';
import '../bloc/home_bloc.dart';
import 'flash_sale_all_page.dart';
import '../widgets/category_carousel.dart';
import '../widgets/flash_sale_section.dart';
import '../widgets/home_footer_section.dart';
import '../widgets/image_carousel.dart';
import '../widgets/product_card_large.dart';
import '../widgets/recently_viewed_products_section.dart';
import '../widgets/section_header.dart';
import '../widgets/static_content_widget.dart';

/// The main Home page of the Bagisto Flutter app.
///
/// Layout (matching Figma node 86:930):
///   1. App bar with Bagisto logo, search icon, notification bell
///   2. Scrollable body driven by `themeCustomizations`:
///      • category_carousel → horizontal category circles
///      • image_carousel → auto-scrolling banner
///      • product_carousel → product sections (Featured, Hot Deals, New, etc.)
///   3. "Back to Top" pill button at the bottom
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    // Observe app lifecycle to refresh wishlist on resume
    WidgetsBinding.instance.addObserver(this);
    // Load/refresh wishlist in background when home page is shown
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WishlistCubit>().refreshWishlist();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Refresh wishlist when app comes to foreground
    if (state == AppLifecycleState.resumed) {
      if (mounted) {
        context.read<WishlistCubit>().refreshWishlist();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  /// Navigate to the Search page.
  void _openSearchPage(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const SearchPage()));
  }

  /// Navigate to the Product Detail page for a given [HomeProduct].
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

  /// Open the destination a banner's `link` points at: a category matched by
  /// slug first, falling back to a product detail lookup by urlKey — the same
  /// resolution order the notification deep-link handler uses.
  Future<void> _openBannerLink(
    BuildContext context,
    HomeState state,
    BannerImage banner,
  ) async {
    var slug = banner.link.trim();
    if (slug.isEmpty) return;
    // Links may arrive as a bare slug or a full URL — keep the last segment.
    if (slug.contains('/')) {
      final segments =
          Uri.tryParse(slug)?.pathSegments.where((s) => s.isNotEmpty) ??
          const Iterable<String>.empty();
      if (segments.isNotEmpty) slug = segments.last;
    }

    for (final category in state.categories) {
      if (category.slug == slug) {
        _openCategoryProducts(context, category);
        return;
      }
    }

    // The home list is only the first page of `categories` — resolve the slug
    // against the full flat list before assuming it's a product urlKey.
    final categoryRepository = RepositoryProvider.of<CategoryRepository>(
      context,
    );
    CategoryModel? match;
    try {
      match = await categoryRepository.findCategoryBySlug(slug);
    } catch (_) {
      match = null;
    }
    if (!context.mounted) return;

    final matched = match;
    final matchId = matched?.numericId ?? 0;
    if (matched != null && matchId > 0) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => RepositoryProvider.value(
            value: categoryRepository,
            child: CategoryProductsGridPage(
              categoryId: matchId,
              categoryName: matched.translation?.name ?? banner.title ?? '',
              categorySlug: slug,
            ),
          ),
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            ProductDetailPage(urlKey: slug, productName: banner.title),
      ),
    );
  }

  /// Navigate to Category Products grid for a given [HomeCategory].
  void _openCategoryProducts(BuildContext context, HomeCategory category) {
    final categoryId = category.numericId ?? 0;
    if (categoryId <= 0) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RepositoryProvider.value(
          value: RepositoryProvider.of<CategoryRepository>(context),
          child: CategoryProductsGridPage(
            categoryId: categoryId,
            categoryName: category.name,
            categorySlug: category.slug,
          ),
        ),
      ),
    );
  }

  /// Quick-add a product to cart (for simple products only).
  void _addProductToCart(BuildContext context, HomeProduct product) {
    final l10n = AppLocalizations.of(context)!;
    final productId = int.tryParse(product.id) ?? 0;
    if (productId <= 0) return;

    // For configurable products, navigate to detail page instead
    if (product.type == 'configurable') {
      _openProductDetail(context, product);
      return;
    }

    context.read<CartBloc>().add(AddToCart(productId: productId));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.homeAddedToCartMessage(product.name)),
        backgroundColor: AppColors.successGreen,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        action: SnackBarAction(
          label: l10n.homeViewCart,
          textColor: AppColors.white,
          onPressed: () => AppNavigator.goCart(context),
        ),
      ),
    );
  }

  /// Toggle wishlist for a product (add/remove).
  void _toggleWishlist(BuildContext context, HomeProduct product) async {
    final l10n = AppLocalizations.of(context)!;
    final productId =
        product.numericId ?? int.tryParse(product.id.split('/').last) ?? 0;
    if (productId <= 0) return;

    try {
      final result = await context.read<WishlistCubit>().toggleWishlist(
        productId: productId,
      );
      if (!context.mounted) return;

      if (result == null) {
        // Not authenticated
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.homeLoginToManageWishlist),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result ? l10n.homeAddedToWishlist : l10n.homeRemovedFromWishlist,
          ),
          backgroundColor: AppColors.successGreen,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ErrorMapper.getUserMessage(e, context: 'updating wishlist'),
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  /// Navigate to catalog page showing all products with sort/filter.
  /// [title] is used as the page header (e.g. "Featured Products").
  /// [filters] is the raw filter map from themeCustomization options
  /// (e.g. {"new": 1, "sort": "created_at-desc", "limit": 10}).
  /// We extract the product-level filters (new, featured, category_id, etc.)
  /// and pass them to the catalog page as the initial filter JSON.
  void _openViewAll(
    BuildContext context,
    String title, {
    Map<String, dynamic> filters = const {},
  }) {
    // Build the API filter JSON from themeCustomization filters,
    // excluding UI-only keys like "sort" and "limit".
    // API requires all values to be strings.
    final apiFilter = <String, String>{};
    for (final entry in filters.entries) {
      if (entry.key == 'sort' || entry.key == 'limit') continue;
      if (entry.value != null) {
        apiFilter[entry.key] = entry.value.toString();
      }
    }

    final initialFilter = apiFilter.isNotEmpty ? json.encode(apiFilter) : null;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RepositoryProvider.value(
          value: RepositoryProvider.of<CategoryRepository>(context),
          child: CategoryProductsGridPage(
            categoryId: 0,
            categoryName: title,
            initialFilter: initialFilter,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? AppColors.neutral900 : AppColors.white,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top bar ──
            _buildTopBar(context),

            // ── Scrollable content ──
            Expanded(
              child: BlocBuilder<HomeBloc, HomeState>(
                // Skip rebuilds when state changes to 'refreshing' — the old
                // data is still valid and the RefreshIndicator already shows
                // its own spinner. Rebuild only when data actually changes.
                buildWhen: (previous, current) {
                  if (current.status == HomeStatus.refreshing) return false;
                  return true;
                },
                builder: (context, state) {
                  // Show full-screen loader only on first load (no data yet).
                  if (state.status == HomeStatus.loading &&
                      state.customizations.isEmpty) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary500,
                      ),
                    );
                  }

                  if (state.status == HomeStatus.error &&
                      state.customizations.isEmpty) {
                    return _buildError(context, state);
                  }

                  // Show content for loaded/initial states, or when
                  // data exists even during a background refresh.
                  if (state.customizations.isNotEmpty) {
                    return _buildContent(context, state);
                  }

                  // Fallback: initial state with no data yet.
                  return const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary500,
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

  // ──────────────────────────────────────────────────────────────────────
  // TOP BAR — Logo + Search + Notification
  // ──────────────────────────────────────────────────────────────────────

  Widget _buildTopBar(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: isDark ? AppColors.neutral900 : AppColors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      height: 48,
      child: Row(
        children: [
          // Logo + "bagisto" text inside search-style container
          Expanded(
            child: GestureDetector(
              onTap: () => _openSearchPage(context),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.neutral800 : AppColors.white,
                  border: Border.all(
                    color: isDark ? AppColors.neutral700 : AppColors.neutral200,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Bagisto logo + text
                    Row(
                      children: [
                        Image.asset(
                          'assets/images/tsi_logo_mark.png',
                          height: 22,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'TSI Sports',
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: isDark
                                ? AppColors.neutral100
                                : AppColors.black,
                          ),
                        ),
                      ],
                    ),
                    // Search icon
                    GestureDetector(
                      onTap: () => _openSearchPage(context),
                      child: Icon(
                        Icons.search,
                        size: 24,
                        color: isDark
                            ? AppColors.neutral400
                            : AppColors.neutral800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          // Notification bell
          // Container(
          //   width: 44,
          //   height: 46,
          //   decoration: BoxDecoration(
          //     border: Border.all(color: AppColors.neutral200),
          //     borderRadius: BorderRadius.circular(10),
          //   ),
          //   child: const Icon(
          //     Icons.notifications_outlined,
          //     size: 24,
          //     color: AppColors.neutral800,
          //   ),
          // ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────
  // ERROR STATE
  // ──────────────────────────────────────────────────────────────────────

  Widget _buildError(BuildContext context, HomeState state) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: isDark ? AppColors.neutral500 : AppColors.neutral400,
            ),
            const SizedBox(height: 16),
            Text(l10n.homeFailedToLoad, style: AppTextStyles.text3(context)),
            const SizedBox(height: 8),
            Text(
              state.errorMessage ?? l10n.commonUnknownError,
              style: AppTextStyles.text5(context),
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.read<HomeBloc>().add(const LoadHome()),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.lime,
                foregroundColor: AppColors.ink,
              ),
              child: Text(l10n.commonRetry),
            ),
          ],
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────
  // MAIN CONTENT — Fixed Figma order (node 86:930)
  //
  //  1. Category carousel
  //  2. Banner carousel (first set)
  //  3. "Featured Products" — horizontal large cards
  //  4. 3-image editorial grid
  //  5. "Hot Deals" — 3×2 small card grid
  //  6. Banner carousel (second set / reuse first)
  //  7. "New Products" — 2×2 large card grid
  //  8. 2-image editorial row
  //  9. "Recently Viewed Products" — horizontal large cards
  // 10. "Back to Top" pill button
  // ──────────────────────────────────────────────────────────────────────

  Widget _buildContent(BuildContext context, HomeState state) {
    final l10n = AppLocalizations.of(context)!;
    // ── Build sections dynamically based on sortOrder from API ──
    // The API returns sections in sortOrder, so we render them in that order
    final List<Widget> sections = [];

    // Fixed section order (product requirement): 1 hero banner slider,
    // 2 categories, 3 flash sale, then the admin-driven product carousels
    // (New Arrivals, Best Sellers, …) in their sortOrder, any static
    // content, recently viewed, and the footer closing the page.

    // 1. Hero banner slider(s)
    for (final tc in state.customizations.where(
      (tc) => tc.type == 'image_carousel',
    )) {
      final imagesRaw = tc.options['images'] as List? ?? [];
      final bannerImages = imagesRaw
          .map(
            (e) => BannerImage.fromJson(
              e is Map<String, dynamic> ? e : <String, dynamic>{},
            ),
          )
          .where((b) => b.imageUrl.isNotEmpty)
          .toList();
      if (bannerImages.isNotEmpty) {
        sections.add(
          ImageCarousel(
            images: bannerImages,
            onBannerTap: (banner) => _openBannerLink(context, state, banner),
          ),
        );
      }
    }

    // 2. Category carousel
    if (state.categories.isNotEmpty) {
      sections.add(
        CategoryCarousel(
          categories: state.categories,
          onCategoryTap: (category) => _openCategoryProducts(context, category),
        ),
      );
    }

    // 3. Flash sale — hidden entirely when no event is active
    final flashSale = state.flashSale;
    if (flashSale != null && flashSale.isActive) {
      sections.add(_buildFlashSaleSection(context, flashSale));
    }

    // 4–5. Product carousels (New Arrivals, Best Sellers, …) in sortOrder
    for (final tc in state.customizations.where(
      (tc) => tc.type == 'product_carousel',
    )) {
      final products = state.productSections[tc.id] ?? [];
      if (products.isNotEmpty) {
        final filters = tc.options['filters'] as Map<String, dynamic>? ?? {};
        final title = tc.name.isNotEmpty ? tc.name : l10n.homeDefaultProducts;
        sections.add(
          _buildHorizontalProductSection(
            title: title,
            products: products,
            filters: filters,
          ),
        );
      }
    }

    // Backend-driven static content, if any
    for (final tc in state.customizations.where(
      (tc) => tc.type == 'static_content',
    )) {
      final htmlRaw = tc.options['html'] as String? ?? '';
      final cssRaw = tc.options['css'] as String?;
      if (htmlRaw.isNotEmpty) {
        sections.add(
          StaticContentWidget(
            html: htmlRaw,
            css: cssRaw,
            baseUrl: Uri.parse(bagistoEndpoint).origin,
            onViewAllPressed: () => _openViewAll(context, tc.name),
          ),
        );
      }
    }

    sections.add(
      RecentlyViewedProductsSection(
        onProductTap: (product) => _openProductDetail(context, product),
      ),
    );

    sections.add(_buildBackToTopButton());

    // 6. Footer — payments, shipping, store branches
    sections.add(const HomeFooterSection());

    return RefreshIndicator(
      color: AppColors.primary500,
      onRefresh: () async {
        final bloc = context.read<HomeBloc>();

        // Subscribe BEFORE dispatching to avoid missing the loaded emission
        final future = bloc.stream
            .firstWhere(
              (s) =>
                  s.status == HomeStatus.loaded || s.status == HomeStatus.error,
            )
            .timeout(
              const Duration(seconds: 15),
              onTimeout: () => bloc.state, // fallback to current state
            );

        bloc.add(const RefreshHome());
        await future;
      },
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 12, bottom: 24),
        itemCount: sections.length,
        separatorBuilder: (context, index) => const SizedBox(height: 32),
        itemBuilder: (context, index) => sections[index],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────
  // SECTION BUILDERS
  // ──────────────────────────────────────────────────────────────────────

  /// Flash sale band: dark strip + countdown + the same large product cards
  /// the other carousels use.
  Widget _buildFlashSaleSection(BuildContext context, FlashSaleEvent event) {
    return FlashSaleSection(
      event: event,
      onExpired: () => context.read<HomeBloc>().add(const RefreshFlashSale()),
      onSeeAll: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => FlashSaleAllPage(event: event))),
      itemBuilder: (context, product, cardWidth) {
        return BlocBuilder<WishlistCubit, WishlistCubitState>(
          builder: (context, wishlistState) {
            final pid =
                product.numericId ??
                int.tryParse(product.id.split('/').last) ??
                0;
            return ProductCardLarge(
              key: ValueKey('flash_${product.id}'),
              product: product,
              cardWidth: cardWidth,
              onTap: () => _openProductDetail(context, product),
              onAddToCart: () => _addProductToCart(context, product),
              isWishlisted: pid > 0 && wishlistState.isWishlisted(pid),
              isWishlistProcessing: pid > 0 && wishlistState.isProcessing(pid),
              onWishlistTap: () => _toggleWishlist(context, product),
            );
          },
        );
      },
    );
  }

  /// Horizontal scrolling product section (Featured Products, Recently Viewed).
  Widget _buildHorizontalProductSection({
    required String title,
    required List<HomeProduct> products,
    Map<String, dynamic> filters = const {},
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: title,
          onSeeAll: () => _openViewAll(context, title, filters: filters),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final screenWidth = constraints.maxWidth > 0
                ? constraints.maxWidth
                : MediaQuery.of(context).size.width;
            // Figma: 20px padding each side, 12px gap, 2 visible cards + peek
            // Card width = (screenWidth - 40 - 12) / 2
            final cardWidth = (screenWidth - 40 - 12) / 2;
            // Add a little extra space for price/rating rendering on smaller iOS devices.
            final listHeight = cardWidth + 96;
            return SizedBox(
              height: listHeight,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: products.length,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final product = products[index];
                  return BlocBuilder<WishlistCubit, WishlistCubitState>(
                    builder: (context, wishlistState) {
                      final pid =
                          product.numericId ??
                          int.tryParse(product.id.split('/').last) ??
                          0;
                      return ProductCardLarge(
                        key: ValueKey('prod_large_${product.id}'),
                        product: product,
                        cardWidth: cardWidth,
                        onTap: () => _openProductDetail(context, product),
                        onAddToCart: () => _addProductToCart(context, product),
                        isWishlisted:
                            pid > 0 && wishlistState.isWishlisted(pid),
                        isWishlistProcessing:
                            pid > 0 && wishlistState.isProcessing(pid),
                        onWishlistTap: () => _toggleWishlist(context, product),
                      );
                    },
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  /// "Back to Top" pill button.
  Widget _buildBackToTopButton() {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: GestureDetector(
        onTap: _scrollToTop,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isDark ? AppColors.neutral700 : AppColors.neutral200,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            l10n.homeBackToTop,
            style: TextStyle(
              fontFamily: 'Roboto',
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: isDark ? AppColors.neutral200 : AppColors.neutral800,
            ),
          ),
        ),
      ),
    );
  }
}
