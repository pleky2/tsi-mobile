import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/selection_sheet.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/models/account_models.dart';
import '../../data/repository/account_repository.dart';
import '../bloc/address_book_bloc.dart';
import '../utils/indonesian_phone.dart';
import '../widgets/address_form_field.dart';

/// Add / Edit Address Page — Indonesian address form.
///
///   - Nav bar: back arrow + "Add New Address" / "Edit Address"
///   - Label chips (Rumah / Kantor / Lainnya + custom text)
///   - Nama penerima, Nomor HP
///   - Provinsi → Kota/Kabupaten → Kecamatan → Kelurahan (cascading pickers
///     served by the `indonesiaRegions` extension)
///   - Kode pos (auto-filled from kelurahan, editable)
///   - Alamat lengkap, Catatan untuk kurir
///   - "Jadikan alamat utama" switch
///   - Sticky bottom Save / Update button
///
/// The form is locked to Indonesia: `country` is always `ID`. Provinsi and
/// kota go into the stock `state` / `city` fields, label / kecamatan /
/// kelurahan into the extension fields. Pass [editingAddress] for edit mode.
class AddAddressPage extends StatefulWidget {
  /// When non-null, the page operates in **edit mode**.
  final CustomerAddress? editingAddress;

  const AddAddressPage({super.key, this.editingAddress});

  @override
  State<AddAddressPage> createState() => _AddAddressPageState();
}

/// The label chips, in display order. `other` reveals a free-text field.
enum _LabelChoice { home, office, other }

class _AddAddressPageState extends State<AddAddressPage> {
  final _formKey = GlobalKey<FormState>();

  bool get _isEditing => widget.editingAddress != null;

  // Controllers
  final _recipientCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _postcodeCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _customLabelCtrl = TextEditingController();

  // Region display controllers (read-only pickers)
  final _provinceCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _districtCtrl = TextEditingController();
  final _subDistrictCtrl = TextEditingController();

  // Focus nodes
  final _phoneFocus = FocusNode();
  final _postcodeFocus = FocusNode();
  final _addressFocus = FocusNode();
  final _notesFocus = FocusNode();

  _LabelChoice? _labelChoice;
  bool _isDefault = false;
  bool _isSubmitting = false;

  // Region data
  List<IndonesiaRegion> _provinces = const [];
  List<IndonesiaRegion> _cities = const [];
  List<IndonesiaRegion> _districts = const [];
  List<IndonesiaRegion> _subDistricts = const [];
  IndonesiaRegion? _province;
  IndonesiaRegion? _city;
  IndonesiaRegion? _district;
  IndonesiaRegion? _subDistrict;
  final Set<IndonesiaRegionLevel> _loading = {};

