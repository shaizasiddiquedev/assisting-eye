import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/trusted_contact.dart';
import '../services/trusted_contact_service.dart';
import 'add_trusted_contact_screen.dart';
import 'edit_trusted_contact_screen.dart';

class TrustedContactsScreen extends StatefulWidget {
  const TrustedContactsScreen({super.key});

  @override
  State<TrustedContactsScreen> createState() => _TrustedContactsScreenState();
}

class _TrustedContactsScreenState extends State<TrustedContactsScreen> {
  final _service = TrustedContactService();
  final _searchCtrl = TextEditingController();

  String _searchQuery = '';
  String _filterMode = 'all'; // 'all', 'primary', 'high_priority'

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _friendlyError(Object e) {
    if (e is FirebaseException) {
      if (e.code == 'permission-denied') {
        return 'Permission denied. Please sign in and check Firestore rules.';
      }
      if (e.code == 'unavailable') {
        return 'No internet connection. Please check your connection.';
      }
      return e.message ?? 'Something went wrong with Firestore.';
    }
    return e.toString().replaceFirst('Exception: ', '');
  }

  Future<void> _confirmAndDelete(TrustedContact contact) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Trusted Contact'),
        content: Text(
          'Are you sure you want to delete "${contact.name}" (${contact.phone})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _service.deleteContact(contact.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted "${contact.name}".')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_friendlyError(e))),
      );
    }
  }

  List<TrustedContact> _applySearchAndFilter(List<TrustedContact> items) {
    final q = _searchQuery.trim().toLowerCase();
    return items.where((c) {
      final matchesFilter = switch (_filterMode) {
        'primary' => c.isPrimary,
        'high_priority' => c.priority <= 2,
        _ => true,
      };
      if (!matchesFilter) return false;

      if (q.isEmpty) return true;
      return c.name.toLowerCase().contains(q) ||
          c.phone.toLowerCase().contains(q) ||
          c.relation.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trusted Contacts')),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const AddTrustedContactScreen(),
            ),
          );
        },
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search by name, phone, or relation...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() => _searchQuery = '');
                  },
                ),
                border: const OutlineInputBorder(),
              ),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _filterMode == 'all',
                  onSelected: (_) => setState(() => _filterMode = 'all'),
                ),
                ChoiceChip(
                  label: const Text('Primary'),
                  selected: _filterMode == 'primary',
                  onSelected: (_) => setState(() => _filterMode = 'primary'),
                ),
                ChoiceChip(
                  label: const Text('Priority 1–2'),
                  selected: _filterMode == 'high_priority',
                  onSelected: (_) =>
                      setState(() => _filterMode = 'high_priority'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: StreamBuilder<List<TrustedContact>>(
              stream: _service.watchContacts(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        _friendlyError(snapshot.error!),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allContacts = snapshot.data ?? [];
                final filtered = _applySearchAndFilter(allContacts);

                if (filtered.isEmpty) {
                  return Center(
                    child: Text(
                      allContacts.isEmpty
                          ? 'No trusted contacts yet. Tap + to add one.'
                          : 'No matching trusted contacts found.',
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final c = filtered[index];
                    return Card(
                      child: ListTile(
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                c.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                            if (c.isPrimary)
                              const Chip(
                                label: Text('Primary'),
                                visualDensity: VisualDensity.compact,
                              ),
                          ],
                        ),
                        subtitle: Text(
                          '${c.phone} • ${c.relation} • Priority: ${c.priority}',
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          tooltip: 'Delete',
                          onPressed: () => _confirmAndDelete(c),
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  EditTrustedContactScreen(contact: c),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
