import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/trusted_contact.dart';
import '../services/trusted_contact_service.dart';

class EditTrustedContactScreen extends StatefulWidget {
  final TrustedContact contact;

  const EditTrustedContactScreen({super.key, required this.contact});

  @override
  State<EditTrustedContactScreen> createState() =>
      _EditTrustedContactScreenState();
}

class _EditTrustedContactScreenState extends State<EditTrustedContactScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _relationCtrl;
  late final TextEditingController _priorityCtrl;
  final _service = TrustedContactService();

  late bool _isPrimary;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.contact.name);
    _phoneCtrl = TextEditingController(text: widget.contact.phone);
    _relationCtrl = TextEditingController(text: widget.contact.relation);
    _priorityCtrl =
        TextEditingController(text: widget.contact.priority.toString());
    _isPrimary = widget.contact.isPrimary;
  }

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
        return 'Permission denied. Please check your login and security rules.';
      }
      if (e.code == 'unavailable') {
        return 'No internet connection. Please try again when online.';
      }
      return e.message ?? 'Could not update contact.';
    }
    return e.toString().replaceFirst('Exception: ', '');
  }

  Future<void> _update() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final updated = TrustedContact(
        id: widget.contact.id,
        name: _nameCtrl.text,
        phone: _phoneCtrl.text,
        relation: _relationCtrl.text,
        priority: int.parse(_priorityCtrl.text.trim()),
        isPrimary: _isPrimary,
        createdAt: widget.contact.createdAt,
      );
      await _service.updateContact(updated);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Trusted contact updated.')),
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
      appBar: AppBar(title: const Text('Edit Trusted Contact')),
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
                  onPressed: _saving ? null : _update,
                  child: _saving
                      ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : const Text('Update Contact'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
