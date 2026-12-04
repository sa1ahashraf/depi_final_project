# depi_final_project

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Checkout, returns, and pharmacy reviews

Checkout uses cash on delivery. Orders are created by the trusted
`createCashOnDeliveryOrders` Cloud Function, which validates current medicine
prices and Firestore inventory. The app also uses callable functions for
manual return requests and reviews tied to completed orders. Deploy Cloud
Functions and Firestore rules/indexes through your normal reviewed Firebase
release process; deployment is not performed automatically by the app.

## Medicine catalog configuration

The app can also merge a Firebase Realtime Database `.json` catalog. Provide
its exact HTTPS URL at build/run time; the database URL is not present in the
checked-in Firebase app options:

```powershell
flutter run --dart-define=FIREBASE_DRUGS_JSON_URL=https://YOUR_DATABASE_URL/medicines.json
```

Use the same `--dart-define` when building for deployment. If the URL is omitted
or the request fails, the app continues with the Egyptian drug API and its
supplemental catalog. API prices remain authoritative, and catalog entries
without verified Firestore inventory cannot be purchased.
