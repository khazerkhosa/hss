// lib/models/customer.dart
class Customer {
  int? id;
  String name;
  String phone;
  String address;
  int panels;
  double charges;
  String city;
  String visitDate; // Format: YYYY-MM-DD
  String shift;
  String supervisorName;
  String supervisorPhone;
  double supervisorCharges; // Charges for the supervisor for this specific customer's visit
  String? laborName; // Optional labor name
  String status; // e.g., 'Scheduled', 'Completed', 'Pending', 'Cancelled', 'Reminded'
  String? comment; // For pending/cancelled status
  String? lastCleanedDate; // Date when the last cleaning was completed (YYYY-MM-DD)
  String? lastRemindedDate; // Date when the last reminder message was sent (YYYY-MM-DD)

  Customer({
    this.id,
    required this.name,
    required this.phone,
    required this.address,
    required this.panels,
    required this.charges,
    required this.city,
    required this.visitDate,
    required this.shift,
    required this.supervisorName,
    required this.supervisorPhone,
    required this.supervisorCharges,
    this.laborName,
    this.status = 'Scheduled', // Default status
    this.comment,
    this.lastCleanedDate,
    this.lastRemindedDate, // Initialize new field
  });

  // Convert a Customer object into a Map object
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'address': address,
      'panels': panels,
      'charges': charges,
      'city': city,
      'visitDate': visitDate,
      'shift': shift,
      'supervisorName': supervisorName,
      'supervisorPhone': supervisorPhone,
      'supervisorCharges': supervisorCharges,
      'laborName': laborName,
      'status': status,
      'comment': comment,
      'lastCleanedDate': lastCleanedDate,
      'lastRemindedDate': lastRemindedDate, // Add to map
    };
  }

  // Convert a Map object into a Customer object
  factory Customer.fromMap(Map<String, dynamic> map) {
    return Customer(
      id: map['id'],
      name: map['name'],
      phone: map['phone'],
      address: map['address'],
      panels: map['panels'],
      charges: map['charges'],
      city: map['city'],
      visitDate: map['visitDate'],
      shift: map['shift'],
      supervisorName: map['supervisorName'],
      supervisorPhone: map['supervisorPhone'],
      supervisorCharges: map['supervisorCharges'],
      laborName: map['laborName'],
      status: map['status'] ?? 'Scheduled', // Default if null
      comment: map['comment'],
      lastCleanedDate: map['lastCleanedDate'],
      lastRemindedDate: map['lastRemindedDate'], // Retrieve from map
    );
  }
}