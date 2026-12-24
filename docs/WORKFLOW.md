# Workflow

## Who works here

Conor owns the product. Claude sessions on more than one account do the work,
and they cannot see each other's chats. These documents are the shared memory.

1. Pull before you start and read [PROGRESS.md](PROGRESS.md).
2. Before you stop, update PROGRESS.md: what changed, what is next, what is
   waiting on Conor.
3. Keep one topic in each commit and pull again before you push.
4. This repository is public. Leave out keys, passwords, customer data and
   personal details.

## Set up

The app needs Flutter 3.50.4 or later and, for Android, the Android SDK (platform
36, build tools and the NDK version Flutter asks for). Downloading the SDK
needs access to `dl.google.com`.

```sh
cd app
flutter pub get
dart analyze
flutter test
flutter run            # on a connected phone
flutter run -d chrome  # quick preview; photos are not kept
```

## Build the test APK

```sh
flutter build apk --release
```

The result is `app/build/app/outputs/flutter-apk/app-release.apk`. Put
a copy on the `downloads` branch, which holds only installable files, and give
Conor the `github.com/.../raw/downloads/...` link. Raise `version` in `app/pubspec.yaml` each time you give Conor a new one.

Android only installs an update over an existing copy when both are signed with
the same key. The test key is kept outside the repository, in the original
Claude project's files. A build without `app/android/key.properties` uses that
computer's debug key, so the tester must uninstall the old copy first, which
erases its data.

## Where things are

| File | What it holds |
| --- | --- |
| `app/lib/models.dart` | Company, person, idea, points, thank-yous |
| `app/lib/rules.dart` | Points, levels, badges, savings sums, engagement score |
| `app/lib/metrics.dart` | Figures for the Results screen |
| `app/lib/store.dart` | All data access and every permission check |
| `app/lib/demo_data.dart` | The invented demo company |
| `app/lib/screens/` | One file for each screen |
| `app/test/` | Rule, permission and screen tests |

Screens never check data themselves. They call `LeanStore`, which refuses
anything the person may not do. The server must repeat every one of those
checks, because a changed app could skip them.
