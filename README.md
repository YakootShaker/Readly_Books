# Readly

Readly is an Android-only Flutter book discovery, community rating, written review, personal reading-shelf tracker, and per-book Book Club chat application built for the Alexandria National University (ANU) Mobile Programming course project.

## Features

- **Firebase Authentication (`AuthGate` & `AuthScreen`)**: Email/password sign-in and sign-up with `displayName` persistence, plain-English error messages, and clean user-listener teardown on sign-out.
- **Book Discovery & Offline Caching (`Discover`)**: Curated genre browsing (`Fiction`, `Sci-Fi`, `Mystery`, `History`, `Bio`) powered by the keyless Open Library API, cached per-subject in versioned `SharedPreferences` JSON envelopes + `cached_network_image`, with a non-destructive `OfflineBanner` and Retry button.
- **Debounced Live Search**: 450ms debounced Open Library search with sequence-token out-of-order cancellation (`_searchSeq`) and explicit `idle`, `loading`, `empty`, `timeout`, and `offline` + Retry states.
- **Book Details, Shelves & Community Reviews (`BookDetailScreen`)**: Hydrates `/works/{workId}.json` synopses, tracks fixed reading shelves (`Want to Read`, `Reading`, `Finished`) in Cloud Firestore (`users/{uid}/shelves/{workId}`), and supports one editable 1–5 star rating and review per user (`books/{workId}/reviews/{uid}`) with client-computed community averages.
- **Text-Only Profile & Debug Timeout Toggle**: Displays user initials avatar, email, live shelf counts, and an isolated `Simulate timeout (debug)` toggle for live demo verification.
- **Gate 2 Book Club Chat (`BookClubChatTab`)**: Real-time text-only per-book chat room (`books/{workId}/messages`) behind `AppConfig.kEnableBookClubChat`, lazily subscribed only when the chat tab is opened.

## Architecture

```text
lib/
  config/       # AppConfig constants/flags and AppTheme Figma tokens
  models/       # WorkId, AsyncState, BookSummary, BookDetail, ShelfEntry, UserReview, UserProfile, ChatMessage
  services/     # AppLogger, OpenLibraryService, LocalCacheService, AuthService, FirestoreService, ChatService
  providers/    # DebugConfigProvider, AuthProvider, DiscoverProvider, ShelvesProvider, BookDetailProvider, BookChatProvider
  widgets/      # AsyncStateView, BookCard, BookCoverImage, OfflineBanner, StarRatingBar, ReviewTile
  screens/      # AuthGate, AuthScreen, MainShell, BookDetailScreen, BookClubChatTab
```

## Firebase & \$0 Spark-Plan Compliance

- **Firebase Project**: `readly-5c893` (`com.yakootshaker.readly`, `minSdk = 23`).
- **Permanent Security Rules**: Deployed via `firestore.rules` and `firestore.indexes.json` (zero custom composite indexes required).
- **Why Firebase Storage is Not Applicable**: To stay strictly on the card-free \$0 Spark plan (new Firebase Storage buckets require Blaze billing), Readly collects zero user-uploaded binary media or custom profile photos; profile avatars use deterministic initials.
- **API Key Hygiene**: `android/app/google-services.json` and `lib/firebase_options.dart` contain public Android client identifiers only. Restrict the Android API key in Google Cloud Console to package `com.yakootshaker.readly` and your debug/release SHA-1 fingerprints.

## Running Tests & Building the APK

```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release
```

The release APK is generated at `build/app/outputs/flutter-apk/app-release.apk`.
