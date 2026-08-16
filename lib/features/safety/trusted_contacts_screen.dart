import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/api_mode_banner.dart';
import '../../core/widgets/rr_card.dart';
import '../../data/repositories/safety_api_repository.dart';

/// Manages the list of contacts the server will notify when a SOS or trip
/// share is triggered. Backed by `POST /users/me/trusted-contacts`.
class TrustedContactsScreen extends ConsumerStatefulWidget {
  const TrustedContactsScreen({super.key});
  @override
  ConsumerState<TrustedContactsScreen> createState() =>
      _TrustedContactsScreenState();
}

class _TrustedContactsScreenState
    extends ConsumerState<TrustedContactsScreen> {
  bool _loading = true;
  List<TrustedContactRecord> _contacts = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await ref.read(safetyApiRepoProvider).listTrustedContacts();
    if (!mounted) return;
    setState(() {
      _contacts = list;
      _loading = false;
    });
  }

  Future<void> _addContact() async {
    final rec = await showModalBottomSheet<_ContactDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _AddContactSheet(),
    );
    if (rec == null) return;
    final result = await ref.read(safetyApiRepoProvider).addTrustedContact(
          name: rec.name,
          phone: rec.phone,
          relation: rec.relation,
        );
    if (!mounted) return;
    if (result == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Backend offline. Contact not saved.')),
      );
      return;
    }
    setState(() => _contacts = [..._contacts, result]);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${result.contact.name} added.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trusted contacts'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: Center(child: ApiModeBanner()),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addContact,
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Add contact'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          children: [
            Text(
              'Contacts here get an SMS with your live trip link when you '
              'tap "Share trip" or trigger SOS.',
              style: TextStyle(color: rr.textSecondary),
            ),
            const SizedBox(height: 20),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_contacts.isEmpty)
              RRCard(
                child: Row(
                  children: [
                    Icon(Icons.person_outline, color: rr.textMuted),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'No trusted contacts yet. Tap "Add contact" to get started.',
                      ),
                    ),
                  ],
                ),
              )
            else
              ..._contacts.map(
                (c) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: RRCard(
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: context.rr.primarySoft,
                          child: Text(
                            c.contact.name.isNotEmpty
                                ? c.contact.name.characters.first.toUpperCase()
                                : '?',
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.contact.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              Text('${c.contact.relation} · ${c.contact.phone}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      color: rr.textSecondary,
                                      fontSize: 12)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ContactDraft {
  final String name;
  final String phone;
  final String relation;
  const _ContactDraft(
      {required this.name, required this.phone, required this.relation});
}

class _AddContactSheet extends StatefulWidget {
  const _AddContactSheet();
  @override
  State<_AddContactSheet> createState() => _AddContactSheetState();
}

class _AddContactSheetState extends State<_AddContactSheet> {
  final _name = TextEditingController();
  final _phone = TextEditingController(text: '+91');
  String _relation = 'Family';

  static const _relations = [
    'Family',
    'Partner',
    'Friend',
    'Colleague',
    'Other',
  ];

  bool get _valid =>
      _name.text.trim().length >= 2 &&
      RegExp(r'^\+[1-9]\d{1,14}$').hasMatch(_phone.text.trim());

  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Text('Add trusted contact',
                  style: Theme.of(context).textTheme.headlineMedium),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Name'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone (E.164, e.g. +919876543210)',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _relations
                  .map((r) => ChoiceChip(
                        label: Text(r),
                        selected: _relation == r,
                        onSelected: (_) => setState(() => _relation = r),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 6),
            Text(
              'Phone must be in E.164 format (starts with + and country code).',
              style: TextStyle(color: rr.textMuted, fontSize: 11),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _valid
                        ? () => Navigator.of(context).pop(_ContactDraft(
                              name: _name.text.trim(),
                              phone: _phone.text.trim(),
                              relation: _relation,
                            ))
                        : null,
                    child: const Text('Save'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
