# Readly — Technical Project Report

**Course:** ANU Mobile Programming Project  
**Project Name:** Readly (Android-only Flutter Application)  
**Firebase Project:** `readly-5c893` (`com.yakootshaker.readly`, Spark \$0 Plan)

---

## 2(a) Implemented Features & Firebase Storage Non-Applicability

Readly is a book discovery, community rating, written review, personal reading-shelf tracker, and per-book Book Club chat application built with Flutter and Firebase:

1. **Email/Password Authentication (`AuthGate`, `AuthScreen`, `AuthProvider`, `AuthService`)**:
   - Supports Sign In and Sign Up (with `displayName` persistence via `user.updateDisplayName` and `users/{uid}` profile creation).
   - Maps `FirebaseAuthException.code` values (`invalid-credential`, `wrong-password`, `user-not-found`, `email-already-in-use`, `weak-password`, `invalid-email`, `network-request-failed`, `too-many-requests`) to plain-English messages.
   - Cancels all active user Firestore listeners (`ShelvesProvider.clear()`) before `FirebaseAuth.signOut()`.

2. **Book Discovery & Offline Caching (`DiscoverProvider`, `OpenLibraryService`, `LocalCacheService`)**:
   - Fetches curated subjects (`fiction`, `science_fiction`, `mystery`, `history`, `biography`) from `/subjects/{subject}.json?limit=15`.
   - Persists per-subject responses in `SharedPreferences` under a versioned JSON envelope (`schemaVersion: 1`) and caches cover thumbnails via `cached_network_image` (`?default=false` on cover URLs).
   - Preserves cached books alongside a non-destructive `OfflineBanner` and Retry button when offline.

3. **Debounced Live Search & Explicit Error Recovery**:
   - Debounces search input by `450ms` (`AppConfig.kSearchDebounce`) and discards stale out-of-order responses using an incrementing `_searchSeq` token.
   - Renders explicit `idle`, `loading`, `empty`, `timeout`, and `offline` states with Retry actions via `AsyncStateView`.

4. **Book Details, Shelves & Community Reviews (`BookDetailScreen`, `BookDetailProvider`, `ShelvesProvider`)**:
   - Hydrates synopses and subjects from `/works/{workId}.json`.
   - Tracks fixed reading statuses (`Want to Read`, `Reading`, `Finished`) in `users/{uid}/shelves/{workId}` with denormalized metadata so Shelves render offline without calling Open Library.
   - Supports one editable 1–5 star rating and `<= 500` character review per user at `books/{workId}/reviews/{uid}` and computes `averageRating` client-side from `.limit(20)` reviews.

5. **Text-Only Profile & Debug Timeout Toggle**:
   - Displays deterministic initials avatar (`UserProfile.initials`), display name, email, live shelf counts, and an isolated `Simulate timeout (debug)` switch (`DebugConfigProvider`).

6. **Gate 2 Bonus — Per-Book Book Club Chat (`BookClubChatTab`, `BookChatProvider`, `ChatService`)**:
   - Gated by `AppConfig.kEnableBookClubChat = true` inside `BookDetailScreen`.
   - Subscribes lazily when the chat tab opens to `books/{workId}/messages` (`.orderBy('createdAt', descending: true).limit(30)`), handling nullable local `serverTimestamp()` values cleanly.

### Why Firebase Storage Is Not Applicable
To remain strictly within the card-free **\$0 Spark plan** (provisioning a new Firebase Storage bucket requires Blaze billing), Readly collects zero user-uploaded binary media, profile photos, or chat image attachments. Profile avatars are rendered deterministically from user initials.

---

## 2(b) Screen Navigation Flow

```text
AuthGate
 ├── (unauthenticated) ──▶ AuthScreen (Sign In / Sign Up toggle)
 └── (authenticated)   ──▶ MainShell (3-tab NavigationBar)
                             ├── Tab 0: Discover (+ inline Search mode) ──▶ BookDetailScreen
                             ├── Tab 1: Shelves (Want to Read / Reading / Finished) ──▶ BookDetailScreen
                             └── Tab 2: Profile (Initials, Shelf Counts, Debug Timeout, Sign Out)

BookDetailScreen
 ├── Tab 1: Details & Reviews (Cover Hero, Shelf Selector, Synopsis, Rating/Review Form, Community Reviews)
 └── Tab 2: Book Club Chat (Lazy real-time text-only chat room keyed by normalized workId)
```

---

## 2(c) Folder Architecture & State Management

```text
lib/
  config/       app_config.dart, app_theme.dart
  models/       work_id.dart, async_state.dart, book_models.dart, user_models.dart, chat_message.dart
  services/     app_logger.dart, open_library_service.dart, local_cache_service.dart,
                auth_service.dart, firestore_service.dart, chat_service.dart
  providers/    debug_config_provider.dart, auth_provider.dart, discover_provider.dart,
                shelves_provider.dart, book_detail_provider.dart, book_chat_provider.dart
  widgets/      async_state_view.dart, book_card.dart, book_cover_image.dart,
                offline_banner.dart, review_tile.dart, star_rating_bar.dart
  screens/      auth_gate.dart, auth_screen.dart, main_shell.dart,
                book_detail_screen.dart, book_club_chat_tab.dart
```

UI files under `lib/screens/` and `lib/widgets/` interact only with `Provider` (`ChangeNotifier`) controllers in `lib/providers/`, never importing `http`, `cloud_firestore`, `firebase_auth`, or `shared_preferences` directly.

---

## 2(d) Key Code Logic & Security Rules

- **Canonical `WorkId.normalize`**: Strips `/works/` prefixes and enforces `^OL\d+W$` before any Firestore path or route receives a work ID, preventing path-segment bugs.
- **Polymorphic `BookDetail.fromWorkJson`**: Handles Open Library's polymorphic `description` (`String`, `Map['value']`, or `null`) and retains forwarded `BookSummary` metadata to avoid N+1 `/authors/{id}.json` calls.
- **Split-Brain Offline Strategy**: Open Library Discover feeds use versioned `SharedPreferences` JSON (`LocalCacheService`), wiping corrupt or mismatched-version entries safely. Firestore shelves, reviews, and chat rely on Android disk persistence with non-blocking writes (`snapshots(includeMetadataChanges: true)`).
- **Permanent `firestore.rules`**: Deployed to `readly-5c893` (`rules_version = '2'`) enforcing `request.auth != null`, owner-only `users/{uid}` and `shelves/{workId}`, one review per user at `books/{workId}/reviews/{uid}` (`rating` `1..5`, `comment <= 500`), and append-only `books/{workId}/messages/{messageId}` with `createdAt == request.time`.

---

## 2(e) Verification Results

- **Static Analysis (`flutter analyze --no-fatal-infos`)**: `0` errors, `0` warnings.
- **Automated Tests (`flutter test`)**: `15/15` tests passed across:
  - `test/models/book_models_test.dart`
  - `test/services/open_library_service_test.dart`
  - `test/services/local_cache_service_test.dart`
  - `test/widgets/discover_and_error_states_test.dart` (verifies `AsyncStateView` states, `OfflineBanner` + Retry preservation, and zero overflow at `320x568` and `640x360`).
- **Firestore Deployment**: `firebase deploy --only firestore:rules,firestore:indexes --project readly-5c893 --non-interactive` compiled and released permanent rules and indexes.
- **Release Android APK (`flutter build apk --release`)**: Built `build/app/outputs/flutter-apk/app-release.apk` (`52.3MB`) with `INTERNET` permission declared in `android/app/src/main/AndroidManifest.xml`.
