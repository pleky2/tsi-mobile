/// Auth data models for Bagisto customer API
///
/// IMPORTANT: The Bagisto API returns `status`/`isVerified`/`isSuspended` as
/// Booleans, but older payloads used strings ("1"/"0"). We store them as
/// Strings via `toString()` so either shape parses without type-cast crashes.

class CustomerLogin {
  final String? id;
  final String? apiToken;
  final String? token;
  final String? message;
  final bool success;

  const CustomerLogin({
    this.id,
    this.apiToken,
    this.token,
    this.message,
    this.success = false,
  });

  factory CustomerLogin.fromJson(Map<String, dynamic> json) {
    return CustomerLogin(
      id: json['id']?.toString(),
      apiToken: json['apiToken']?.toString(),
      token: json['token']?.toString(),
      message: json['message']?.toString(),
      success: _parseBool(json['success']),
    );
  }
}

class Customer {
  final String? id;
  final String firstName;
  final String lastName;
  final String email;
  final String? phone;
  final String? status;
  final String? apiToken;
  final String? token;
  final String? rememberToken;
  final String? name;
  final String? isVerified;
  final String? isSuspended;
  final bool? subscribedToNewsLetter;
  final String? customerGroupId;
  final String? channelId;

  const Customer({
    this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.phone,
    this.status,
    this.apiToken,
    this.token,
    this.rememberToken,
    this.name,
    this.isVerified,
    this.isSuspended,
    this.subscribedToNewsLetter,
    this.customerGroupId,
    this.channelId,
  });

  factory Customer.fromJson(Map<String, dynamic> json) {
    return Customer(
      id: json['id']?.toString(),
      firstName: json['firstName']?.toString() ?? '',
      lastName: json['lastName']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString(),
      status: json['status']?.toString(),
      apiToken: json['apiToken']?.toString(),
      token: json['token']?.toString(),
      rememberToken: json['rememberToken']?.toString(),
      name: json['name']?.toString(),
      isVerified: json['isVerified']?.toString(),
      isSuspended: json['isSuspended']?.toString(),
      subscribedToNewsLetter: _parseBool(json['subscribedToNewsLetter']),
      customerGroupId: json['customerGroupId']?.toString(),
      channelId: json['channelId']?.toString(),
    );
  }

  String get displayName => name ?? '$firstName $lastName';

  /// Whether the server has marked the account as email-verified. A freshly
  /// registered customer is unverified until they open the verification link,
  /// and cannot log in before that.
  bool get isEmailVerified => _parseBool(isVerified);
}

/// Safely parse a value that may be bool, int, or String to a bool.
bool _parseBool(dynamic value) {
  if (value == null) return false;
  if (value is bool) return value;
  if (value is int) return value != 0;
  if (value is String) {
    return value == 'true' || value == '1';
  }
  return false;
}
