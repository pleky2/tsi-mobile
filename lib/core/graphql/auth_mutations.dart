/// GraphQL mutations for authentication
/// Bagisto API: createCustomerLogin, createCustomer, createForgotPassword, createLogout

const String loginMutation = r'''
  mutation loginCustomer($input: createCustomerLoginInput!) {
    createCustomerLogin(input: $input) {
      customerLogin {
        id
        apiToken
        token
        message
        success
      }
    }
  }
''';

const String registerMutation = r'''
  mutation registerCustomer($input: createCustomerInput!) {
    createCustomer(input: $input) {
      customer {
        id
        firstName
        lastName
        email
        phone
        status
        apiToken
        customerGroupId
        channelId
        subscribedToNewsLetter
        isVerified
        isSuspended
        token
        rememberToken
        name
      }
    }
  }
''';

/// Social sign-in (login AND first-time registration in one step).
///
/// ⚠️ Custom extension — the stock Bagisto Shop GraphQL API has no social
/// sign-in operation; this is defined mock-first for the backend team,
/// modeled on Bagisto's core SocialLogin (Socialite) package. The server
/// must verify [idToken] with the provider (`signUpType`, e.g. `google`),
/// find-or-create the customer by email, and return the same payload as
/// `createCustomerLogin`.
const String socialLoginMutation = r'''
  mutation customerSocialLogin($input: createCustomerSocialLoginInput!) {
    createCustomerSocialLogin(input: $input) {
      customerLogin {
        id
        apiToken
        token
        message
        success
      }
    }
  }
''';

const String forgotPasswordMutation = r'''
  mutation forgotPassword($email: String!) {
    createForgotPassword(input: { email: $email }) {
      forgotPassword {
        success
        message
      }
    }
  }
''';

const String logoutMutation = r'''
  mutation createLogout($input: createLogoutInput!) {
    createLogout(input: $input) {
      logout {
        success
        message
      }
    }
  }
''';
