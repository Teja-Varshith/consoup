import 'package:firebase_auth/firebase_auth.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String? photoUrl;

  /// True for a reader who has not signed in with Google.
  ///
  /// They are still a real, fully functional account — the app opens an
  /// anonymous Firebase session on first launch precisely so that bookmarks,
  /// progress and XP have somewhere to live without an account wall. What it
  /// gates is everything that needs an identity rather than a uid: syncing to a
  /// second device, appearing on a leaderboard, and surviving an uninstall.
  final bool isAnonymous;

  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    this.photoUrl,
    this.isAnonymous = false,
  });

  factory UserModel.fromFirebaseUser(User user) {
    return UserModel(
      uid: user.uid,
      name: user.displayName ?? '',
      email: user.email ?? '',
      photoUrl: user.photoURL,
      isAnonymous: user.isAnonymous,
    );
  }

  factory UserModel.fromMap(String uid, Map<String, dynamic> map) {
    return UserModel(
      uid: uid,
      name: map['name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      photoUrl: map['photoUrl'] as String?,
      isAnonymous: map['isAnonymous'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'photoUrl': photoUrl,
    };
  }

  /// First name if there is one, otherwise the part of the email before the @.
  /// Used for greetings, so it never renders empty.
  String get displayName {
    if (name.trim().isNotEmpty) return name.trim().split(RegExp(r'\s+')).first;
    if (email.contains('@')) return email.split('@').first;
    return isAnonymous ? 'Reader' : 'there';
  }

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) {
      if (email.isNotEmpty) return email[0].toUpperCase();
      // A guest has no name to draw from, and '?' reads as an error rather
      // than as a person.
      return isAnonymous ? 'R' : '?';
    }
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  // Value equality keeps derived providers from emitting a "new" user on every
  // auth-stream tick, which would rebuild the whole tree for nothing.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserModel &&
          other.uid == uid &&
          other.name == name &&
          other.email == email &&
          other.photoUrl == photoUrl &&
          other.isAnonymous == isAnonymous;

  @override
  int get hashCode => Object.hash(uid, name, email, photoUrl, isAnonymous);
}
