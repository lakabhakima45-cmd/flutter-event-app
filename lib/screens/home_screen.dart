import 'package:flutter/material.dart';

import '../event_store.dart';
import '../models.dart';
import 'event_details.dart';
import 'event_form.dart';
import 'person_dialog.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store});

  final EventStore store;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _titles = ['Événements', 'Mes inscriptions', 'Passés'];

  int _tab = 0;
  String _search = '';
  EventType? _type;

  EventStore get _store => widget.store;

  List<Event> _visibleEvents() {
    final source = switch (_tab) {
      0 => _store.upcoming,
      1 => _store.myEvents,
      _ => _store.past,
    };
    if (_tab != 0) return source;
    final query = _search.trim().toLowerCase();
    return source.where((e) {
      final matchesType = _type == null || e.type == _type;
      final matchesText = '${e.title} ${e.place}'.toLowerCase().contains(query);
      return matchesType && matchesText;
    }).toList();
  }

  String _emptyMessage() {
    if (_tab == 1) return "Tu n'es inscrite ou inscrit à aucun événement.";
    if (_tab == 2) return 'Aucun événement passé.';
    if (_search.isNotEmpty || _type != null) {
      return 'Aucun événement ne correspond à ta recherche.';
    }
    return 'Aucun événement à venir. Touche « Créer » pour en ajouter un.';
  }

  Future<void> _editProfile() async {
    final person = await showDialog<Person>(
      context: context,
      builder: (_) => PersonDialog(title: 'Mon profil', initial: _store.me),
    );
    if (person != null) await _store.setProfile(person);
  }

  void _open(Widget screen) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final events = _visibleEvents();
        return Scaffold(
          appBar: AppBar(
            title: Text(_titles[_tab]),
            actions: [
              IconButton(
                tooltip: 'Mon profil',
                icon: const Icon(Icons.person_outline),
                onPressed: _editProfile,
              ),
            ],
          ),
          floatingActionButton: _tab == 0
              ? FloatingActionButton.extended(
                  onPressed: () => _open(EventForm(store: _store)),
                  icon: const Icon(Icons.add),
                  label: const Text('Créer'),
                )
              : null,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.event_outlined),
                label: 'À venir',
              ),
              NavigationDestination(
                icon: Icon(Icons.how_to_reg_outlined),
                label: 'Inscriptions',
              ),
              NavigationDestination(
                icon: Icon(Icons.history),
                label: 'Passés',
              ),
            ],
          ),
          body: Column(
            children: [
              if (_tab == 0) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: TextFormField(
                    initialValue: _search,
                    decoration: const InputDecoration(
                      hintText: 'Rechercher un titre ou un lieu',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (text) => setState(() => _search = text),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final type in EventType.values)
                        FilterChip(
                          label: Text(type.label),
                          selected: _type == type,
                          onSelected: (on) =>
                              setState(() => _type = on ? type : null),
                        ),
                    ],
                  ),
                ),
              ],
              Expanded(
                child: events.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text(
                            _emptyMessage(),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                        itemCount: events.length,
                        itemBuilder: (context, i) => _EventCard(
                          event: events[i],
                          registered: events[i].hasParticipant(_store.me?.email),
                          past: events[i].isPast(_store.now),
                          onTap: () => _open(EventDetails(
                            store: _store,
                            eventId: events[i].id,
                          )),
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.event,
    required this.registered,
    required this.past,
    required this.onTap,
  });

  final Event event;
  final bool registered;
  final bool past;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = [
      if (past) 'Terminé' else formatPlaces(event),
      if (registered) 'Inscription confirmée',
    ].join(', ');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        leading: Icon(event.type.icon),
        title: Text(event.title),
        subtitle: Text('${formatDate(event.date)}\n${event.place}\n$status'),
        isThreeLine: true,
        trailing: registered ? const Icon(Icons.check_circle_outline) : null,
      ),
    );
  }
}
