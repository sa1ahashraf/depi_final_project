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

## Paymob checkout setup

Paymob private keys are used only by Firebase Cloud Functions; never add them
to Flutter source or commit them. Configure the backend secrets locally:

```powershell
firebase functions:secrets:set PAYMOB_SECRET_KEY
firebase functions:secrets:set PAYMOB_HMAC_SECRET
firebase deploy --only functions,firestore:rules
```

During deployment, provide the non-secret `PAYMOB_PUBLIC_KEY` parameter when
Firebase prompts for it. The functions use Integration ID `6086649` for cards
and `6090063` for Paymob wallets (including Vodafone Cash). Set the Paymob
transaction-notification webhook to the deployed `paymobWebhook` function URL.
Deploying Cloud Functions requires the Firebase Blaze plan.

Rotate any Paymob secret that was previously placed in client-side source. A
checkout is not considered paid until the signed Paymob webhook confirms it.

Medicine prices are refreshed from the Egyptian drug database in the app and
revalidated by the checkout function. That database does not provide pharmacy
stock: checkout is intentionally rejected unless every item also has a
matching, available document in Firestore `inventory`.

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
