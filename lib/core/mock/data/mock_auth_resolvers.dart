import '../mock_link.dart';
import '../mock_store.dart';

final _store = MockStore.instance;

/// The demo account. Any other email/password pair also signs in — the mock
/// backend has no password database — but this one matches the Maestro flows'
/// `USER_EMAIL` so those keep working.
const String mockDemoEmail = 'demo.user@example.com';

/// Emails that always fail to sign in, so the error path stays testable.
const Set<String> mockRejectedEmails = {'invalid@example.com'};

/// Emails treated as already-registered by the sign-up mutation.
const Set<String> mockTakenEmails = {mockDemoEmail, 'taken@example.com'};

int _customerIdCounter = 42;

MockCustomer _signIn({
  required String email,
  String? firstName,
  String? lastName,
}) {
  final localPart = email.split('@').first;
  final parts = localPart.split(RegExp(r'[._-]'));
  final customer = MockCustomer(
    id: _customerIdCounter++,
    firstName: firstName ??
        (parts.isNotEmpty && parts.first.isNotEmpty
            ? '${parts.first[0].toUpperCase()}${parts.first.substring(1)}'
            : 'Demo'),
    lastName: lastName ??
        (parts.length > 1 && parts[1].isNotEmpty
            ? '${parts[1][0].toUpperCase()}${parts[1].substring(1)}'
            : 'Shopper'),
    email: email,
    phone: '+62 811 1234 5678',
    gender: 'Male',
    dateOfBirth: '1992-04-17',
    token: '$kMockCustomerTokenPrefix${_customerIdCounter}x',
  );

  _store.customer = customer;
  _store.seedCustomerData();
  return customer;
}

final Map<String, MockResolver> authResolvers = {
  'loginCustomer': (request) {
    final input = request.variables['input'] as Map<String, dynamic>? ?? const {};
    final email = (input['email'] ?? '').toString().trim();
    final password = (input['password'] ?? '').toString();

    if (email.isEmpty || password.isEmpty) {
      return {
        'createCustomerLogin': {
          'customerLogin': {
            'id': null,
            'success': false,
            'message': 'Email and password are required.',
          },
        },
      };
    }

    if (mockRejectedEmails.contains(email.toLowerCase()) ||
        password == 'wrong-password') {
      return {
        'createCustomerLogin': {
          'customerLogin': {
            'id': null,
            'success': false,
            'message': 'Invalid credentials',
          },
        },
      };
    }

    final customer = _signIn(email: email);
    return {
      'createCustomerLogin': {
        'customerLogin': {
          'id': '${customer.id}',
          'apiToken': customer.apiToken,
          'token': customer.token,
          'success': true,
          'message': 'Logged in successfully',
        },
      },
    };
  },

  // Custom extension: social sign-in (login + first-time registration in
  // one step). A real backend verifies `idToken` with the provider; the mock
  // just checks the shape and rejects the usual error-path emails.
  'customerSocialLogin': (request) {
    final input = request.variables['input'] as Map<String, dynamic>? ?? const {};
    final email = (input['email'] ?? '').toString().trim();
    final signUpType = (input['signUpType'] ?? '').toString().trim();
    final providerUserId = (input['providerUserId'] ?? '').toString().trim();

    if (email.isEmpty || signUpType.isEmpty || providerUserId.isEmpty) {
      return {
        'createCustomerSocialLogin': {
          'customerLogin': {
            'id': null,
            'success': false,
            'message': 'email, signUpType and providerUserId are required.',
          },
        },
      };
    }

    if (mockRejectedEmails.contains(email.toLowerCase())) {
      return {
        'createCustomerSocialLogin': {
          'customerLogin': {
            'id': null,
            'success': false,
            'message': 'This account has been disabled.',
          },
        },
      };
    }

    final customer = _signIn(
      email: email,
      firstName: input['firstName']?.toString(),
      lastName: input['lastName']?.toString(),
    );
    return {
      'createCustomerSocialLogin': {
        'customerLogin': {
          'id': '${customer.id}',
          'apiToken': customer.apiToken,
          'token': customer.token,
          'success': true,
          'message': 'Logged in successfully via $signUpType',
        },
      },
    };
  },

  'registerCustomer': (request) {
    final input = request.variables['input'] as Map<String, dynamic>? ?? const {};
    final email = (input['email'] ?? '').toString().trim();

    if (mockTakenEmails.contains(email.toLowerCase())) {
      throw StateError('Email already exists');
    }

    // Mirrors Bagisto with "Email Verification" enabled: an unverified
    // sign-up (`isVerified: false`, the app default) gets a verification
    // email and NO token — the customer is not signed in until they open the
    // link. Only a pre-verified sign-up is logged in straight away.
    final isVerified = input['isVerified'] as bool? ?? false;
    final firstName = input['firstName']?.toString();
    final lastName = input['lastName']?.toString();

    final customer = isVerified
        ? _signIn(email: email, firstName: firstName, lastName: lastName)
        : MockCustomer(
            id: _customerIdCounter++,
            firstName: firstName ?? 'Demo',
            lastName: lastName ?? 'Shopper',
            email: email,
            token: '',
          );

    return {
      'createCustomer': {
        'customer': {
          'id': '/api/shop/customers/${customer.id}',
          'firstName': customer.firstName,
          'lastName': customer.lastName,
          'name': customer.name,
          'email': customer.email,
          'phone': customer.phone,
          'status': input['status'] as bool? ?? true,
          'apiToken': isVerified ? customer.apiToken : null,
          'token': isVerified ? customer.token : null,
          'rememberToken': null,
          'customerGroupId': input['customerGroupId']?.toString() ?? '2',
          'channelId': input['channelId']?.toString() ?? '1',
          'subscribedToNewsLetter':
              input['subscribedToNewsLetter'] as bool? ?? true,
          'isVerified': isVerified,
          'isSuspended': input['isSuspended'] as bool? ?? false,
        },
      },
    };
  },

  'forgotPassword': (request) {
    final email = request.variable<String>('email') ?? '';
    return {
      'createForgotPassword': {
        'forgotPassword': {
          'success': true,
          'message': 'We have sent a password reset link to $email.',
        },
      },
    };
  },

  'createLogout': (request) {
    _store.resetSession();
    return {
      'createLogout': {
        'logout': {'success': true, 'message': 'Logged out successfully'},
      },
    };
  },
};
