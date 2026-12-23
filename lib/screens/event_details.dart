import 'package:flutter/material.dart';

import '../event_store.dart';
import '../models.dart';
import 'event_form.dart';
import 'person_dialog.dart';

class EventDetails extends StatelessWidget {
  const EventDetails({super.key, required this.store, required this.eventId});

  final EventStore store;
  final String eventId;

  Future<void> _register(BuildContext context, {required bool me}) async {
    final messenger = ScaffoldMessenger.of(context);
    var person = me ? store.me : null;
    if (person == null) {
      person = await showDialog<Person>(
        context: context,
        builder: (_) =>
            PersonDialog(title: me ? "S'inscrire" : 'Ajouter un participant'),
      );
      if (person == null) return;
      if (me) await store.setProfile(person);
    }
    final result = await store.register(eventId, person);
    final message = switch (result) {
      RegistrationResult.ok => 'Inscription enregistrée pour ${person.name}',
      RegistrationResult.full => "L'événement est complet",
      RegistrationResult.alreadyRegistered => 'Cet e-mail est déjà inscrit',
      RegistrationResult.past => "L'événement est déjà passé",
      RegistrationResult.notFound => "L'événement n'existe plus",
    };
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _delete(BuildContext context, Event event) async {
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Supprimer l'événement ?"),
        content: Text('« ${event.title} » et ses inscriptions '
            'seront supprimés définitivement.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    navigator.pop();
    await store.delete(event.id);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final event = store.byId(eventId);
        // Cas bref entre la suppression et la fermeture de l'écran.
        if (event == null) return const Scaffold();

        final text = Theme.of(context).textTheme;
        final past = event.isPast(store.now);
        final registered = event.hasParticipant(store.me?.email);
        final canRegister = !past && !event.isFull;

        return Scaffold(
          appBar: AppBar(
            title: Text(event.type.label),
            actions: [
              IconButton(
                tooltip: 'Modifier',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => EventForm(store: store, event: event),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Supprimer',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _delete(context, event),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(event.title, style: text.headlineSmall),
              const SizedBox(height: 16),
              _InfoRow(Icons.schedule, formatDate(event.date)),
              _InfoRow(Icons.place_outlined, event.place),
              _InfoRow(
                Icons.group_outlined,
                '${event.participants.length} sur ${event.capacity} inscrits, '
                '${past ? 'terminé' : formatPlaces(event).toLowerCase()}',
              ),
              if (event.description.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(event.description),
              ],
              const SizedBox(height: 24),
              if (registered && !past)
                OutlinedButton(
                  onPressed: () =>
                      store.unregister(event.id, store.me!.email),
                  child: const Text('Annuler mon inscription'),
                )
              else if (!past)
                FilledButton(
                  onPressed:
                      canRegister ? () => _register(context, me: true) : null,
                  child: Text(event.isFull ? 'Complet' : "S'inscrire"),
                ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(child: Text('Participants', style: text.titleMedium)),
                  if (canRegister)
                    TextButton.icon(
                      onPressed: () => _register(context, me: false),
                      icon: const Icon(Icons.person_add_outlined),
                      label: const Text('Ajouter'),
                    ),
                ],
              ),
              if (event.participants.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text("Personne n'est inscrit pour le moment."),
                ),
              for (final person in event.participants)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(person.name),
                  subtitle: Text(person.email),
                  trailing: IconButton(
                    tooltip: 'Retirer ${person.name}',
                    icon: const Icon(Icons.close),
                    onPressed: () => store.unregister(event.id, person.email),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
          ],
        ),
      );
}