  @override
  void initState() {
    super.initState();
    _prepopulateIfEditing();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadProvinces();
    });
  }

  /// Pre-fill from the address being edited. Region objects are matched by
  /// name once each level loads (see [_restoreRegionSelection]); until then
  /// the saved text is shown.
  void _prepopulateIfEditing() {
    final addr = widget.editingAddress;
    if (addr == null) return;

    _recipientCtrl.text = addr.recipientName;
    _phoneCtrl.text = addr.phone ?? '';
    _postcodeCtrl.text = addr.zipCode;
    _addressCtrl.text = addr.address;
    _isDefault = addr.isDefault;
    _provinceCtrl.text = addr.state;
    _cityCtrl.text = addr.city;
    _districtCtrl.text = addr.district ?? '';
    _subDistrictCtrl.text = addr.subDistrict ?? '';
    _applySavedLabel(addr.label);
  }

  /// Maps a saved label back onto a chip; anything that is not one of the
  /// two presets (in either language) becomes a custom "other" label.
  void _applySavedLabel(String? saved) {
    final label = saved?.trim() ?? '';
    if (label.isEmpty) return;
    const homeWords = {'rumah', 'home'};
    const officeWords = {'kantor', 'office'};
    final lower = label.toLowerCase();
    if (homeWords.contains(lower)) {
      _labelChoice = _LabelChoice.home;
    } else if (officeWords.contains(lower)) {
      _labelChoice = _LabelChoice.office;
    } else {
      _labelChoice = _LabelChoice.other;
      _customLabelCtrl.text = label;
    }
  }

  @override
  void dispose() {
    _recipientCtrl.dispose();
    _phoneCtrl.dispose();
    _postcodeCtrl.dispose();
    _addressCtrl.dispose();
    _notesCtrl.dispose();
    _customLabelCtrl.dispose();
    _provinceCtrl.dispose();
    _cityCtrl.dispose();
    _districtCtrl.dispose();
    _subDistrictCtrl.dispose();
    _phoneFocus.dispose();
    _postcodeFocus.dispose();
    _addressFocus.dispose();
    _notesFocus.dispose();
    super.dispose();
  }

  // ─── Regions ───

  Future<List<IndonesiaRegion>> _fetch(
    IndonesiaRegionLevel level, {
    int? parentId,
  }) async {
    setState(() => _loading.add(level));
    try {
      return await context.read<AccountRepository>().getIndonesiaRegions(
        level: level,
        parentId: parentId,
      );
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                '${l10n.addressRegionsFailedToLoad}: '
                '${ErrorMapper.getUserMessage(e, context: 'loading regions')}',
              ),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 3),
            ),
          );
      }
      return const [];
    } finally {
      if (mounted) setState(() => _loading.remove(level));
    }
  }

  Future<void> _loadProvinces() async {
    final provinces = await _fetch(IndonesiaRegionLevel.province);
    if (!mounted) return;
    setState(() => _provinces = provinces);
    if (_isEditing) await _restoreRegionSelection();
  }

  /// Edit mode: walk the hierarchy matching the saved names so the pickers
  /// start from the saved selection. Stops at the first level that no longer
  /// matches; the saved text stays visible for the user to re-pick.
  Future<void> _restoreRegionSelection() async {
    final addr = widget.editingAddress!;
    final province = _match(_provinces, addr.state);
    if (province == null) return;
    setState(() => _province = province);
    _provinceCtrl.text = province.name;

    final cities = await _fetch(
      IndonesiaRegionLevel.city,
      parentId: province.id,
    );
    if (!mounted) return;
    final city = _match(cities, addr.city);
    setState(() {
      _cities = cities;
      _city = city;
    });
    if (city == null) return;
    _cityCtrl.text = city.name;

    final districts = await _fetch(
      IndonesiaRegionLevel.district,
      parentId: city.id,
    );
    if (!mounted) return;
    final district = _match(districts, addr.district);
    setState(() {
      _districts = districts;
      _district = district;
    });
    if (district == null) return;
    _districtCtrl.text = district.name;

    final subDistricts = await _fetch(
      IndonesiaRegionLevel.subDistrict,
      parentId: district.id,
    );
    if (!mounted) return;
    final subDistrict = _match(subDistricts, addr.subDistrict);
    setState(() {
      _subDistricts = subDistricts;
      _subDistrict = subDistrict;
    });
    if (subDistrict != null) _subDistrictCtrl.text = subDistrict.name;
  }

  /// Matches a saved value against a region list by name or province code.
  static IndonesiaRegion? _match(List<IndonesiaRegion> regions, String? saved) {
    final needle = saved?.trim().toLowerCase() ?? '';
    if (needle.isEmpty) return null;
    for (final region in regions) {
      if (region.name.toLowerCase() == needle ||
          (region.code?.toLowerCase() ?? '') == needle) {
        return region;
      }
    }
    return null;
  }

  Future<IndonesiaRegion?> _pick({
    required String title,
    required List<IndonesiaRegion> items,
    required IndonesiaRegion? selected,
  }) async {
    if (items.isEmpty) return null;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final picked = await SelectionSheet.show<IndonesiaRegion>(
      context: context,
      title: title,
      items: items,
      selectedItem: selected,
      itemLabel: (r) => r.name,
      isDark: isDark,
    );
    if (!mounted) return null;
    // Let the sheet's dismiss animation finish before rebuilding the form.
    await WidgetsBinding.instance.endOfFrame;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return null;
    return picked;
  }

  Future<void> _onProvinceTap() async {
    final l10n = AppLocalizations.of(context)!;
    final picked = await _pick(
      title: l10n.addressSelectProvince,
      items: _provinces,
      selected: _province,
    );
    if (picked == null || picked == _province) return;
    setState(() {
      _province = picked;
      _provinceCtrl.text = picked.name;
      _city = null;
      _district = null;
      _subDistrict = null;
      _cities = const [];
      _districts = const [];
      _subDistricts = const [];
      _cityCtrl.clear();
      _districtCtrl.clear();
      _subDistrictCtrl.clear();
    });
    final cities = await _fetch(IndonesiaRegionLevel.city, parentId: picked.id);
    if (mounted) setState(() => _cities = cities);
  }

  Future<void> _onCityTap() async {
    final l10n = AppLocalizations.of(context)!;
    final picked = await _pick(
      title: l10n.addressSelectCity,
      items: _cities,
      selected: _city,
    );
    if (picked == null || picked == _city) return;
    setState(() {
      _city = picked;
      _cityCtrl.text = picked.name;
      _district = null;
      _subDistrict = null;
      _districts = const [];
      _subDistricts = const [];
      _districtCtrl.clear();
      _subDistrictCtrl.clear();
    });
    final districts = await _fetch(
      IndonesiaRegionLevel.district,
      parentId: picked.id,
    );
    if (mounted) setState(() => _districts = districts);
  }

  Future<void> _onDistrictTap() async {
    final l10n = AppLocalizations.of(context)!;
    final picked = await _pick(
      title: l10n.addressSelectDistrict,
      items: _districts,
      selected: _district,
    );
    if (picked == null || picked == _district) return;
    setState(() {
      _district = picked;
      _districtCtrl.text = picked.name;
      _subDistrict = null;
      _subDistricts = const [];
      _subDistrictCtrl.clear();
    });
    final subDistricts = await _fetch(
      IndonesiaRegionLevel.subDistrict,
      parentId: picked.id,
    );
    if (mounted) setState(() => _subDistricts = subDistricts);
  }

  Future<void> _onSubDistrictTap() async {
    final l10n = AppLocalizations.of(context)!;
    final picked = await _pick(
      title: l10n.addressSelectSubDistrict,
      items: _subDistricts,
      selected: _subDistrict,
    );
    if (picked == null) return;
    setState(() {
      _subDistrict = picked;
      _subDistrictCtrl.text = picked.name;
      // Pre-fill the postcode from the kelurahan; the user can still edit it.
      if ((picked.postcode ?? '').isNotEmpty) {
        _postcodeCtrl.text = picked.postcode!;
      }
    });
  }

  // ─── Submit ───

  String? _resolvedLabel(AppLocalizations l10n) {
    switch (_labelChoice) {
      case _LabelChoice.home:
        return l10n.addressLabelHome;
      case _LabelChoice.office:
        return l10n.addressLabelOffice;
      case _LabelChoice.other:
        final custom = _customLabelCtrl.text.trim();
        return custom.isEmpty ? null : custom;
      case null:
        return null;
    }
  }

  void _onSubmit() {
    final l10n = AppLocalizations.of(context)!;
    if (!_formKey.currentState!.validate()) return;

    final label = _resolvedLabel(l10n);
    if (label == null) {
      _showMessage(l10n.addressLabelRequired);
      return;
    }

    final name = splitRecipientName(_recipientCtrl.text);
    final input = CustomerAddressInput(
      firstName: name.firstName,
      lastName: name.lastName,
      phone: normalizeIndonesianMobile(_phoneCtrl.text),
      label: label,
      state: _province?.stateValue ?? _provinceCtrl.text.trim(),
      city: _city?.name ?? _cityCtrl.text.trim(),
      district: _district?.name ?? _districtCtrl.text.trim(),
      subDistrict: _subDistrict?.name ?? _subDistrictCtrl.text.trim(),
      postcode: _postcodeCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      email: widget.editingAddress?.email,
      defaultAddress: _isDefault,
    );

    context.read<AddressBookBloc>().add(
      _isEditing
          ? UpdateAddress(
              addressId: widget.editingAddress!.numericId!,
              input: input,
            )
          : CreateAddress(input),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  // ─── Build ───

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;

    return BlocListener<AddressBookBloc, AddressBookState>(
      listenWhen: (prev, curr) =>
          prev.isPerformingAction != curr.isPerformingAction ||
          prev.addressCreated != curr.addressCreated ||
          prev.addressUpdated != curr.addressUpdated ||
          (prev.actionMessage != curr.actionMessage &&
              curr.actionMessage != null),
      listener: (context, state) {
        if (_isSubmitting != state.isPerformingAction) {
          setState(() => _isSubmitting = state.isPerformingAction);
        }

        if (state.addressCreated || state.addressUpdated) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  state.addressUpdated
                      ? l10n.accountAddressUpdatedSuccessfully
                      : l10n.accountAddressAddedSuccessfully,
                ),
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 2),
              ),
            );
          if (mounted) Navigator.of(context).pop(true);
          return;
        }

        if (state.actionMessage != null &&
            !state.isPerformingAction &&
            !state.addressCreated &&
            !state.addressUpdated) {
          _showMessage(state.actionMessage!);
        }
      },
      child: Scaffold(
        backgroundColor: isDark ? AppColors.neutral900 : AppColors.white,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _buildNavBar(context, isDark),
              Expanded(child: _buildForm(context, isDark)),
              _buildBottomButton(context, isDark),
            ],
          ),
        ),
      ),
    );
  }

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
                _isEditing
                    ? l10n.accountEditAddress
                    : l10n.accountAddNewAddress,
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

  Widget _buildForm(BuildContext context, bool isDark) {
    final l10n = AppLocalizations.of(context)!;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),

            // ── Label chips ──
            _sectionTitle(l10n.addressLabel, isDark),
            const SizedBox(height: 8),
            _buildLabelChips(l10n, isDark),
            if (_labelChoice == _LabelChoice.other)
              _fieldWrapper(
                child: AddressFormField(
                  controller: _customLabelCtrl,
                  label: l10n.addressLabel,
                  hintText: l10n.addressLabelOtherHint,
                  isRequired: true,
                  textInputAction: TextInputAction.next,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? l10n.addressLabelRequired
                      : null,
                ),
              ),
            const SizedBox(height: 8),

            // ── Recipient ──
            _fieldWrapper(
              child: AddressFormField(
                controller: _recipientCtrl,
                label: l10n.addressRecipientName,
                isRequired: true,
                keyboardType: TextInputType.name,
                textInputAction: TextInputAction.next,
                onFieldSubmitted: (_) =>
                    FocusScope.of(context).requestFocus(_phoneFocus),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? l10n.addressRecipientNameRequired
                    : null,
              ),
            ),

            // ── Phone ──
            _fieldWrapper(
              child: AddressFormField(
                controller: _phoneCtrl,
                label: l10n.addressPhone,
                hintText: l10n.addressPhoneHint,
                isRequired: true,
                focusNode: _phoneFocus,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                validator: (v) =>
                    (v == null || !isValidIndonesianMobile(v))
                    ? l10n.addressPhoneInvalid
                    : null,
              ),
            ),

            // ── Province → City → District → Sub-district ──
            _regionField(
              controller: _provinceCtrl,
              label: l10n.addressProvince,
              level: IndonesiaRegionLevel.province,
              enabled: _provinces.isNotEmpty,
              onTap: _onProvinceTap,
              requiredMessage: l10n.addressRegionRequired(l10n.addressProvince),
            ),
            _regionField(
              controller: _cityCtrl,
              label: l10n.addressCity,
              level: IndonesiaRegionLevel.city,
              enabled: _province != null && _cities.isNotEmpty,
              onTap: _onCityTap,
              requiredMessage: l10n.addressRegionRequired(l10n.addressCity),
            ),
            _regionField(
              controller: _districtCtrl,
              label: l10n.addressDistrict,
              level: IndonesiaRegionLevel.district,
              enabled: _city != null && _districts.isNotEmpty,
              onTap: _onDistrictTap,
              requiredMessage: l10n.addressRegionRequired(l10n.addressDistrict),
            ),
            _regionField(
              controller: _subDistrictCtrl,
              label: l10n.addressSubDistrict,
              level: IndonesiaRegionLevel.subDistrict,
              enabled: _district != null && _subDistricts.isNotEmpty,
              onTap: _onSubDistrictTap,
              requiredMessage: l10n.addressRegionRequired(
                l10n.addressSubDistrict,
              ),
            ),

            // ── Postcode ──
            _fieldWrapper(
              child: AddressFormField(
                controller: _postcodeCtrl,
                label: l10n.addressPostcode,
                isRequired: true,
                focusNode: _postcodeFocus,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                onFieldSubmitted: (_) =>
                    FocusScope.of(context).requestFocus(_addressFocus),
                validator: (v) =>
                    RegExp(r'^\d{5}$').hasMatch((v ?? '').trim())
                    ? null
                    : l10n.addressPostcodeInvalid,
              ),
            ),

            // ── Full address ──
            _fieldWrapper(
              child: AddressFormField(
                controller: _addressCtrl,
                label: l10n.addressFullAddress,
                hintText: l10n.addressFullAddressHint,
                isRequired: true,
                focusNode: _addressFocus,
                keyboardType: TextInputType.streetAddress,
                textInputAction: TextInputAction.newline,
                maxLines: 3,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? l10n.addressFullAddressRequired
                    : null,
              ),
            ),

            // ── Notes ──
            _fieldWrapper(
              child: AddressFormField(
                controller: _notesCtrl,
                label: l10n.addressNotes,
                hintText: l10n.addressNotesHint,
                focusNode: _notesFocus,
                textInputAction: TextInputAction.done,
                maxLines: 2,
              ),
            ),

            const SizedBox(height: 8),

            // ── Default switch ──
            _buildSwitch(
              isDark: isDark,
              label: l10n.addressSetAsPrimary,
              value: _isDefault,
              onChanged: (v) => setState(() => _isDefault = v),
            ),

            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text, bool isDark) {
    return Text(
      text,
      style: TextStyle(
        fontFamily: 'Roboto',
        fontWeight: FontWeight.w600,
        fontSize: 13,
        color: isDark ? AppColors.neutral300 : AppColors.neutral800,
      ),
    );
  }

  Widget _buildLabelChips(AppLocalizations l10n, bool isDark) {
    Widget chip(_LabelChoice choice, String text, IconData icon) {
      final selected = _labelChoice == choice;
      return ChoiceChip(
        key: ValueKey('address-label-${choice.name}'),
        label: Text(text),
        avatar: Icon(
          icon,
          size: 16,
          color: selected
              ? AppColors.ink
              : (isDark ? AppColors.neutral300 : AppColors.neutral700),
        ),
        selected: selected,
        showCheckmark: false,
        onSelected: _isSubmitting
            ? null
            : (_) => setState(() => _labelChoice = choice),
        selectedColor: AppColors.lime,
        backgroundColor: isDark ? AppColors.neutral800 : AppColors.neutral50,
        side: BorderSide(
          color: selected
              ? AppColors.lime
              : (isDark ? AppColors.neutral700 : AppColors.neutral200),
        ),
        labelStyle: TextStyle(
          fontFamily: 'Roboto',
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: selected
              ? AppColors.ink
              : (isDark ? AppColors.neutral200 : AppColors.neutral800),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        chip(_LabelChoice.home, l10n.addressLabelHome, Icons.home_outlined),
        chip(
          _LabelChoice.office,
          l10n.addressLabelOffice,
          Icons.business_outlined,
        ),
        chip(_LabelChoice.other, l10n.addressLabelOther, Icons.sell_outlined),
      ],
    );
  }

  /// A read-only picker field with an inline spinner while its level loads.
  Widget _regionField({
    required TextEditingController controller,
    required String label,
    required IndonesiaRegionLevel level,
    required bool enabled,
    required VoidCallback onTap,
    required String requiredMessage,
  }) {
    final loading = _loading.contains(level);
    return _fieldWrapper(
      child: Stack(
        alignment: Alignment.centerRight,
        children: [
          AddressFormField(
            controller: controller,
            label: label,
            isRequired: true,
            isDropdown: true,
            onDropdownTap: onTap,
            enabled: enabled && !loading && !_isSubmitting,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? requiredMessage : null,
          ),
          if (loading)
            const Positioned(
              right: 40,
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary500,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _fieldWrapper({required Widget child}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: child,
    );
  }

  Widget _buildSwitch({
    required bool isDark,
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 40,
          height: 24,
          child: FittedBox(
            fit: BoxFit.contain,
            child: Switch(
              value: value,
              onChanged: _isSubmitting ? null : onChanged,
              activeTrackColor: AppColors.primary500,
              inactiveTrackColor: isDark
                  ? AppColors.neutral700
                  : AppColors.neutral400,
              thumbColor: const WidgetStatePropertyAll(AppColors.white),
              trackOutlineColor: const WidgetStatePropertyAll(
                Colors.transparent,
              ),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Roboto',
              fontWeight: FontWeight.w500,
              fontSize: 14,
              color: isDark ? AppColors.neutral200 : AppColors.neutral800,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomButton(BuildContext context, bool isDark) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      color: isDark ? AppColors.neutral800 : AppColors.neutral50,
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        10 + MediaQuery.of(context).padding.bottom,
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _isSubmitting ? null : _onSubmit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.lime,
            foregroundColor: AppColors.ink,
            disabledBackgroundColor: AppColors.lime.withAlpha(128),
            disabledForegroundColor: AppColors.ink.withAlpha(140),
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(54),
            ),
            textStyle: const TextStyle(
              fontFamily: 'Roboto',
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.ink,
                  ),
                )
              : Text(_isEditing ? l10n.accountUpdateAddress : l10n.addressSave),
        ),
      ),
    );
  }
}
