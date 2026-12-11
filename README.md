# sortix
Sortix - Amigo secreto

## Firestore rules

The security rules live in `backend/firestore.rules` and the indexes in `backend/firestore.indexes.json` (section 12 of `docs/SPEC.md`). Every rules change comes with tests.

Run the rules tests on the Firestore emulator (needs Node.js 24.12 or later and Java 21 or later):

```sh
cd backend/rules-tests
npm ci
npm test
```

`npm test` starts the emulator with the demo project `demo-sortix`, so it never touches the real Firebase project. The same tests run on GitHub Actions (`.github/workflows/checks.yml`).

Deploy the rules and indexes (Firebase CLI signed in to the account that owns project `sortix-b7d7a`):

```sh
npx firebase-tools deploy --only firestore
```

## Icons

The app and the website use [Lucide](https://lucide.dev) icons (license in `THIRD_PARTY_NOTICES.md`). In the app they are custom SF Symbols, generated from a pinned Lucide version:

```sh
scripts/generate-lucide-symbols.sh
```

To add an icon, add its Lucide name to `scripts/generate-lucide-symbols.swift`, run the script and add a case to `IconToken`.
