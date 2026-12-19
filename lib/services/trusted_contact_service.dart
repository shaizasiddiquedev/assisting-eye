import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/trusted_contact.dart';

class TrustedContactService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String _requireUid() {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      throw Exception('Please sign in first to manage trusted contacts.');
    }
    return uid;
  }

  CollectionReference _contactsRef() {
    final uid = _requireUid();
    return _db.collection('users').doc(uid).collection('trusted_contacts');
  }

  Future<bool> isDuplicatePhone(String phone, {String? excludeId}) async {
    final normalized = phone.trim();
    final snap =
    await _contactsRef().where('phone', isEqualTo: normalized).get();
    for (final doc in snap.docs) {
      if (excludeId == null || doc.id != excludeId) {
        return true;
      }
    }
    return false;
  }

  Future<void> addContact(TrustedContact contact) async {
    final duplicate = await isDuplicatePhone(contact.phone);
    if (duplicate) {
      throw Exception('A trusted contact with this phone number already exists.');
    }
    await _contactsRef().add(contact.toMap(isNew: true));
  }

  Stream<List<TrustedContact>> watchContacts() {
    return _contactsRef()
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
        .map((d) =>
        TrustedContact.fromMap(d.id, d.data() as Map<String, dynamic>))
        .toList());
  }

  Future<void> updateContact(TrustedContact contact) async {
    final duplicate =
    await isDuplicatePhone(contact.phone, excludeId: contact.id);
    if (duplicate) {
      throw Exception('Another contact already uses this phone number.');
    }
    await _contactsRef().doc(contact.id).update(contact.toMap(isNew: false));
  }

  Future<void> deleteContact(String id) async {
    await _contactsRef().doc(id).delete();
  }
}
