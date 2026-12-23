import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Enregistré par son nom : ne pas renommer une valeur déjà utilisée.
enum EventType {
  conference('Conférence', Icons.mic_none),
  atelier('Atelier', Icons.build_outlined),
  sport('Sport', Icons.sports_soccer),
  culture('Culture', Icons.palette_outlined),
  soiree('Soirée', Icons.nightlife),
  autre('Autre', Icons.event);

  const EventType(this.label, this.icon);

  final String label;
  final IconData icon;

  static EventType fromName(Object? name) => EventType.values.firstWhere(
        (t) => t.name == name,
        orElse: () => EventType.autre,
      );
}

/// Une personne, identifiée par son e-mail (sans tenir compte des majuscules).
class Person {
  Person({required String name, required String email})
      : name = name.trim(),
        email = email.trim().toLowerCase();

  final String name;
  final String email;

  Map<String, Object?> toJson() => {'name': name, 'email': email};

  factory Person.fromJson(Map<String, dynamic> json) =>
      Person(name: json['name'] as String, email: json['email'] as String);
}

class Event {
  const Event({
    required this.id,
    required this.title,
    required this.description,
    required this.place,
    required this.date,
    required this.capacity,
    required this.type,
    this.participants = const [],
  });

  final String id;
  final String title;
  final String description;
  final String place;
  final DateTime date;
  final int capacity;
  final EventType type;
  final List<Person> participants;

  int get placesLeft => capacity - participants.length;
  bool get isFull => placesLeft <= 0;
  bool isPast(DateTime now) => date.isBefore(now);
  bool hasParticipant(String? email) =>
      participants.any((p) => p.email == email);

  Event withParticipants(List<Person> list) => Event(
        id: id,
        title: title,
        description: description,
        place: place,
        date: date,
        capacity: capacity,
        type: type,
        participants: list,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'place': place,
        'date': date.toIso8601String(),
        'capacity': capacity,
        'type': type.name,
        'participants': [for (final p in participants) p.toJson()],
      };

  factory Event.fromJson(Map<String, dynamic> json) => Event(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        place: json['place'] as String,
        date: DateTime.parse(json['date'] as String),
        capacity: json['capacity'] as int,
        type: EventType.fromName(json['type']),
        participants: [
          for (final p in json['participants'] as List<dynamic>)
            Person.fromJson(p as Map<String, dynamic>),
        ],
      );
}

String formatDate(DateTime date) =>
    DateFormat("EEEE d MMMM yyyy 'à' HH:mm", 'fr_FR').format(date);

String formatPlaces(Event event) {
  if (event.isFull) return 'Complet';
  final left = event.placesLeft;
  return left == 1 ? '1 place restante' : '$left places restantes';
}

bool isValidEmail(String text) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text.trim());
