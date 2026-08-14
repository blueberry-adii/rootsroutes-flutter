import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/itinerary.dart';

/// Bottom sheet that returns a newly-composed [ItineraryActivity], or `null`
/// if the user cancelled.
class AddActivitySheet extends StatefulWidget {
  final DateTime dayDate;
  const AddActivitySheet({super.key, required this.dayDate});

  static Future<ItineraryActivity?> show(BuildContext context, DateTime day) {
    return showModalBottomSheet<ItineraryActivity>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddActivitySheet(dayDate: day),
    );
  }

  @override
  State<AddActivitySheet> createState() => _AddActivitySheetState();
}

class _AddActivitySheetState extends State<AddActivitySheet> {
  final _title = TextEditingController();
  final _subtitle = TextEditingController();
  final _location = TextEditingController();
  final _cost = TextEditingController(text: '0');
  int _durationMinutes = 60;
  TimeOfDay _time = const TimeOfDay(hour: 10, minute: 0);
  ActivityKind _kind = ActivityKind.experience;

  @override
  void dispose() {
    _title.dispose();
    _subtitle.dispose();
    _location.dispose();
    _cost.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  void _submit() {
    if (_title.text.trim().isEmpty) return;
    final at = DateTime(
      widget.dayDate.year,
      widget.dayDate.month,
      widget.dayDate.day,
      _time.hour,
      _time.minute,
    );
    final cost = int.tryParse(_cost.text.replaceAll(RegExp(r'[^\d]'), ''));
    final activity = ItineraryActivity(
      id: const Uuid().v4(),
      kind: _kind,
      title: _title.text.trim(),
      subtitle: _subtitle.text.trim(),
      time: at,
      duration: Duration(minutes: _durationMinutes),
      approxCostInr: cost ?? 0,
      locationName: _location.text.trim().isEmpty ? null : _location.text.trim(),
    );
    Navigator.of(context).pop(activity);
  }

  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scroll) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: ListView(
          controller: scroll,
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 12,
            bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
          ),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: rr.divider,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text('Add activity',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ActivityKind.values
                  .map((k) => ChoiceChip(
                        label: Text(_kindLabel(k)),
                        selected: _kind == k,
                        onSelected: (_) => setState(() => _kind = k),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _subtitle,
              decoration: const InputDecoration(
                  labelText: 'Details (optional)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _location,
              decoration: const InputDecoration(
                labelText: 'Location',
                prefixIcon: Icon(Icons.place_outlined),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _pickTime,
                    borderRadius: BorderRadius.circular(14),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Start time',
                        prefixIcon: Icon(Icons.schedule),
                      ),
                      child: Text(_time.format(context)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _durationMinutes,
                    decoration: const InputDecoration(labelText: 'Duration'),
                    items: const [
                      DropdownMenuItem(value: 15, child: Text('15 min')),
                      DropdownMenuItem(value: 30, child: Text('30 min')),
                      DropdownMenuItem(value: 45, child: Text('45 min')),
                      DropdownMenuItem(value: 60, child: Text('1 hour')),
                      DropdownMenuItem(value: 90, child: Text('1.5 hours')),
                      DropdownMenuItem(value: 120, child: Text('2 hours')),
                      DropdownMenuItem(value: 180, child: Text('3 hours')),
                      DropdownMenuItem(value: 240, child: Text('4 hours')),
                    ],
                    onChanged: (v) =>
                        setState(() => _durationMinutes = v ?? 60),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _cost,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Estimated cost',
                prefixText: '₹ ',
              ),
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
                  child: ElevatedButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.add),
                    label: const Text('Add to itinerary'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _kindLabel(ActivityKind k) => switch (k) {
        ActivityKind.travel => 'Travel',
        ActivityKind.checkIn => 'Check-in',
        ActivityKind.sightsee => 'Sightsee',
        ActivityKind.meal => 'Meal',
        ActivityKind.experience => 'Experience',
        ActivityKind.rest => 'Rest',
      };
}
