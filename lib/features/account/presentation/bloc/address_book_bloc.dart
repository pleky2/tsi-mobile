import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/error/error_mapper.dart';
import '../../data/models/account_models.dart';
import '../../data/repository/account_repository.dart';

// ─── EVENTS ───

abstract class AddressBookEvent extends Equatable {
  const AddressBookEvent();

  @override
  List<Object?> get props => [];
}

/// Load all customer addresses (shows full-screen loading)
class LoadAddresses extends AddressBookEvent {
  const LoadAddresses();
}

/// Refresh addresses (pull-to-refresh — caller awaits completer)
class RefreshAddresses extends AddressBookEvent {
  final Completer<void>? completer;

  const RefreshAddresses({this.completer});

  @override
  List<Object?> get props => []; // completer is not part of equality
}

/// Make [address] the default ("alamat utama"). The API wants the full
/// address re-sent, so the whole object travels with the event.
class SetDefaultAddress extends AddressBookEvent {
  final CustomerAddress address;

  const SetDefaultAddress(this.address);

  @override
  List<Object?> get props => [address.numericId, address.id];
}

/// Delete an address
class DeleteAddress extends AddressBookEvent {
  final int addressId;

  const DeleteAddress({required this.addressId});

  @override
  List<Object?> get props => [addressId];
}

/// Create a new address from the form input
class CreateAddress extends AddressBookEvent {
  final CustomerAddressInput input;

  const CreateAddress(this.input);

  @override
  List<Object?> get props => [input];
}

/// Update an existing address from the form input
class UpdateAddress extends AddressBookEvent {
  final int addressId;
  final CustomerAddressInput input;

  const UpdateAddress({required this.addressId, required this.input});

  @override
  List<Object?> get props => [addressId, input];
}

// ─── STATES ───

enum AddressBookStatus { initial, loading, loaded, error }

class AddressBookState extends Equatable {
  final AddressBookStatus status;
  final List<CustomerAddress> addresses;
  final String? errorMessage;
  final String? actionMessage; // Success message for set-default/delete
  final bool isPerformingAction; // Loading indicator for mutations
  final bool addressCreated; // Flag: newly created address — pop form page
  final bool addressUpdated; // Flag: address was updated — pop form page

  const AddressBookState({
    this.status = AddressBookStatus.initial,
    this.addresses = const [],
    this.errorMessage,
    this.actionMessage,
    this.isPerformingAction = false,
    this.addressCreated = false,
    this.addressUpdated = false,
  });

  AddressBookState copyWith({
    AddressBookStatus? status,
    List<CustomerAddress>? addresses,
    String? errorMessage,
    String? actionMessage,
    bool? isPerformingAction,
    bool? addressCreated,
    bool? addressUpdated,
  }) {
    return AddressBookState(
      status: status ?? this.status,
      addresses: addresses ?? this.addresses,
      errorMessage: errorMessage,
      actionMessage: actionMessage,
      isPerformingAction: isPerformingAction ?? this.isPerformingAction,
      addressCreated: addressCreated ?? false,
      addressUpdated: addressUpdated ?? false,
    );
  }

  @override
  List<Object?> get props => [
    status,
    addresses,
    errorMessage,
    actionMessage,
    isPerformingAction,
    addressCreated,
    addressUpdated,
  ];
}

// ─── BLOC ───

class AddressBookBloc extends Bloc<AddressBookEvent, AddressBookState> {
  final AccountRepository repository;

  AddressBookBloc({required this.repository})
    : super(const AddressBookState()) {
    on<LoadAddresses>(_onLoad);
    on<RefreshAddresses>(_onRefresh);
    on<SetDefaultAddress>(_onSetDefault);
    on<DeleteAddress>(_onDelete);
    on<CreateAddress>(_onCreate);
    on<UpdateAddress>(_onUpdate);
  }

  Future<void> _onLoad(
    LoadAddresses event,
    Emitter<AddressBookState> emit,
  ) async {
    emit(state.copyWith(status: AddressBookStatus.loading));
    await _fetchAddresses(emit);
  }

  Future<void> _onRefresh(
    RefreshAddresses event,
    Emitter<AddressBookState> emit,
  ) async {
    try {
      await _fetchAddresses(emit);
    } finally {
      // Complete the completer so RefreshIndicator stops spinning
      event.completer?.complete();
    }
  }

