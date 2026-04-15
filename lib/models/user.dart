class User {
  final int id;
  final String firstName;
  final String lastName;
  final String? middleInitial;
  final String? nameExtension;
  final String email;
  final String? role;

  User({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.middleInitial,
    this.nameExtension,
    required this.email,
    this.role,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      firstName: json['first_name'],
      lastName: json['last_name'],
      middleInitial: json['middle_initial'],
      nameExtension: json['name_extension'],
      email: json['email'],
      role: json['role'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'first_name': firstName,
      'last_name': lastName,
      'middle_initial': middleInitial,
      'name_extension': nameExtension,
      'email': email,
      'role': role,
    };
  }
}
