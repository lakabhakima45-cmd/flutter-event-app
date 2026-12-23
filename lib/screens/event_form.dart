import 'package:flutter/material.dart';

import '../event_store.dart';
import '../models.dart';

/// Formulaire de création, ou de modification si [event] est fourni.
class EventForm extends StatefulWidget {
  const EventForm({super.key, required this.store, this.event});

  final EventStore store;
  final Event? event;

  @override
  State<EventForm> createState() => _EventFormState();
}

class _EventFormState extends State<EventForm> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.event?.title ?? '');
  late final _place = TextEditingController(text: widget.event?.place ?? '');
  late final _description =
      TextEditingController(text: widget.event?.description ?? '');
  late final _capacity =
      TextEditingController(text: '${widget.event?.capacity ?? 20}');
  late EventType _type = widget.event?.type ?? EventType.atelier;
  late DateTime _date = widget.event?.date ?? _defaultDate();

  /// Demain à 18 h.
  static DateTime _defaultDate() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + 1, 18);
  }

  @override
  void dispose() {
    _title.dispose();
    _place.dispose();
    _description.dispose();
    _capacity.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final day = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_date),
    );
    if (time == null || !mounted) return;
    setState(() {
      _date = DateTime(day.year, day.month, day.day, time.hour, time.minute);
    });
  }

  String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? 'Ce champ est obligatoire' : null;

  String? _validateCapacity(String? value) {
    final number = int.tryParse((value ?? '').trim());
    if (number == null || number < 1) return 'Entre un nombre de places';
    final registered = widget.event?.participants.length ?? 0;
    if (number < registered) return 'Il y a déjà $registered inscrits';
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final navigator = Navigator.of(context);
    await widget.store.save(Event(
      id: widget.event?.id ?? '${DateTime.now().microsecondsSinceEpoch}',
      title: _title.text.trim(),
      description: _description.text.trim(),
      place: _place.text.trim(),
      date: _date,
      capacity: int.parse(_capacity.text.trim()),
      type: _type,
      participants: widget.event?.participants ?? const [],
    ));
    if (mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 16);
    return Scaffold(
      appBar: AppBar(
        title: Text(
            widget.event == null ? 'Nouvel événement' : "Modifier l'événement"),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Titre',
                border: OutlineInputBorder(),
              ),
              validator: _required,
            ),
            gap,
            TextFormField(
              controller: _place,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Lieu',
                border: OutlineInputBorder(),
              ),
              validator: _required,
            ),
            gap,
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule),
              title: Text(formatDate(_date)),
              trailing: const Text('Changer'),
              onTap: _pickDate,
            ),
            gap,
            TextFormField(
              controller: _capacity,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Nombre de places',
                border: OutlineInputBorder(),
              ),
              validator: _validateCapacity,
            ),
            gap,
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final type in EventType.values)
                  ChoiceChip(
                    label: Text(type.label),
                    selected: _type == type,
                    onSelected: (_) => setState(() => _type = type),
                  ),
              ],
            ),
            gap,
            TextFormField(
              controller: _description,
              minLines: 3,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Description (facultatif)',
                border: OutlineInputBorder(),
              ),
            ),
            gap,
            FilledButton(onPressed: _save, child: const Text('Enregistrer')),
          ],
        ),
      ),
    );
  }
}