  Future<void> _fetchAddresses(Emitter<AddressBookState> emit) async {
    try {
      final addresses = await repository.getCustomerAddresses(first: 100);

      emit(
        state.copyWith(
          status: AddressBookStatus.loaded,
          addresses: addresses,
          errorMessage: null,
        ),
      );

      debugPrint('✅ AddressBook loaded — ${addresses.length} addresses');
    } catch (e) {
      debugPrint('❌ AddressBook load error: $e');
      emit(
        state.copyWith(
          status: AddressBookStatus.error,
          errorMessage: ErrorMapper.getUserMessage(e),
        ),
      );
    }
  }

  Future<void> _onSetDefault(
    SetDefaultAddress event,
    Emitter<AddressBookState> emit,
  ) async {
    // Guard: ignore if another mutation is already in progress
    if (state.isPerformingAction) return;

    emit(state.copyWith(isPerformingAction: true, actionMessage: null));

    try {
      await repository.setDefaultAddress(event.address);

      final refreshedAddresses = await repository.getCustomerAddresses(
        first: 100,
      );

      emit(
        state.copyWith(
          addresses: refreshedAddresses,
          isPerformingAction: false,
          actionMessage: 'Address set as default',
        ),
      );

      debugPrint('✅ Set default address: ${event.address.numericId}');
    } catch (e) {
      debugPrint('❌ Set default error: $e');
      emit(
        state.copyWith(
          isPerformingAction: false,
          actionMessage: ErrorMapper.getUserMessage(
            e,
            context: 'updating address',
          ),
        ),
      );
    }
  }

  Future<void> _onDelete(
    DeleteAddress event,
    Emitter<AddressBookState> emit,
  ) async {
    // Guard: ignore if another mutation is already in progress
    if (state.isPerformingAction) return;

    emit(state.copyWith(isPerformingAction: true, actionMessage: null));

    try {
      await repository.deleteAddress(addressId: event.addressId);

      // Remove from local list
      final updatedAddresses = state.addresses
          .where((a) => a.numericId != event.addressId)
          .toList();

      emit(
        state.copyWith(
          addresses: updatedAddresses,
          isPerformingAction: false,
          actionMessage: 'Address deleted',
        ),
      );

      debugPrint('✅ Deleted address: ${event.addressId}');
    } catch (e) {
      debugPrint('❌ Delete address error: $e');
      emit(
        state.copyWith(
          isPerformingAction: false,
          actionMessage: ErrorMapper.getUserMessage(
            e,
            context: 'deleting address',
          ),
        ),
      );
    }
  }

  Future<void> _onCreate(
    CreateAddress event,
    Emitter<AddressBookState> emit,
  ) async {
    // Guard: ignore if another mutation is already in progress
    if (state.isPerformingAction) return;

    emit(state.copyWith(isPerformingAction: true, actionMessage: null));

    try {
      final newAddress = await repository.createAddress(event.input);

      // A new default demotes the others locally too, so the list is right
      // even before the refresh the page triggers on return.
      final updatedAddresses = [
        for (final existing in state.addresses)
          newAddress.isDefault ? existing.copyWith(isDefault: false) : existing,
        newAddress,
      ];

      emit(
        state.copyWith(
          addresses: updatedAddresses,
          isPerformingAction: false,
          actionMessage: 'Address added successfully',
          addressCreated: true,
        ),
      );

      debugPrint('✅ Created address: ${newAddress.id}');
    } catch (e) {
      debugPrint('❌ Create address error: $e');
      emit(
        state.copyWith(
          isPerformingAction: false,
          actionMessage: ErrorMapper.getUserMessage(
            e,
            context: 'adding address',
          ),
        ),
      );
    }
  }

  Future<void> _onUpdate(
    UpdateAddress event,
    Emitter<AddressBookState> emit,
  ) async {
    // Guard: ignore if another mutation is already in progress
    if (state.isPerformingAction) return;

    emit(state.copyWith(isPerformingAction: true, actionMessage: null));

    try {
      final updatedAddress = await repository.updateAddress(
        addressId: event.addressId,
        input: event.input,
      );

      // Replace the old address in the local list
      final updatedAddresses = state.addresses.map((addr) {
        if (addr.numericId == event.addressId || addr.id == updatedAddress.id) {
          return updatedAddress;
        }
        return updatedAddress.isDefault
            ? addr.copyWith(isDefault: false)
            : addr;
      }).toList();

      emit(
        state.copyWith(
          addresses: updatedAddresses,
          isPerformingAction: false,
          actionMessage: 'Address updated successfully',
          addressUpdated: true,
        ),
      );

      debugPrint('✅ Updated address: ${updatedAddress.id}');
    } catch (e) {
      debugPrint('❌ Update address error: $e');
      emit(
        state.copyWith(
          isPerformingAction: false,
          actionMessage: ErrorMapper.getUserMessage(
            e,
            context: 'updating address',
          ),
        ),
      );
    }
  }
}
