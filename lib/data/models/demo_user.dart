enum DemoRole {
  student('Mahasiswa'),
  staff('Petugas');

  const DemoRole(this.label);
  final String label;
}

class DemoUser {
  const DemoUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  final String id;
  final String name;
  final String email;
  final DemoRole role;

  factory DemoUser.fromJson(Map<String, dynamic> json) => DemoUser(
    id: json['id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
    role: DemoRole.values.byName(json['role'] as String),
  );
}
