import 'dart:convert';

class UserModel {
  final String username;
  final String name;
  final String email;
  final String passwordHash;
  final int points;

  UserModel({
    required this.username,
    required this.name,
    required this.email,
    required this.passwordHash,
    this.points = 0,
  });

  UserModel copyWith({
    String? username,
    String? name,
    String? email,
    String? passwordHash,
    int? points,
  }) {
    return UserModel(
      username: username ?? this.username,
      name: name ?? this.name,
      email: email ?? this.email,
      passwordHash: passwordHash ?? this.passwordHash,
      points: points ?? this.points,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'username': username,
      'name': name,
      'email': email,
      'passwordHash': passwordHash,
      'points': points,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    final rawName = map['name'] ?? map['displayName'] ?? '';
    final rawEmail = map['email'] ?? '';
    final rawUsername = map['username'] ?? '';
    final rawPassword = map['passwordHash'] ?? map['password'] ?? '';

    int parsePoints(dynamic v) {
      if (v == null) return 0;
      if (v is int) return v;
      try {
        return int.parse(v.toString());
      } catch (_) {
        return 0;
      }
    }

    final rawPoints = map.containsKey('points') ? map['points'] : (map.containsKey('score') ? map['score'] : null);

    return UserModel(
      username: (rawUsername ?? '').toString(),
      name: (rawName ?? '').toString(),
      email: (rawEmail ?? '').toString(),
      passwordHash: (rawPassword ?? '').toString(),
      points: parsePoints(rawPoints),
    );
  }


  String toJson() => json.encode(toMap());

  factory UserModel.fromJson(String source) => UserModel.fromMap(json.decode(source) as Map<String, dynamic>);
}
