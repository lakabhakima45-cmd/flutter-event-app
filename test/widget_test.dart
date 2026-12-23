import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_evenements/event_store.dart';
import 'package:gestion_evenements/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

final now = DateTime(2026, 6, 1, 12);

Event event({String id = 'a', int capacity = 1, int days = 1}) => Event(
      id: id,
      title: 'Test',
      description: '',
      place: 'Paris',
      date: now.add(Duration(days: days)),
      capacity: capacity,
      type: EventType.sport,
    );

Future<EventStore> newStore() async {
  SharedPreferences.setMockInitialValues({'events': '[]'});
  return EventStore(await SharedPreferences.getInstance(), clock: () => now);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final lina = Person(name: 'Lina', email: 'Lina@mail.fr ');
  final sam = Person(name: 'Sam', email: 'sam@mail.fr');

  test('refuse les doublons et les événements complets', () async {
    final store = await newStore();
    await store.save(event(capacity: 2));
    expect(await store.register('a', lina), RegistrationResult.ok);
    expect(await store.register('a', lina),
        RegistrationResult.alreadyRegistered);
    await store.save(event(id: 'b'));
    await store.register('b', lina);
    expect(await store.register('b', sam), RegistrationResult.full);
    await store.unregister('b', lina.email);
    expect(await store.register('b', sam), RegistrationResult.ok);
  });

  test('refuse une inscription à un événement passé', () async {
    final store = await newStore();
    await store.save(event(days: -1));
    expect(await store.register('a', sam), RegistrationResult.past);
    expect(store.past.length, 1);
    expect(store.upcoming, isEmpty);
  });

  test('retrouve les données après un redémarrage', () async {
    final store = await newStore();
    await store.setProfile(lina);
    await store.save(event());
    await store.register('a', lina);
    final reopened =
        EventStore(await SharedPreferences.getInstance(), clock: () => now);
    expect(reopened.me?.email, 'lina@mail.fr');
    expect(reopened.myEvents.single.participants.single.name, 'Lina');
  });

  test('vérifie les e-mails', () {
    expect(isValidEmail('a@b.fr'), isTrue);
    expect(isValidEmail('a@b'), isFalse);
    expect(isValidEmail(''), isFalse);
  });
}
