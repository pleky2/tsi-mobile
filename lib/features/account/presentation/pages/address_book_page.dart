import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/models/account_models.dart';
import '../../data/repository/account_repository.dart';
import '../bloc/address_book_bloc.dart';
import '../helpers/address_book_navigation_helpers.dart';
import '../widgets/address_card.dart';
import 'add_address_page.dart';

/// Address Book Page.
///
///   - Navigation bar: back arrow + "Address Book" title
///   - Scrollable list of [AddressCard]s with pull-to-refresh
///   - Empty / error states
///   - Sticky bottom "Add Address" button
///
/// Each card offers Set as Default (non-default cards only), Edit (opens
/// [AddAddressPage] in edit mode) and Delete (with confirmation).
class AddressBookPage extends StatelessWidget {
  const AddressBookPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.neutral900 : AppColors.white,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildNavBar(context, isDark),
            Expanded(
              child: BlocConsumer<AddressBookBloc, AddressBookState>(
                listenWhen: (prev, curr) =>
                    prev.actionMessage != curr.actionMessage &&
                    curr.actionMessage != null,
                listener: (context, state) {
                  if (state.actionMessage != null &&
                      state.actionMessage!.isNotEmpty) {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(state.actionMessage!),
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 2),
                        ),
                      );
                  }
                },
                builder: (context, state) {
                  if (state.status == AddressBookStatus.initial ||
                      state.status == AddressBookStatus.loading) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary500,
                      ),
                    );
                  }

                  if (state.status == AddressBookStatus.error) {
                    return _buildErrorView(context, state.errorMessage, isDark);
                  }

                  if (state.addresses.isEmpty) {
                    return _buildEmptyView(context, isDark);
                  }

                  return _buildAddressList(context, state, isDark);
                },
              ),
            ),
            _buildBottomButton(context, isDark),
          ],
        ),
      ),
    );
  }

  /// Navigation bar — back arrow + "Address Book" title
  Widget _buildNavBar(BuildContext context, bool isDark) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      color: isDark ? AppColors.neutral900 : AppColors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: l10n.accountGoBack,
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                onTap: () => Navigator.of(context).pop(),
                borderRadius: BorderRadius.circular(10),
                child: Tooltip(
                  message: l10n.accountBack,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                      Icons.arrow_back_ios_new,
                      size: 24,
                      color: isDark
                          ? AppColors.neutral200
                          : AppColors.neutral900,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                l10n.accountAddressBook,
                style: TextStyle(
                  fontFamily: 'Roboto',
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                  color: isDark ? AppColors.neutral200 : AppColors.black,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Scrollable card list with pull-to-refresh and a mutation overlay.
  Widget _buildAddressList(
    BuildContext context,
    AddressBookState state,
    bool isDark,
  ) {
    return Stack(
      children: [
        RefreshIndicator(
          color: AppColors.primary500,
          onRefresh: () {
            final completer = Completer<void>();
            context.read<AddressBookBloc>().add(
              RefreshAddresses(completer: completer),
            );
            return completer.future;
          },
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
            itemCount: state.addresses.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final address = state.addresses[index];
              return AddressCard(
                key: ValueKey(address.id ?? index),
                address: address,
                onSetDefault: address.isDefault
                    ? null
                    : () => _setDefault(context, address),
                onEdit: () => _openForm(context, editingAddress: address),
                onDelete: () => _confirmDelete(context, address),
              );
            },
          ),
        ),
        if (state.isPerformingAction)
          Positioned.fill(
            child: AbsorbPointer(
              child: ColoredBox(
                color: Colors.black12,
                child: const Center(
                  child: CircularProgressIndicator(color: AppColors.primary500),
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _setDefault(BuildContext context, CustomerAddress address) {
    final numericId = address.numericId;
    if (numericId == null || numericId <= 0) return;
    context.read<AddressBookBloc>().add(SetDefaultAddress(address));
  }

  Future<void> _openForm(
    BuildContext context, {
    CustomerAddress? editingAddress,
  }) async {
    final repository = context.read<AccountRepository>();
    final bloc = context.read<AddressBookBloc>();
    final navigator = Navigator.of(context);
    await refreshAddressBookAfterForm(
      openForm: () {
        return navigator.push<bool>(
          MaterialPageRoute(
            builder: (_) => RepositoryProvider.value(
              value: repository,
              child: BlocProvider.value(
                value: bloc,
                child: AddAddressPage(editingAddress: editingAddress),
              ),
            ),
          ),
        );
      },
      onSaved: () => bloc.add(const RefreshAddresses()),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    CustomerAddress address,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final bloc = context.read<AddressBookBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.accountDeleteAddress),
        content: Text(l10n.accountDeleteAddressConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cartCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              l10n.accountDelete,
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
    final numericId = address.numericId;
    if (confirmed == true && numericId != null && numericId > 0) {
      bloc.add(DeleteAddress(addressId: numericId));
    }
  }

  /// Sticky bottom "Add Address" button
  Widget _buildBottomButton(BuildContext context, bool isDark) {
    final l10n = AppLocalizations.of(context)!;

    return BlocSelector<AddressBookBloc, AddressBookState, bool>(
      selector: (state) => state.isPerformingAction,
      builder: (selectorContext, isPerforming) {
        return Container(
          color: isDark ? AppColors.neutral800 : AppColors.neutral50,
          padding: EdgeInsets.fromLTRB(
            16,
            10,
            16,
            10 + MediaQuery.of(selectorContext).padding.bottom,
          ),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: isPerforming ? null : () => _openForm(context),
              icon: const Icon(Icons.add, size: 18),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.lime,
                foregroundColor: AppColors.ink,
                disabledBackgroundColor: AppColors.lime.withAlpha(128),
                disabledForegroundColor: AppColors.ink.withAlpha(140),
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(54),
                ),
                textStyle: const TextStyle(
                  fontFamily: 'Roboto',
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              label: Text(l10n.addressAdd),
            ),
          ),
        );
      },
    );
  }

  /// Error view with retry
  Widget _buildErrorView(
    BuildContext context,
    String? errorMessage,
    bool isDark,
  ) {
    final l10n = AppLocalizations.of(context)!;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: AppColors.neutral400),
            const SizedBox(height: 16),
            Text(
              l10n.accountCouldNotLoadAddresses,
              style: TextStyle(
                fontFamily: 'Roboto',
                fontWeight: FontWeight.w600,
                fontSize: 18,
                color: isDark ? AppColors.neutral200 : AppColors.neutral800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              errorMessage ?? l10n.accountPleaseTryAgain,
              style: TextStyle(
                fontFamily: 'Roboto',
                fontWeight: FontWeight.w400,
                fontSize: 14,
                color: AppColors.neutral500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                context.read<AddressBookBloc>().add(const LoadAddresses());
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.lime,
                foregroundColor: AppColors.ink,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(54),
                ),
              ),
              child: Text(l10n.commonRetry),
            ),
          ],
        ),
      ),
    );
  }

  /// Empty state — scrollable so pull-to-refresh still works
  Widget _buildEmptyView(BuildContext context, bool isDark) {
    final l10n = AppLocalizations.of(context)!;

    return RefreshIndicator(
      color: AppColors.primary500,
      onRefresh: () {
        final completer = Completer<void>();
        context.read<AddressBookBloc>().add(
          RefreshAddresses(completer: completer),
        );
        return completer.future;
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.neutral800
                              : AppColors.success50,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.location_on_outlined,
                          size: 44,
                          color: AppColors.primary500,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        l10n.accountNoAddressesSaved,
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontWeight: FontWeight.w600,
                          fontSize: 18,
                          color: isDark
                              ? AppColors.neutral200
                              : AppColors.neutral800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.accountAddAddressToGetStarted,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontWeight: FontWeight.w400,
                          fontSize: 14,
                          color: AppColors.neutral500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
