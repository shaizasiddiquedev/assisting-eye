import 'package:cloud_firestore/cloud_firestore.dart';

class TrustedContact {
  final String id;
  final String name;
  final String phone;
  final String relation;
  final int priority; // 1 to 5
  final bool isPrimary;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  TrustedContact({
    required this.id,
    required this.name,
    required this.phone,
    required this.relation,
    required this.priority,
    required this.isPrimary,
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'name': name.trim(),
      'phone': phone.trim(),
      'relation': relation.trim(),
      'priority': priority,
      'isPrimary': isPrimary,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory TrustedContact.fromMap(String id, Map<String, dynamic> map) {
    final created = map['createdAt'];
    final updated = map['updatedAt'];
    return TrustedContact(
      id: id,
      name: (map['name'] ?? '').toString(),
      phone: (map['phone'] ?? '').toString(),
      relation: (map['relation'] ?? '').toString(),
      priority: (map['priority'] is int)
          ? map['priority'] as int
          : int.tryParse(map['priority'].toString()) ?? 1,
      isPrimary: map['isPrimary'] == true,
      createdAt: created is Timestamp ? created.toDate() : null,
      updatedAt: updated is Timestamp ? updated.toDate() : null,
    );
  }
}
