/// Marketplace session mode selected by the user.
///
/// Mode preference is intentionally separate from seller authorization:
/// selecting [Experience.seller] does not imply seller approval.
enum Experience { buyer, seller }

/// Role capabilities assigned to a marketplace account.
enum UserRole { buyer, seller, moderator, admin }

/// Authentication state for the current session.
enum AuthStatus { unauthenticated, demo, authenticated }

/// Typed contract for an authenticated or local-demo marketplace user.
class UserAccount {
  const UserAccount({
    required this.id,
    required this.displayName,
    this.phone,
    this.email,
    this.preferredLanguage = 'en',
    this.preferredExperience,
    this.roles = const {UserRole.buyer},
    this.authStatus = AuthStatus.demo,
    this.isDemo = true,
    this.createdAt,
  });

  final String id;
  final String displayName;
  final String? phone;
  final String? email;
  final String preferredLanguage;
  final Experience? preferredExperience;
  final Set<UserRole> roles;
  final AuthStatus authStatus;
  final bool isDemo;
  final DateTime? createdAt;

  bool get isSeller => roles.contains(UserRole.seller);
  bool get isAdmin => roles.contains(UserRole.admin);
  bool get isModerator => isAdmin || roles.contains(UserRole.moderator);

  UserAccount copyWith({
    String? id,
    String? displayName,
    String? phone,
    String? email,
    String? preferredLanguage,
    Experience? preferredExperience,
    Set<UserRole>? roles,
    AuthStatus? authStatus,
    bool? isDemo,
    DateTime? createdAt,
  }) => UserAccount(
    id: id ?? this.id,
    displayName: displayName ?? this.displayName,
    phone: phone ?? this.phone,
    email: email ?? this.email,
    preferredLanguage: preferredLanguage ?? this.preferredLanguage,
    preferredExperience: preferredExperience ?? this.preferredExperience,
    roles: roles ?? this.roles,
    authStatus: authStatus ?? this.authStatus,
    isDemo: isDemo ?? this.isDemo,
    createdAt: createdAt ?? this.createdAt,
  );
}
