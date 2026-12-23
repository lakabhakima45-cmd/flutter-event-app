# Gestion d'événements

Application Flutter qui permet de s'inscrire à des événements et de les gérer avec une interface simple.

COLLE TA CAPTURE ICI

## Fonctionnalités

- Voir les événements à venir, chercher par titre ou lieu, filtrer par type
- S'inscrire et annuler son inscription
- Retrouver ses inscriptions et les événements passés
- Créer, modifier et supprimer un événement
- Gérer les participants, avec un nombre de places limité

## Technologies

- Flutter et Dart
- `shared_preferences` pour enregistrer les données sur l'appareil
- `flutter_test` pour les tests

Les données restent sur l'appareil : il n'y a ni serveur ni compte. Les inscriptions ne sont donc pas partagées entre plusieurs téléphones.

## Lancer le projet

Flutter 3.10 ou plus récent est nécessaire.

```bash
flutter pub get
flutter test
flutter run -d chrome
```

## Structure

- `lib/models.dart` : événement, participant, formats
- `lib/event_store.dart` : règles d'inscription et enregistrement
- `lib/screens/` : écrans
- `test/` : tests des règles d'inscription
