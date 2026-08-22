/// A store / stock location a product can ship from ("Choose Store" on the
/// product detail page).
///
/// Mirrors Bagisto's core `InventorySource` entity (admin Settings →
/// Inventory Sources), exposed shop-side by the custom
/// `productInventorySources` extension — see
/// `ProductQueries.getProductInventorySources`.
class InventorySourceModel {
  final int id;
  final String code;
  final String name;
  final String? street;
  final String? city;
  final String? state;
  final String? country;
  final String? postcode;
  final double? latitude;
  final double? longitude;

  /// Ordering hint — lower numbers are preferred first (Bagisto semantics).
  final int priority;

  /// `status = 1` in Bagisto. The server only returns active sources; kept
  /// so a non-compliant response can still be filtered client-side.
  final bool isActive;

  /// Product/variant numeric id → whether this source has stock for it.
  final Map<int, bool> availability;

  const InventorySourceModel({
    required this.id,
    required this.code,
    required this.name,
    this.street,
    this.city,
    this.state,
    this.country,
    this.postcode,
    this.latitude,
    this.longitude,
    this.priority = 0,
    this.isActive = true,
    this.availability = const {},
  });

  factory InventorySourceModel.fromJson(Map<String, dynamic> json) {
    return InventorySourceModel(
      id: _parseInt(json['id']) ?? _parseInt(json['_id']) ?? 0,
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      street: json['street'] as String?,
      city: json['city'] as String?,
      state: json['state'] as String?,
      country: json['country'] as String?,
      postcode: json['postcode'] as String?,
      latitude: _parseDouble(json['latitude']),
      longitude: _parseDouble(json['longitude']),
      priority: _parseInt(json['priority']) ?? 0,
      isActive: _parseStatus(json['status']),
      availability: _parseAvailability(json['availability']),
    );
  }

  /// One-line address for list rows, e.g. `Jl. Braga No. 18, Bandung 40111`.
  String get addressLine {
    final locality = [
      city,
      postcode,
    ].whereType<String>().where((s) => s.isNotEmpty).join(' ');
    return [
      street,
      locality,
    ].whereType<String>().where((s) => s.isNotEmpty).join(', ');
  }

  /// Whether any product/variant in [availability] is in stock here.
  bool get hasAnyAvailability => availability.values.any((available) => available);

  /// Whether this source can fulfil [productId]. A null id means "no specific
  /// variant chosen yet" and falls back to [hasAnyAvailability].
  bool isAvailableForProduct(int? productId) {
    if (productId == null) return hasAnyAvailability;
    return availability[productId] ?? false;
  }

  static Map<int, bool> _parseAvailability(dynamic value) {
    if (value is! List) return const {};
    final result = <int, bool>{};
    for (final entry in value) {
      if (entry is! Map) continue;
      final productId = _parseInt(entry['productId']);
      if (productId == null) continue;
      final available = entry['available'];
      result[productId] = available == true || available == 1 || available == '1';
    }
    return result;
  }

  static bool _parseStatus(dynamic value) {
    if (value == null) return true;
    if (value is bool) return value;
    if (value is num) return value == 1;
    final normalized = value.toString().toLowerCase().trim();
    return normalized == '1' || normalized == 'true';
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().split('/').last);
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}
