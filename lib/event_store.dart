import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

enum RegistrationResult { ok, full, alreadyRegistered, past, notFound }

/// Contient les événements et prévient les écrans à chaque changement.
/// Tout est enregistré sur l'appareil, au format JSON.
class EventStore extends ChangeNotifier {
  EventStore(this._prefs, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now {
    final profile = _prefs.getString(_profileKey);
    if (profile != null) {
      _me = Person.fromJson(jsonDecode(profile) as Map<String, dynamic>);
    }
    final saved = _prefs.getString(_eventsKey);
    if (saved == null) {
      _events = _examples(_clock());
    } else {
      _events = [
        for (final e in jsonDecode(saved) as List<dynamic>)
          Event.fromJson(e as Map<String, dynamic>),
      ];
    }
  }

  static const _eventsKey = 'events';
  static const _profileKey = 'profile';

  final SharedPreferences _prefs;
  final DateTime Function() _clock;
  List<Event> _events = [];
  Person? _me;

  Person? get me => _me;
  DateTime get now => _clock();

  /// Du plus proche au plus lointain.
  List<Event> get upcoming => _events.where((e) => !e.isPast(now)).toList()
    ..sort((a, b) => a.date.compareTo(b.date));

  /// Du plus récent au plus ancien.
  List<Event> get past => _events.where((e) => e.isPast(now)).toList()
    ..sort((a, b) => b.date.compareTo(a.date));

  List<Event> get myEvents => _events
      .where((e) => _me != null && e.hasParticipant(_me!.email))
      .toList()
    ..sort((a, b) => a.date.compareTo(b.date));

  Event? byId(String id) {
    for (final event in _events) {
      if (event.id == id) return event;
    }
    return null;
  }

  Future<void> setProfile(Person person) async {
    _me = person;
    notifyListeners();
    await _prefs.setString(_profileKey, jsonEncode(person.toJson()));
  }

  /// Ajoute l'événement, ou le remplace si son identifiant existe déjà.
  Future<void> save(Event event) {
    _events = [
      for (final e in _events)
        if (e.id != event.id) e,
      event,
    ];
    return _persist();
  }

  Future<void> delete(String id) {
    _events = _events.where((e) => e.id != id).toList();
    return _persist();
  }

  Future<RegistrationResult> register(String eventId, Person person) async {
    final event = byId(eventId);
    if (event == null) return RegistrationResult.notFound;
    if (event.isPast(now)) return RegistrationResult.past;
    if (event.hasParticipant(person.email)) {
      return RegistrationResult.alreadyRegistered;
    }
    if (event.isFull) return RegistrationResult.full;
    await save(event.withParticipants([...event.participants, person]));
    return RegistrationResult.ok;
  }

  Future<void> unregister(String eventId, String email) async {
    final event = byId(eventId);
    if (event == null) return;
    await save(event.withParticipants(
      event.participants.where((p) => p.email != email).toList(),
    ));
  }

  Future<void> _persist() async {
    notifyListeners();
    await _prefs.setString(
      _eventsKey,
      jsonEncode([for (final e in _events) e.toJson()]),
    );
  }

  /// Exemples fictifs affichés au premier lancement.
  static List<Event> _examples(DateTime now) {
    DateTime inDays(int days, int hour) =>
        DateTime(now.year, now.month, now.day + days, hour);
    return [
      Event(
        id: 'exemple-1',
        title: 'Atelier Flutter débutant',
        description: 'Créer une première application mobile, pas à pas.',
        place: 'Salle B204',
        date: inDays(5, 14),
        capacity: 20,
        type: EventType.atelier,
      ),
      Event(
        id: 'exemple-2',
        title: 'Conférence web et accessibilité',
        description: 'Rendre un site utilisable par tout le monde.',
        place: 'Amphi 1',
        date: inDays(12, 18),
        capacity: 80,
        type: EventType.conference,
      ),
      Event(
        id: 'exemple-3',
        title: 'Tournoi de football',
        description: 'Équipes de cinq, ouvert à tous les niveaux.',
        place: 'Gymnase',
        date: inDays(20, 10),
        capacity: 30,
        type: EventType.sport,
      ),
    ];
  }
}
