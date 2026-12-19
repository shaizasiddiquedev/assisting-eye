import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/trusted_contact.dart';
import '../services/trusted_contact_service.dart';

class AddTrustedContactScreen extends StatefulWidget {
  const AddTrustedContactScreen({super.key});

  @override
  State<AddTrustedContactScreen> createState() =>
      _AddTrustedContactScreenState();
}

class _AddTrustedContactScreenState extends State<AddTrustedContactScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _relationCtrl = TextEditingController();
  final _priorityCtrl = TextEditingController(text: '1');
  final _service = TrustedContactService();

  bool _isPrimary = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _relationCtrl.dispose();
    _priorityCtrl.dispose();
    super.dispose();
  }

  String _friendlyError(Object e) {
    if (e is FirebaseException) {
      if (e.code == 'permission-denied') {
        return 'Permission denied. Check login and Firestore security rules.';
      }
      if (e.code == 'unavailable') {
        return 'No internet connection. Please check your network and try again.';
      }
      return e.message ?? 'Database error occurred.';
    }
    return e.toString().replaceFirst('Exception: ', '');
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final contact = TrustedContact(
        id: '',
        name: _nameCtrl.text,
        phone: _phoneCtrl.text,
        relation: _relationCtrl.text,
        priority: int.parse(_priorityCtrl.text.trim()),
        isPrimary: _isPrimary,
      );
      await _service.addContact(contact);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Trusted contact saved successfully.')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_friendlyError(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Trusted Contact')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Full Name (2–50 chars)',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final val = (v ?? '').trim();
                  if (val.isEmpty) return 'Name is required.';
                  if (val.length < 2 || val.length > 50) {
                    return 'Name must be between 2 and 50 characters.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final val = (v ?? '').trim();
                  if (val.isEmpty) return 'Phone number is required.';
                  final valid =
                  RegExp(r'^[+0-9][0-9\-\s]{6,15}$').hasMatch(val);
                  if (!valid) return 'Enter a valid phone number.';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _relationCtrl,
                decoration: const InputDecoration(
                  labelText: 'Relation (e.g. Mother, Brother)',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final val = (v ?? '').trim();
                  if (val.isEmpty) return 'Relation is required.';
                  if (val.length < 2 || val.length > 30) {
                    return 'Relation must be 2–30 characters.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _priorityCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Priority (1–5)',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final val = (v ?? '').trim();
                  if (val.isEmpty) return 'Priority is required.';
                  final numVal = int.tryParse(val);
                  if (numVal == null || numVal < 1 || numVal > 5) {
                    return 'Enter a number between 1 and 5.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                title: const Text('Primary Emergency Contact'),
                value: _isPrimary,
                onChanged: _saving
                    ? null
                    : (val) => setState(() => _isPrimary = val),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : const Text('Save Contact'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
