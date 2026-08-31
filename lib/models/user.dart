import 'package:supabase_flutter/supabase_flutter.dart' as supabase_flutter show User;

class User {
  final String id;
  final String name;
  final String email;

  const User({
    required this.id,
    required this.email,
    required this.name,
  });


  factory User.fromSupabaseUser(supabase_flutter.User supabaseUser, {Map<String, dynamic>? profile}) {
    return User(
      id: supabaseUser.id,
      email: supabaseUser.email ?? '',
      name: (profile?['name'] as String?) ?? supabaseUser.email?.split('@').first ?? '',
    );
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is User && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'User(id: $id, name: $name, email: $email)';
}