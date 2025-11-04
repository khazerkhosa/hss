// lib/models/supervisor.dart
class Supervisor {
  int? id;
  String name;
  String phone;
  // double charges; // REMOVED: Charges are now per customer, not per supervisor

  Supervisor({
    this.id,
    required this.name,
    required this.phone,
    // required this.charges, // REMOVED
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      // 'charges': charges, // REMOVED
    };
  }

  factory Supervisor.fromMap(Map<String, dynamic> map) {
    return Supervisor(
      id: map['id'],
      name: map['name'],
      phone: map['phone'],
      // charges: map['charges'] ?? 0.0, // REMOVED (or default to 0.0 if still needed for old data)
    );
  }
}