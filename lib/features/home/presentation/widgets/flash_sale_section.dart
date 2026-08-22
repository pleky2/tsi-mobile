import 'dart:async';

import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/models/home_models.dart';

/// "Flash Sale" band on the homepage: dark strip in the logo's black-and-lime
/// pairing, a boxed HH : MM : SS countdown, and the event's products as a
/// horizontal carousel of light cards.
///
/// The section owns only presentation — [itemBuilder] supplies the same
/// product card the other homepage carousels use, and [onExpired] fires once
/// when the countdown reaches zero so the caller can refetch the event.
class FlashSaleSection extends StatelessWidget {
  final FlashSaleEvent event;
  final VoidCallback? onSeeAll;
  final VoidCallback onExpired;
  final Widget Function(BuildContext context, HomeProduct product, double cardWidth)
      itemBuilder;

  const FlashSaleSection({
    super.key,
    required this.event,
    required this.onExpired,
    required this.itemBuilder,
    this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // On the near-black dark-mode scaffold the ink band would vanish; step it
    // up one neutral instead.
    final bandColor = isDark ? AppColors.neutral800 : AppColors.ink;
    final cardBackground = isDark ? AppColors.neutral900 : AppColors.white;

    return Container(
      width: double.infinity,
      color: bandColor,
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Single header row: title on the left, compact countdown + chevron
          // on the right.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GestureDetector(
              onTap: onSeeAll,
              behavior: HitTestBehavior.opaque,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      event.title.isNotEmpty
                          ? event.title
                          : AppLocalizations.of(context)!.homeFlashSale,
                      style: const TextStyle(
                        fontFamily: 'Roboto',
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                        color: AppColors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 12),
                  FlashSaleCountdown(
                    endsAt: event.endsAt,
                    onExpired: onExpired,
                    compact: true,
                  ),
                  if (onSeeAll != null)
                    const Padding(
                      padding: EdgeInsets.only(left: 10),
                      child: Icon(
                        Icons.arrow_forward_ios,
                        size: 14,
                        color: AppColors.white,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final screenWidth = constraints.maxWidth > 0
                  ? constraints.maxWidth
                  : MediaQuery.of(context).size.width;
              // Same 2-cards-plus-peek metrics as the other home carousels,
              // plus the light wrapper's padding.
              final cardWidth = (screenWidth - 40 - 12) / 2;
              final listHeight = cardWidth + 96 + 16;
              return SizedBox(
                height: listHeight,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: event.products.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 12),
                  itemBuilder: (context, index) => Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: cardBackground,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: itemBuilder(
                      context,
                      event.products[index],
                      cardWidth,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Boxed `HH : MM : SS` countdown, lime digits-on-boxes like the reference
/// design. Ticks once a second; fires [onExpired] exactly once at zero.
///
/// [compact] shrinks the boxes to header-row size; [separatorColor] colors
/// the colons (default white, for dark bands).
class FlashSaleCountdown extends StatefulWidget {
  final DateTime? endsAt;
  final VoidCallback onExpired;
  final bool compact;
  final Color separatorColor;

  const FlashSaleCountdown({
    super.key,
    required this.endsAt,
    required this.onExpired,
    this.compact = false,
    this.separatorColor = AppColors.white,
  });

  @override
  State<FlashSaleCountdown> createState() => _FlashSaleCountdownState();
}

class _FlashSaleCountdownState extends State<FlashSaleCountdown> {
  Timer? _timer;
  Duration _remaining = Duration.zero;
  bool _expiredFired = false;

  @override
  void initState() {
    super.initState();
    _sync();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _sync());
  }

  @override
  void didUpdateWidget(FlashSaleCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.endsAt != widget.endsAt) {
      _expiredFired = false;
      _sync();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _sync() {
    final endsAt = widget.endsAt;
    final remaining = endsAt == null
        ? Duration.zero
        : endsAt.difference(DateTime.now());

    if (remaining <= Duration.zero) {
      if (!_expiredFired) {
        _expiredFired = true;
        widget.onExpired();
      }
      if (mounted) setState(() => _remaining = Duration.zero);
      return;
    }
    if (mounted) setState(() => _remaining = remaining);
  }

  @override
  Widget build(BuildContext context) {
    final hours = _remaining.inHours;
    final minutes = _remaining.inMinutes.remainder(60);
    final seconds = _remaining.inSeconds.remainder(60);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _box(hours),
        _colon(),
        _box(minutes),
        _colon(),
        _box(seconds),
      ],
    );
  }

  Widget _box(int value) {
    final compact = widget.compact;
    return Container(
      constraints: BoxConstraints(minWidth: compact ? 26 : 34),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 5 : 7,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: AppColors.lime,
        borderRadius: BorderRadius.circular(compact ? 4 : 6),
      ),
      alignment: Alignment.center,
      child: Text(
        value.toString().padLeft(2, '0'),
        style: TextStyle(
          fontFamily: 'Roboto',
          fontSize: compact ? 12 : 14,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
    );
  }

  Widget _colon() => Padding(
        padding: EdgeInsets.symmetric(horizontal: widget.compact ? 3 : 5),
        child: Text(
          ':',
          style: TextStyle(
            fontFamily: 'Roboto',
            fontSize: widget.compact ? 12 : 14,
            fontWeight: FontWeight.w700,
            color: widget.separatorColor,
          ),
        ),
      );
}
