# Readly

*   **Author:** YakootShaker
*   **Status:** Proposed
*   **Date:** 2026-12-14

--------------------------------------------------------------------------------

## Overview

Readly is a solo, Android-only Flutter mobile application built as a compact book discovery, community rating, review, and reading-shelf tracker ("mini-IMDb for books") for the Alexandria National University (ANU) Mobile Programming course project (`ANU Mobile Programming Project Guidelines.pdf`). It runs on Firebase project `readly-5c893` (`yakoot537@gmail.com`) under a strict **\$0 Spark-plan budget** (no billing card and no Firebase Storage), pairing Firebase Authentication and Cloud Firestore with the free keyless Open Library API.

The design scopes a one-night solo build around four required course deliverables: a public GitHub repository with incremental commits, a Technical Project Report PDF, a live demo under 5 minutes, and an installable Android `.apk`. Core features cover email/password sign-in and sign-up, cached book discovery that remains readable offline, debounced live search with explicit error and Retry states, book details with community star ratings and written reviews, fixed personal reading shelves, and a text-only user profile. A per-book text-only real-time Book Club chat room is isolated as a Gate 2 bonus feature built only after all core features, tests, `.apk` verification, and report drafts pass.

## The Problem

Readers looking up books on mobile often switch between a search site to read synopses and separate note or list apps to track what they plan to read, what they rated, and what other readers wrote. For this course project, building a unified book reference app solo in a single night introduces four specific pressures:

1. **Rubric Completeness Under a One-Night Solo Timeline:** The course guidelines mandate 3–4+ connected responsive screens with subtle animations, modular folders (`lib/models/`, `lib/services/`, `lib/screens/`, `lib/widgets/`), clean state management, full Firebase integration, a substantial live API parsed into typed Dart `fromJson` models, explicit loading/empty/timeout/offline handling with Retry actions, automated test evidence in the report, and a 5-minute live demo. Too many screens or high-boilerplate frameworks would leave core flows, release `.apk` verification, or the report unfinished.
2. **Strict \$0 Spark-Plan Constraints:** Creating a new Firebase Storage bucket or deploying Cloud Functions requires a Blaze billing account. Because no billing card will be linked, the app must rely strictly on Firebase Authentication and Cloud Firestore (justifying Storage non-applicability under the rubric's *"where applicable"* wording by eliminating all user file uploads) and compute community star averages without server functions.
3. **External API Inconsistency & Offline Contradictions:** Keyless Open Library responses return slash-containing Work IDs (`/works/OL45804W`) that break Firestore document paths, polymorphic `description` fields, missing cover metadata unless `?default=false` is appended, and strict rate limits without `User-Agent` headers. Meanwhile, Cloud Firestore caches reads and queues writes silently offline, whereas the demo requires both offline Home book viewing and explicit offline/timeout Retry recovery.
4. **Weeks 13–14 Survival & Public Repo Hygiene:** Default Firestore Test Mode rules expire after 30 days—before project defenses—and release Android `.apk` builds drop network access if `INTERNET` permission is missing from the main manifest.

## Goals

*   Deliver a responsive, 3–4 screen Android-only Flutter core app (`AuthScreen`, a 3-tab `MainShell` [Discover + inline Search, Shelves, Profile], and `BookDetailScreen`) organized into `lib/models/`, `lib/services/`, `lib/providers/`, `lib/screens/`, and `lib/widgets/` with `Provider` (`ChangeNotifier`), `Hero` cover transitions, `AnimatedSwitcher` state transitions, and zero layout overflows on narrow (320dp) or landscape viewports.
*   Implement complete Firebase Authentication (sign-in, sign-up setting `displayName`, plain-English error messages, clean `signOut` listener teardown) and Cloud Firestore persistence (`users/{uid}/shelves/{workId}` and `books/{workId}/reviews/{uid}`) protected by permanent custom `firestore.rules` that stay active through Weeks 13–14 at \$0 on `readly-5c893`.
*   Integrate multiple Open Library endpoints (`/subjects/{subject}.json`, `/search.json`, `/works/{workId}.json`, and cover URLs via numeric `coverId` with `?default=false`) using canonical `WorkId` normalization, defensive `fromJson` parsing, `User-Agent` headers, and 400–500ms search debouncing.
*   Support offline viewing of cached Home/Discover books (via versioned `SharedPreferences` JSON + `cached_network_image`) paired with a non-destructive offline banner and Retry button, while proving explicit `loading`, `empty`, `timeout`, and `offline` + Retry UI states through both `MockClient` automated tests and an isolated debug/demo timeout toggle.
*   Produce all four deliverables: a clean public GitHub repository with incremental milestone commits and no leaked private keys, a 5-part Technical Project Report PDF with test outputs, a scripted demo under 5 minutes, and a verified `--release` Android `.apk`.
*   Gate 2 Bonus (only after Gate 1 deliverables are complete and verified): ship an isolated, text-only real-time Book Club chat room per book keyed by normalized `workId`.

## Non-Goals

*   **On-device ML book preference predictions** (TFLite / ML Kit): explicitly deferred until after core and chat deliverables are finished.
*   **Firebase Storage, user avatar uploads, image sharing in chat, or base64 image blobs in Firestore**: excluded to maintain card-free \$0 Spark compliance and avoid Firestore size/quota limits.
*   **iOS, Web, or Desktop targets**: Android-only for this build.
*   **Custom user-created shelf names or lists**: reading status is fixed to three statuses (`Want to Read`, `Reading`, `Finished`).
*   **Email-verification blocking gates, `Bloc`, `build_runner` codegen (`freezed`/`riverpod_generator`), and local SQLite/Hive databases**: excluded to avoid single-night build friction and live-demo stalls.
*   **Client-side `runTransaction` aggregate rating counters (`book_stats`)**: excluded because Firestore transactions fail offline and add counter-drift risk without Cloud Functions.

## Open Questions

None — HTTP client (`package:http`), Gate 2 chat placement (in-screen tab inside `BookDetailScreen`), and Discover curated subjects (`fiction`, `science_fiction`, `mystery`, `history`, `biography`) are locked in the Technical Plan below.

## Critical User Journeys (CUJs)

### CUJ 1: Account Sign-Up, Sign-In, and Clean Sign-Out

*   **Given**: The app launches unauthenticated on an Android device with internet access and `AuthGate` listens to `FirebaseAuth.authStateChanges()`.
*   **When**: A new user opens `AuthScreen`, switches to Sign Up, enters a display name, email, and password, and submits; later, from the Profile view, the user taps Sign Out.
*   **Then**: Firebase Auth creates the account, sets `user.displayName`, navigates into `MainShell`, maps any Auth errors (such as wrong password or email in use) to plain-English messages without hanging spinners, and on Sign Out cancels all active user Firestore listeners before returning to `AuthScreen` so a second account sign-in sees zero stale data.

### CUJ 2: Browse Curated Books Online and Offline (Cached Home + Banner + Retry)

*   **Given**: An authenticated user lands on the Discover tab of `MainShell`.
*   **When**: Online, the user selects a curated subject chip or pulls to refresh; later, the device enters Airplane Mode (offline) and reopens the app or taps the offline banner's Retry button.
*   **Then**: Online fetches render typed `BookSummary` cards with cached cover images (`cached_network_image`) and save the response envelope to `SharedPreferences`; when offline with existing cache, the cached Home books stay visible with a persistent offline banner and Retry button (keeping cached cards visible if Retry fails); when offline with an empty cache (fresh install), a full-screen offline state with Retry is displayed.

### CUJ 3: Live Book Search and Explicit Error Recovery (Loading, Empty, Timeout, Offline + Retry)

*   **Given**: The user switches Discover into live Search mode on `MainShell`.
*   **When**: The user types a query (`>= 2` characters, debounced 400–500ms) under four conditions: normal network, unmatched gibberish query, Airplane Mode, or active debug/demo timeout toggle (or slow network exceeding the 8–10s HTTP timeout).
*   **Then**: The UI transitions cleanly through loading state to results (normal), an explicit empty-state message (`"No books found..."`), an explicit offline error card with Retry, or an explicit timeout error card with Retry, discarding any superseded out-of-order responses and keeping the initial blank query state distinct (`idle`) from an empty search result.

### CUJ 4: View Book Details, Rate/Review a Book, and Set Shelf Status

*   **Given**: The user taps any book card from Discover, Search, or Shelves (passing normalized `workId` and summary metadata into `BookDetailScreen`).
*   **When**: Online, `BookDetailScreen` hydrates the full work description from `/works/{workId}.json`, streams up to 20 reviews from `books/{workId}/reviews/{uid}`, and the user selects a shelf status (`Want to Read`, `Reading`, `Finished`) or submits/updates a 1–5 star rating and review text. Offline, the user taps a cached book from Discover or Shelves.
*   **Then**: Online, the book's synopsis, client-computed community average rating (`"No ratings yet"` when count is 0), and reviews render without N+1 author API calls; one editable review per user saves at `books/{workId}/reviews/{uid}` and shelf selection saves with minimal denormalized metadata at `users/{uid}/shelves/{workId}`; offline, forwarded/cached summary metadata and cached Firestore reviews remain readable with a clear offline notice and non-blocking write feedback.

### CUJ 5: Manage Personal Reading Shelves and View Text-Only Profile Metrics

*   **Given**: An authenticated user switches to the Shelves and Profile views inside `MainShell`.
*   **When**: The user filters saved books across `Want to Read`, `Reading`, and `Finished` tabs, removes a book or opens it in `BookDetailScreen`, and inspects Profile.
*   **Then**: Shelves render saved books directly from Firestore snapshot metadata (including offline via Firestore persistence without hitting Open Library API), and Profile displays the user's display name, email, deterministic initials/vector avatar (zero image-upload UI), live shelf counts per status, the isolated debug/demo timeout toggle, and Sign Out.

### CUJ 6 (Gate 2 Bonus): Per-Book Real-Time Text-Only Book Club Chat

*   **Given**: Gate 1 core features, automated tests, release `.apk`, and report draft are verified, and an authenticated user opens `BookDetailScreen`.
*   **When**: The user opens the book's Book Club chat room (keyed by normalized `workId`), views the latest 30 messages (`.orderBy('createdAt', descending: true).limit(30)` rendered via `ListView.builder(reverse: true)`), and sends a non-empty text message (`<= 500` characters).
*   **Then**: Messages stream in real time from `books/{workId}/messages`, nullable `createdAt` values from local `serverTimestamp()` snapshots render cleanly without crashes, no image/file picker controls appear, and the send button locks during submission to prevent duplicate sends.

## Technical Plan (Architecture)

### 1. Layered Modular Structure and Data Flow

Readly organizes all Dart code under the four required rubric folders plus `lib/providers/` for `Provider` (`ChangeNotifier`) state controllers:

*   `lib/models/`: Immutable domain classes (`BookSummary`, `BookDetail`, `UserReview`, `ShelfEntry`, `UserProfile`, `ChatMessage`), `WorkId` normalizer, `AsyncState<T>` / `FailureKind`, and defensive `fromJson` / `fromMap` parsers.
*   `lib/services/`: IO and platform adapters (`AuthService`, `OpenLibraryService`, `FirestoreService`, `LocalCacheService`, `AppLogger`, and Gate 2 `ChatService`).
*   `lib/providers/`: State controllers (`AuthProvider`, `DiscoverProvider`, `BookDetailProvider`, `ShelvesProvider`, `DebugConfigProvider`, and Gate 2 `BookChatProvider`).
*   `lib/screens/`: Top-level screens (`AuthGate`, `AuthScreen`, `MainShell`, `BookDetailScreen`, plus isolated `BookClubChatTab`).
*   `lib/widgets/`: Reusable responsive components (`AsyncStateView`, `BookCard`, `BookCoverImage`, `OfflineBanner`, `StarRatingBar`, `ReviewTile`).

**Layering Invariant:** Files under `lib/screens/` and `lib/widgets/` never import `package:http`, `cloud_firestore`, `firebase_auth`, or `shared_preferences` directly. All UI state updates flow through `lib/providers/` into `lib/services/`.

```text
+-------------------------------------------------------------------------+
| UI Layer (lib/screens/, lib/widgets/)                                   |
|  AuthGate -> AuthScreen | MainShell (Discover/Search, Shelves, Profile) |
|                        -> BookDetailScreen [Tab 1: Details & Reviews |  |
|                                             Tab 2: BookClubChatTab]     |
+------------------------------------+------------------------------------+
                                     | Provider (ChangeNotifier)
+------------------------------------v------------------------------------+
| State Layer (lib/providers/)                                            |
|  AuthProvider | DiscoverProvider | BookDetailProvider | ShelvesProvider |
|  DebugConfigProvider | Gate 2: BookChatProvider                         |
+--------+------------------+-------------------+-------------------------+
         |                  |                   |
+--------v-------+  +-------v--------+  +-------v-------------------------+
| AuthService    |  | OpenLibrary    |  | FirestoreService / ChatService  |
| (FirebaseAuth) |  | Service (http) |  | (Cloud Firestore + Persistence) |
+----------------+  +-------+--------+  +----------------+----------------+
                            |                            |
                    +-------v--------+                   |
                    | LocalCache     |                   |
                    | Service        |                   |
                    | (SharedPrefs + |                   |
                    |  Image Cache)  |                   |
                    +----------------+                   |
                            |                            |
                    +-------v----------------------------v----------------+
                    | Backends & Storage (Android Device + $0 Spark)      |
                    |  Open Library REST API | Firebase Auth | Firestore  |
                    +-----------------------------------------------------+
```

### 2. Open Library API Integration (`OpenLibraryService` via `package:http`)

`OpenLibraryService` accepts an injected `http.Client` so unit and widget tests can pass `MockClient` from `package:http/testing.dart` without touching the network. All requests pass through one central `_getJson(Uri uri)` helper that enforces:

1.  **Identification Header:** Sends `User-Agent: Readly/1.0 (yakoot537@gmail.com)` on every request to avoid Open Library anonymous throttling.
2.  **Deterministic Timeout & Demo Toggle:** Checks `DebugConfigProvider.simulateTimeout` before issuing network IO (throwing `TimeoutException` immediately when toggled on for the 5-minute demo), and enforces an 8-second timeout on every HTTP call.
3.  **Uniform Failure Mapping:** Maps network/socket exceptions (`SocketException`, `ClientException`) to `FailureKind.offline`, `TimeoutException` to `FailureKind.timeout`, HTTP `429` to `FailureKind.rateLimited`, HTTP `>= 500` or unexpected status codes to `FailureKind.server`, `FormatException` / `TypeError` to `FailureKind.malformed`, and empty lists to `FailureKind.empty`.

**Endpoints and Payload Mapping:**

*   **Discover Curated Subjects:** `GET https://openlibrary.org/subjects/{subject}.json?limit=15` across fixed subjects `['fiction', 'science_fiction', 'mystery', 'history', 'biography']`. Parsed by `BookSummary.fromSubjectJson` (`works[]`, `key`, `title`, `authors[].name`, `cover_id`, `first_publish_year`).
*   **Live Search:** `GET https://openlibrary.org/search.json?q={encodedQuery}&fields=key,title,author_name,first_publish_year,cover_i,edition_count,ratings_average&limit=15`. Search input is debounced by 450ms, requires at least 2 trimmed characters, and tracks an incrementing `_searchSeq` token in `DiscoverProvider` so any late out-of-order response from an earlier query is discarded. Blank input keeps the UI in `idle` state rather than `empty`.
*   **Book Details Hydration:** `GET https://openlibrary.org/works/{workId}.json`. Parsed by `BookDetail.fromWorkJson` while keeping the `BookSummary` forwarded from Discover, Search, or Shelves for `title`, `authorNames`, and `coverId` (eliminating N+1 `/authors/{id}.json` calls).
*   **Cover Images:** Built only when `coverId != null && coverId > 0` as `https://covers.openlibrary.org/b/id/{coverId}-M.jpg?default=false` so missing covers return HTTP `404` instead of a 1x1 transparent GIF. Rendered strictly via `BookCoverImage` (`cached_network_image` + deterministic book fallback card on `404` or offline miss).

**Canonical `WorkId` and Polymorphic Parsing:**

*   `WorkId.normalize(raw)` strips any `/works/` prefix (`"/works/OL45804W" -> "OL45804W"`), validates against `^OL\d+W$`, and rejects strings containing `/`. Every model factory enforces normalization before any Firestore path or route receives the ID.
*   `BookDetail.fromWorkJson` parses polymorphic `description` safely (`String` directly, `Map` via `map['value']`, or `null` -> fallback `"No description available"`), makes `authorNames`, `firstPublishYear`, `coverId`, and `subjects` nullable with safe UI defaults, and coerces Open Library ratings via `num?.toDouble()`.

### 3. Firebase Auth, Firestore Schema, and Security Rules (`readly-5c893`, \$0 Spark)

Firebase Auth and Cloud Firestore run on the Spark free tier (`readly-5c893`) with zero Firebase Storage and zero Cloud Functions.

**Authentication Lifecycle (`AuthService` + `AuthProvider`):**

*   `AuthGate` listens to `FirebaseAuth.authStateChanges()`.
*   Sign-up runs `createUserWithEmailAndPassword`, calls `user.updateDisplayName(name)`, writes the initial `users/{uid}` profile document, and avoids email-verification blocking gates during the demo.
*   `AuthService` maps `FirebaseAuthException.code` (`invalid-credential`, `user-not-found`, `wrong-password`, `email-already-in-use`, `weak-password`, `network-request-failed`) into plain-English messages.
*   `signOut()` cancels active user Firestore stream subscriptions in `ShelvesProvider` and clears user-scoped memory before calling `FirebaseAuth.instance.signOut()`, preventing cross-account listener leaks or `permission-denied` errors.

**Firestore Data Model (Zero Composite Indexes Required):**

*   `users/{uid}`: `{ displayName: String, email: String, avatarPresetId: String, photoUrl: String? (null), createdAt: Timestamp }`.
*   `users/{uid}/shelves/{workId}`: `{ workId: String, title: String, authorNames: List<String>, coverId: int?, firstPublishYear: int?, status: String ('want_to_read' | 'reading' | 'finished'), schemaVersion: 1, updatedAt: Timestamp }`. Minimal snapshot fields let the Shelves tab render offline and open `BookDetailScreen` without calling Open Library.
*   `books/{workId}/reviews/{uid}`: `{ uid: String, authorName: String, rating: int (1..5), comment: String (<= 500 chars), updatedAt: Timestamp }`. Keying by `{uid}` enforces one editable review per user per book and makes retries idempotent. `BookDetailProvider` streams `.orderBy('updatedAt', descending: true).limit(20)` and computes community `avgRating` and `ratingCount` in-memory on `BookDetailScreen` (displaying `"No ratings yet"` when `ratingCount == 0`).
*   `books/{workId}/messages/{messageId}` (Gate 2 Bonus): `{ authorId: String, authorName: String, text: String (1..500 chars), createdAt: Timestamp? }`. Queried with `.orderBy('createdAt', descending: true).limit(30)`. `ChatMessage.fromDoc` treats `createdAt` as nullable because `FieldValue.serverTimestamp()` emits `null` on the initial local cache snapshot.

**Permanent `firestore.rules`:**

Deployed to `readly-5c893` before seeding demo data or cutting a release `.apk` (never relying on 30-day Test Mode that expires before Weeks 13–14 defenses):

*   Requires `request.auth != null` on all reads and writes.
*   `users/{uid}` and `users/{uid}/shelves/{workId}`: readable and writable only when `request.auth.uid == uid`; shelf status must be in `['want_to_read', 'reading', 'finished']`.
*   `books/{workId}/reviews/{uid}`: readable by any signed-in user; create/update allowed only when `request.auth.uid == uid`, `request.resource.data.uid == uid`, `rating is int && rating >= 1 && rating <= 5`, and `comment is string && comment.size() <= 500`; delete allowed only when `request.auth.uid == uid`.
*   `books/{workId}/messages/{messageId}` (Gate 2): readable by any signed-in user; create allowed only when `request.resource.data.authorId == request.auth.uid`, trimmed `text.size() >= 1 && text.size() <= 500`, and `request.resource.data.createdAt == request.time`; updates and deletes disallowed.

### 4. Offline Caching and Split-Brain Error Handling

Because Cloud Firestore on Android enables disk persistence by default while Open Library HTTP requests have no built-in cache, the two layers follow separate rules:

*   **Open Library Discover Cache (`LocalCacheService`):** Stores the last successful Discover feed per subject inside `SharedPreferences` under a versioned envelope `{"schemaVersion": 1, "cachedAt": "<iso8601>", "subject": "<subject>", "items": [...]}`. On schema version mismatch or corrupt JSON, `LocalCacheService` wipes that entry cleanly instead of throwing on startup.
*   **Non-Destructive Discover Offline UX:** When opening Discover offline (or when banner Retry fails), cached `BookSummary` items stay visible alongside `OfflineBanner` + Retry button (with cover thumbnails served by `cached_network_image` or `BookCoverImage`'s placeholder). Only a cold-start offline launch with no cached envelope renders the full-screen `AsyncStateView` offline + Retry layout.
*   **Explicit Live Search Error States:** Live Search never reads from Home cache; `SocketException`, `TimeoutException`, empty arrays, and HTTP errors map directly to `AsyncStateView` with a Retry button.
*   **Non-Blocking Firestore Writes:** Shelf toggles and review/chat submissions avoid `runTransaction` (which fails offline) and never lock submit spinners waiting for server acknowledgment while offline. Listeners inspect `snapshot.metadata.isFromCache` and `hasPendingWrites` to display subtle sync status (`"Saved offline — syncing when connected"`), and submit buttons use an in-flight `_isSubmitting` guard (plus a 1-second cooldown on chat sends).

### 5. Navigation, Gate 2 Tab Isolation, Responsiveness, and Animations

*   **3–4 Screen Topology:**
    1.  `AuthGate` -> `AuthScreen` (Email/Password sign-in and sign-up toggle, display name field on sign-up, `SingleChildScrollView` + `SafeArea`).
    2.  `MainShell` (3-tab `NavigationBar`: **Discover** with genre chips + inline Search toggle; **Shelves** with 3 status filter tabs; **Profile** with display name, email, deterministic initials avatar, live shelf counts, Debug Timeout simulation switch, and Sign Out — zero image-picker controls).
    3.  `BookDetailScreen` (receives normalized `workId` and `BookSummary`).
*   **Gate 2 In-Screen Tab Isolation:** Controlled by the `kEnableBookClubChat` feature flag. When `false`, `BookDetailScreen` renders `Details & Reviews` directly without a tab header. When `true`, `BookDetailScreen` shows a 2-tab header (`Details & Reviews` | `Book Club Chat`). `BookClubChatTab` mounts lazily and subscribes to `books/{workId}/messages` only after the user opens Tab 2, avoiding wasted Spark reads when browsing details. Tab 1 uses `SingleChildScrollView`, while Tab 2 uses `Column` -> `Expanded(ListView.builder(reverse: true))` + `SafeArea` composer under `Scaffold(resizeToAvoidBottomInset: true)` so the Android soft keyboard never triggers `RenderFlex overflow`.
*   **Responsiveness & Subtle Animations:** Uses `LayoutBuilder` to switch Discover grids between 1–2 columns across narrow phones (`320dp`) and landscape/tablets, `Expanded`/`Flexible` + `maxLines` + `TextOverflow.ellipsis` on all book titles and authors, `Hero` tags keyed by `workId` on book cover images, and `AnimatedSwitcher` for loading/error/content transitions.

## Alternatives Considered

### Alternative A: On-Device ML Book Preference Predictions (TFLite / Google ML Kit)

*   **Pros:** Directly targets Bonus #4 ("On-Device AI / Machine Learning") in the ANU rubric and adds personalized book ranking based on past user ratings.
*   **Cons:** Requires bundling and validating `.tflite` native Android dependencies, resolving inconsistent or missing external book metadata features, and handling cold-start accounts with zero or minimal ratings during a 5-minute live demo under a one-night solo schedule.
*   **Reason for Rejection:** Rejected by author: deferred until after the core app and Gate 2 Book Club chat are complete so one-night delivery focuses on mandatory rubric requirements without native build instability.

### Alternative B: Firebase Storage (Blaze Plan) or Firestore Base64 Blobs for Avatars and Chat Images

*   **Pros:** Enables custom profile photo uploads and image sharing inside Book Club chat rooms, covering Firebase Storage explicitly as a third active Firebase product.
*   **Cons:** Provisioning a new Firebase Storage bucket now requires upgrading to the pay-as-you-go Blaze plan (attaching a billing card, which conflicts with the strict card-free \$0 rule). Storing base64-encoded images inside Firestore documents bypasses Storage limits only by hitting Firestore's 1 MiB document ceiling and burning through Spark's 50,000 reads/day and 10 GiB/month egress caps.
*   **Reason for Rejection:** Rejected by author: zero user-uploaded binary media keeps the project strictly on the card-free \$0 Spark plan while satisfying the rubric's *"Firebase Storage for media/file handling where applicable"* clause.

### Alternative C: Google Books API Instead of Open Library API

*   **Pros:** Cleaner single-endpoint volume responses containing descriptions, ratings, and thumbnails without Open Library's polymorphic `description` shapes or `/works/` prefix splitting.
*   **Cons:** Requires managing an API key with daily request quota caps and key-restriction setup, and mixes edition-level `volumeId` identifiers across editions of the same book, fragmenting Firestore reviews, shelves, and Book Club chat rooms.
*   **Reason for Rejection:** Rejected by author: Open Library offers keyless zero-billing access and canonical Work IDs (`OL...W`) across subjects, search, and work details once `WorkId` normalization and defensive `fromJson` factories are applied.

### Alternative D: 6 Standalone Core Screens Plus Separate `BookClubChatScreen` Route

*   **Pros:** Gives Search, Profile, and Book Club chat dedicated full-screen routes without combining tab navigation inside `MainShell` or `BookDetailScreen`.
*   **Cons:** Adds extra routes, parameter passing, and navigation boilerplate across a one-night solo build, makes a 5-minute live demo harder to pace across seven separate screens, and opens an extra screen route for Gate 2 chat instead of keeping all core and bonus book views under `BookDetailScreen`.
*   **Reason for Rejection:** Rejected by author: consolidated into 3–4 screens (`AuthScreen`, 3-tab `MainShell`, and `BookDetailScreen` hosting the lazy in-screen `BookClubChatTab`) to meet the rubric's 3–4 screen requirement cleanly within 5 minutes.

### Alternative E: `Bloc` or Code-Generated `Riverpod` (`build_runner`) Instead of `Provider`

*   **Pros:** `Bloc` enforces strict event/state immutability, and `riverpod_generator` removes manual provider wiring while eliminating `BuildContext` coupling.
*   **Cons:** `Bloc` requires separate event, state, and bloc classes per screen—slowing a single-night solo build—while code-generated `Riverpod` adds `build_runner` watch/regeneration steps and generated code noise when writing Report Sections 2(c) and 2(d).
*   **Reason for Rejection:** Rejected by author: `Provider` (`ChangeNotifier`) provides minimal boilerplate, zero code-generation overhead, and readable state classes to document in the Technical Project Report.

### Alternative F: `package:dio` Instead of `package:http`

*   **Pros:** Built-in timeout options, default request headers, `CancelToken` socket cancellation for rapid search typing, and an interceptor hook for logging and timeout simulation.
*   **Cons:** Introduces a heavier HTTP client dependency, requires mapping `DioExceptionType` variants accurately, and requires custom mock-adapter wiring instead of Dart's built-in `MockClient`.
*   **Reason for Rejection:** Rejected by author: `package:http` wrapped inside `OpenLibraryService` with explicit `.timeout(Duration(seconds: 8))`, sequence-token cancellation (`_searchSeq`), and `MockClient` from `package:http/testing.dart` keeps dependencies and test setup minimal.

### Alternative G: Local `sqflite`/`Hive` Cache and Client-Side `runTransaction` Rating Counters (`book_stats`)

*   **Pros:** Structured local SQL/box tables support complex offline queries, and a `book_stats/{workId}` document read gives an instant community average rating without scanning `reviews`.
*   **Cons:** `sqflite` and `Hive` duplicate Firestore's built-in Android offline disk cache for shelves and reviews while adding table schemas or type adapters just to cache 15 Discover items. Meanwhile, without Blaze Cloud Functions, client `runTransaction` updates fail offline (causing submit spinners/errors in Airplane Mode) and risk counter drift on partial writes.
*   **Reason for Rejection:** Rejected by author: reusing Firestore offline persistence for user shelves/reviews, storing Discover feeds in versioned `SharedPreferences` JSON + `cached_network_image`, and computing `avgRating` client-side on `BookDetailScreen` from up to `.limit(20)` reviews eliminates local DB schemas and offline transaction failures.

--------------------------------------------------------------------------------

## Non-Functional Requirements

### Security & Privacy

*   **Permanent Rules & Key Hygiene:** `firestore.rules` is checked into the repository and deployed before testing. `.gitignore` strictly excludes `build/`, `.dart_tool/`, `.env`, `*.jks`, `*.keystore`, `android/key.properties`, and any Firebase Admin SDK `*service-account*.json` files. Client Firebase config (`google-services.json` / `firebase_options.dart`) holds public app identifiers only and is paired with Google Cloud Console Android API key restrictions (package name + debug/release SHA-1 fingerprints).
*   **Zero User Binary Media:** No user images, avatars, or files are collected or uploaded, documenting clearly in `README.md` and the Technical Project Report why Firebase Storage is non-applicable under the \$0 Spark limit.

### Performance, Quotas & Observability

*   **Spark Free-Tier Guardrails:** Stay well inside Firestore Spark caps (50,000 reads/day, 20,000 writes/day, 1 GiB storage) by omitting Firestore community averages on list cards, bounding detail review streams to `.limit(20)`, bounding Gate 2 chat streams to `.limit(30)`, lazy-subscribing `BookClubChatTab` only when Tab 2 is selected, and caching Home API feeds in `SharedPreferences`.
*   **Crash & Structured Diagnostics:** `main.dart` wires `FlutterError.onError` and `PlatformDispatcher.instance.onError` to `AppLogger`, which records timestamp, screen/action, endpoint or Firestore path, latency (ms), HTTP status or `FirebaseException.code`, and `isFromCache` flags so permission denials, rate limits, and offline errors remain clearly separated in logs and Report Section 2(e).

### Release Packaging & Rollback

*   **Android Release APK Readiness:** `<uses-permission android:name="android.permission.INTERNET"/>` is declared explicitly in `android/app/src/main/AndroidManifest.xml` from Milestone 0. Verification requires uninstalling any debug build before installing `flutter build apk --release` on an Android device (preventing `INSTALL_FAILED_UPDATE_INCOMPATIBLE`) and testing online + Airplane Mode behavior end-to-end.
*   **Gate 2 Rollback:** Because Gate 2 chat lives in isolated `ChatService`, `BookChatProvider`, and `BookClubChatTab` files gated by `kEnableBookClubChat`, setting `kEnableBookClubChat` to `false` cleanly removes all chat UI and Firestore chat reads without modifying any core screen or data model.

--------------------------------------------------------------------------------

### Additional Resources

*   Course Guidelines: `ANU Mobile Programming Project Guidelines.pdf` (`d:\coding\Readly\ANU Mobile Programming Project Guidelines.pdf`)
*   Ideation Brief: `concepts_brief.md` (Goldfish brainstorm synthesis and scope lock)

### Future Improvements

*   **On-Device ML Preference Predictions:** Train or integrate a lightweight TFLite / ML Kit recommender once users accumulate enough shelf and star-rating history.
*   **Image Sharing & Custom Avatars:** Enable Firebase Storage (`firebase_storage`) on a Blaze-enabled project to support user profile photo uploads and image sharing in Book Club chat rooms.
*   **Infinite Scroll Pagination:** Extend Discover and Search queries with Open Library offset pagination beyond the initial 15-book page.

--------------------------------------------------------------------------------

## Detailed Implementation Plan

### Phased Execution & Commit Checkpoints

Work proceeds in five buildable phases. Each phase must compile and pass its checks before moving forward and ends with a scoped git commit on `main`.

1.  **Phase 0 — Scaffold, Config & Firebase Guardrails:** Run `flutter create --org com.yakootshaker --platforms android .` in `d:\coding\Readly` (keeping `ANU Mobile Programming Project Guidelines.pdf` intact), configure `pubspec.yaml`, `.gitignore`, Android `INTERNET` permission and Gradle/Firebase settings (`com.yakootshaker.readly`, `minSdk = 23`), generate `android/app/google-services.json` and `lib/firebase_options.dart` for `readly-5c893`, and deploy permanent `firestore.rules` + `firestore.indexes.json`.
2.  **Phase 1 — Config, Models, Services & Unit Tests:** Create `lib/config/app_config.dart`, all core `lib/models/*` files, `lib/services/*` (core services without Gate 2 chat), and unit tests (`book_models_test.dart`, `open_library_service_test.dart`, `local_cache_service_test.dart`). Verify `flutter analyze` and unit tests pass.
3.  **Phase 2 — Providers, Widgets & Core Screens:** Create core `lib/providers/*`, `lib/widgets/*`, `lib/screens/*` (`AuthGate`, `AuthScreen`, `MainShell`, `BookDetailScreen` with `kEnableBookClubChat = false`), and `lib/main.dart`. Verify `flutter analyze` and core widget flows pass.
4.  **Phase 3 — Gate 1 Verification, Release APK & Report:** Write `discover_and_error_states_test.dart`, run `flutter analyze` and `flutter test`, uninstall any debug build, run `flutter build apk --release`, test the release APK on an Android device (online, Airplane Mode, Debug Timeout toggle, and two-account sign-out/sign-in), and write `README.md` plus `docs/Readly_Technical_Report.md` (exported to `docs/Readly_Technical_Report.pdf`).
5.  **Phase 4 — Gate 2 Bonus (Text-Only Book Club Chat, Only After Phase 3 Passes):** Add `chat_message.dart`, `chat_service.dart`, `book_chat_provider.dart`, and `book_club_chat_tab.dart`, set `kEnableBookClubChat = true`, re-run `flutter analyze`, `flutter test`, and release `.apk` verification on Android, update report/README notes, and rehearse the live demo to `<= 4:30`.

### Target Files to Create/Modify

#### 1. `pubspec.yaml` (Modify)

*   **Type / Scope:** Flutter Package Manifest
*   **Proposed Changes:** Declare runtime dependencies (`firebase_core`, `firebase_auth`, `cloud_firestore`, `http`, `provider`, `shared_preferences`, `cached_network_image`) and dev dependencies (`flutter_test`, `flutter_lints`) with Flutter SDK >=3.50 / Dart >=3.14 compatibility so no `build_runner` or `firebase_storage` packages are pulled in.

#### 2. `.gitignore` (Modify)

*   **Type / Scope:** Git Ignore Rules
*   **Proposed Changes:** Keep Flutter defaults (`build/`, `.dart_tool/`, `.flutter-plugins*`, `.packages`) and explicitly exclude `.env`, `*.jks`, `*.keystore`, `android/key.properties`, `*service-account*.json`, `*adminsdk*.json`, and `*.apk` outputs so no build folders or private signing/admin keys are committed.

#### 3. `firebase.json` (Create)

*   **Type / Scope:** Firebase CLI Configuration
*   **Proposed Changes:** Configure `firestore.rules` and `firestore.indexes` pointing to `./firestore.rules` and `./firestore.indexes.json` (plus `flutter.platforms.android` output metadata) so `firebase deploy` updates rules deterministically without Storage or Functions targets.

#### 4. `.firebaserc` (Create)

*   **Type / Scope:** Firebase Project Alias Config
*   **Proposed Changes:** Bind `projects.default` to `"readly-5c893"` so Firebase CLI commands target the user's Spark project consistently.

#### 5. `firestore.rules` (Create)

*   **Type / Scope:** Cloud Firestore Security Rules (`rules_version = '2'`)
*   **Proposed Changes:** Replace any 30-day Test Mode rule with permanent auth-required rules:
    *   `match /users/{uid}` and `match /users/{uid}/shelves/{workId}`: `allow read, write` only when `request.auth != null && request.auth.uid == uid`; on shelf write validate `workId == request.resource.data.workId`, `status in ['want_to_read', 'reading', 'finished']`, and `schemaVersion == 1`.
    *   `match /books/{workId}/reviews/{uid}`: `allow read` when `request.auth != null`; `allow create, update` when `request.auth != null && request.auth.uid == uid`, `request.resource.data.uid == uid`, `request.resource.data.rating is int && request.resource.data.rating >= 1 && request.resource.data.rating <= 5`, and `request.resource.data.comment is string && request.resource.data.comment.size() <= 500`; `allow delete` when `request.auth != null && request.auth.uid == uid`.
    *   `match /books/{workId}/messages/{messageId}` (Gate 2): `allow read` when `request.auth != null`; `allow create` when `request.auth != null && request.resource.data.authorId == request.auth.uid && request.resource.data.text is string && request.resource.data.text.trim().size() >= 1 && request.resource.data.text.size() <= 500 && request.resource.data.createdAt == request.time`; `allow update, delete: if false`.

#### 6. `firestore.indexes.json` (Create)

*   **Type / Scope:** Firestore Index Configuration
*   **Proposed Changes:** Declare `{ "indexes": [], "fieldOverrides": [] }` verifying that all queries (`shelves` collection stream, `reviews.orderBy('updatedAt')`, `messages.orderBy('createdAt')`) rely solely on automatic single-field indexes and require zero custom composite indexes.

#### 7. `android/app/src/main/AndroidManifest.xml` (Modify)

*   **Type / Scope:** Android App Manifest
*   **Proposed Changes:** Add `<uses-permission android:name="android.permission.INTERNET"/>` explicitly inside `<manifest>` so `--release` APKs retain network access for Open Library and Firebase, and set `android:label="Readly"`.

#### 8. `android/app/build.gradle.kts` (Modify)

*   **Type / Scope:** Android App Gradle Build Config
*   **Proposed Changes:** Set `applicationId = "com.yakootshaker.readly"`, enforce `minSdk = 23` (required by modern Firebase Android plugins), apply the `com.google.gms.google-services` plugin, and configure release signing cleanly.

#### 9. `android/settings.gradle.kts` (Modify)

*   **Type / Scope:** Android Gradle Plugin Settings
*   **Proposed Changes:** Declare the `com.google.gms.google-services` plugin version matching the Firebase FlutterFire setup alongside Android Gradle and Kotlin plugins.

#### 10. `android/app/google-services.json` (Create)

*   **Type / Scope:** Android Firebase Client Configuration
*   **Proposed Changes:** Fetch client app config via Firebase CLI (`apps:sdkconfig ANDROID`) or `flutterfire configure` for `readly-5c893` / `com.yakootshaker.readly`; document in `README.md` that Android API keys are restricted in Google Cloud Console to package name + SHA-1 fingerprints.

#### 11. `lib/firebase_options.dart` (Create)

*   **Type / Scope:** Generated FlutterFire Options
*   **Proposed Changes:** Generate via `flutterfire configure --project=readly-5c893 --platforms=android` (or manual `DefaultFirebaseOptions.android` values matching `google-services.json`) so `Firebase.initializeApp` initializes deterministically on Android.

#### 12. `lib/config/app_config.dart` (Create)

*   **Type / Scope:** Compile-Time Constants & Feature Flags
*   **Proposed Changes:** Define `kEnableBookClubChat` (`false` during Phases 0–3, `true` in Phase 4), `kOpenLibraryBaseUrl = 'https://openlibrary.org'`, `kOpenLibraryCoversBaseUrl = 'https://covers.openlibrary.org/b/id'`, `kOpenLibraryUserAgent = 'Readly/1.0 (yakoot537@gmail.com)'`, `kHttpTimeout = Duration(seconds: 8)`, `kSearchDebounce = Duration(milliseconds: 450)`, `kMinSearchLength = 2`, `kDiscoverPageSize = 15`, `kReviewsLimit = 20`, `kChatMessagesLimit = 30`, `kCacheSchemaVersion = 1`, and `kDiscoverSubjects = ['fiction', 'science_fiction', 'mystery', 'history', 'biography']`.

#### 13. `lib/models/work_id.dart` (Create)

*   **Type / Scope:** Canonical Identifier Normalizer
*   **Proposed Changes:** Implement `WorkId.normalize(String raw)` to trim whitespace, strip leading `/works/`, verify non-empty match against `^OL\d+W$` (rejecting any string still containing `/`), and throw `FormatException` on invalid IDs; provide `WorkId.tryNormalize(String? raw)` returning `String?` for filtering malformed search rows.

#### 14. `lib/models/async_state.dart` (Create)

*   **Type / Scope:** Shared Async UI State Contract
*   **Proposed Changes:** Define `enum FailureKind { offline, timeout, rateLimited, server, malformed, empty, firestore }`, `AppFailure(kind, message, code?)`, `enum AsyncStatus { idle, loading, data, error }`, and immutable `AsyncState<T>` (`status`, `data`, `failure`, `isStaleCache`, `isRefreshing`) with named constructors (`idle()`, `loading()`, `data(T, {isStaleCache, isRefreshing})`, `error(AppFailure, {T? cachedData})`).

#### 15. `lib/models/book_models.dart` (Create)

*   **Type / Scope:** External API & Cache Domain Models
*   **Proposed Changes:**
    *   `BookSummary` (`workId`, `title`, `authors: List<String>`, `coverId: int?`, `firstPublishYear: int?`, `openLibraryRating: double?`, `editionCount: int?`): implement `fromSubjectJson`, `fromSearchJson`, `fromCacheJson`, `toCacheJson`, `displayAuthors` (`"Unknown Author"` when empty), and `coverUrl` returning `'https://covers.openlibrary.org/b/id/$coverId-M.jpg?default=false'` only when `coverId != null && coverId > 0`. Normalize `key` via `WorkId.normalize` and coerce numeric fields via `num?.toDouble()`.
    *   `BookDetail` (`workId`, `title`, `authors`, `coverId`, `firstPublishYear`, `description: String?`, `subjects: List<String>`): implement `fromWorkJson(Map<String, dynamic> json, BookSummary fallback)` parsing polymorphic `description` (`String`, `Map['value']`, or `null` -> fallback `"No description available"`), validating cover arrays (`> 0`), and retaining forwarded `BookSummary` title/authors/cover when `/works/{id}.json` omits them.

#### 16. `lib/models/user_models.dart` (Create)

*   **Type / Scope:** User, Shelf, and Review Models
*   **Proposed Changes:**
    *   `enum ShelfStatus { wantToRead, reading, finished }` with Firestore key mapping (`want_to_read`, `reading`, `finished`) and display labels (`Want to Read`, `Reading`, `Finished`).
    *   `ShelfEntry` (`workId`, `title`, `authors`, `coverId`, `firstPublishYear`, `status`, `schemaVersion`, `updatedAt`) with `fromFirestore`, `toFirestore`, and `toBookSummary()` for zero-API offline rendering on Shelves.
    *   `UserReview` (`uid`, `authorName`, `rating`, `comment`, `updatedAt: DateTime?`) with `fromFirestore` and `toFirestore`.
    *   `UserProfile` (`uid`, `displayName`, `email`, `avatarPresetId`, `photoUrl: String?`, `createdAt: DateTime?`) with deterministic `initials` getter and zero upload fields.

#### 17. `lib/models/chat_message.dart` (Create — Gate 2)

*   **Type / Scope:** Book Club Chat Message Model
*   **Proposed Changes:** Immutable `ChatMessage` (`id`, `authorId`, `authorName`, `text`, `createdAt: DateTime?`) with `fromFirestore(DocumentSnapshot)` safely accepting `null` `createdAt` emitted locally by `FieldValue.serverTimestamp()` and `toFirestore()` setting `FieldValue.serverTimestamp()`.

#### 18. `lib/services/app_logger.dart` (Create)

*   **Type / Scope:** Structured Telemetry & Error Logger
*   **Proposed Changes:** Provide `logApi(action, uri, statusCode?, latencyMs, error?)`, `logFirestore(action, path, {code, isFromCache, hasPendingWrites, error})`, and `logUncaught(error, stack)` wired to `debugPrint` in a structured key-value line format so HTTP, schema, cache, and Firestore permission/quota errors are clearly separated in logs and Report Section 2(e).

#### 19. `lib/services/open_library_service.dart` (Create)

*   **Type / Scope:** Open Library HTTP Client Service
*   **Proposed Changes:** Accept `http.Client` (default `http.Client()`), `AppLogger`, and `bool Function()? isTimeoutSimulated` callback. Implement central `_getJson(Uri uri, {required String action})` adding `User-Agent: kOpenLibraryUserAgent`, checking `isTimeoutSimulated?.call() == true` (throwing `TimeoutException`), applying `.timeout(kHttpTimeout)`, and translating `SocketException`/`http.ClientException` -> `FailureKind.offline`, `TimeoutException` -> `FailureKind.timeout`, `429` -> `FailureKind.rateLimited`, `>= 400` -> `FailureKind.server`, and `FormatException`/`TypeError` -> `FailureKind.malformed`. Expose `fetchSubjectBooks(String subject)`, `searchBooks(String query)`, and `fetchWorkDetail(BookSummary summary)`.

#### 20. `lib/services/local_cache_service.dart` (Create)

*   **Type / Scope:** Versioned Local JSON Cache (`SharedPreferences`)
*   **Proposed Changes:** Inject `SharedPreferences`. Store per-subject Discover cache under `'readly_discover_v${kCacheSchemaVersion}_$subject'` as `{"schemaVersion": 1, "cachedAt": "<iso8601>", "subject": subject, "items": [...]}`. Implement `readDiscoverCache(String subject)` returning `CachedDiscoverFeed?` (wiping corrupt JSON or mismatched `schemaVersion` instead of crashing), `writeDiscoverCache(String subject, List<BookSummary> items)`, and `clearAll()`.

#### 21. `lib/services/auth_service.dart` (Create)

*   **Type / Scope:** Firebase Authentication Service
*   **Proposed Changes:** Wrap `FirebaseAuth` exposing `Stream<User?> get authStateChanges`, `User? get currentUser`, `signIn(email, password)`, `signUp(displayName, email, password)` (which calls `user.updateDisplayName(displayName)` and reloads), `signOut()`, and `mapAuthError(FirebaseAuthException)` returning plain-English messages for `invalid-credential`, `user-not-found`, `wrong-password`, `email-already-in-use`, `weak-password`, `invalid-email`, and `network-request-failed`.

#### 22. `lib/services/firestore_service.dart` (Create)

*   **Type / Scope:** Cloud Firestore Persistence Service
*   **Proposed Changes:** Wrap `FirebaseFirestore` without `runTransaction` or custom Storage references:
    *   `ensureUserProfile(User user, {String? fallbackName})` (`users/{uid}`, `SetOptions(merge: true)`).
    *   `watchUserProfile(String uid)` -> `Stream<UserProfile?>`.
    *   `watchUserShelves(String uid)` -> `Stream<ShelvesSnapshot>` using `.snapshots(includeMetadataChanges: true)` so `isFromCache` and `hasPendingWrites` surface cleanly.
    *   `setShelfEntry(String uid, ShelfEntry entry)` (`users/{uid}/shelves/{workId}`) and `removeShelfEntry(String uid, String workId)`.
    *   `watchBookReviews(String workId)` -> `.orderBy('updatedAt', descending: true).limit(kReviewsLimit).snapshots(includeMetadataChanges: true)` returning `{reviews, isFromCache, hasPendingWrites}`.
    *   `upsertReview(String workId, UserReview review)` (`books/{workId}/reviews/{uid}`) and `deleteReview(String workId, String uid)`.

#### 23. `lib/services/chat_service.dart` (Create — Gate 2)

*   **Type / Scope:** Real-Time Book Club Chat Service
*   **Proposed Changes:** Wrap `books/{workId}/messages` with `watchMessages(String workId)` querying `.orderBy('createdAt', descending: true).limit(kChatMessagesLimit).snapshots(includeMetadataChanges: true)` and `sendMessage(String workId, {required String authorId, required String authorName, required String text})` trimming text (`1..500` chars) and setting `FieldValue.serverTimestamp()`.

#### 24. `lib/providers/debug_config_provider.dart` (Create)

*   **Type / Scope:** Demo/Debug Fault Injection State (`ChangeNotifier`)
*   **Proposed Changes:** Hold `bool simulateTimeout = false` with `setSimulateTimeout(bool value)` so switching it on in Profile triggers deterministic `TimeoutException` -> Retry UI on Discover/Search/Details during the 5-minute demo without touching network settings.

#### 25. `lib/providers/auth_provider.dart` (Create)

*   **Type / Scope:** Authentication State Controller (`ChangeNotifier`)
*   **Proposed Changes:** Subscribe to `AuthService.authStateChanges`, track `User?`, `isSubmitting`, and `errorMessage`, execute `signIn` / `signUp` (followed by `FirestoreService.ensureUserProfile`), and accept a `Future<void> Function() onBeforeSignOut` callback so all user Firestore streams reset before `AuthService.signOut()`.

#### 26. `lib/providers/discover_provider.dart` (Create)

*   **Type / Scope:** Discover & Debounced Search State (`ChangeNotifier`)
*   **Proposed Changes:** Manage `selectedSubject`, `isSearchMode`, `searchQuery`, `discoverState: AsyncState<List<BookSummary>>`, and `searchState: AsyncState<List<BookSummary>>`. On `loadDiscover(subject, {bool forceRefresh = false})`, emit cached data first (`isStaleCache: true` or `isRefreshing: true`), keep cached items visible with `isStaleCache: true` + `failure` if network refresh or banner Retry fails, and emit `AsyncState.error(failure)` only when cache is empty. On `onSearchChanged(String raw)`: cancel timer, reset to `AsyncState.idle()` when trimmed length `< 2`, start `450ms` debounce timer, increment `_searchSeq`, and ignore stale responses where `seq != _searchSeq`.

#### 27. `lib/providers/shelves_provider.dart` (Create)

*   **Type / Scope:** Shelves & Profile Metrics State (`ChangeNotifier`)
*   **Proposed Changes:** Implement `bindUser(String uid)` subscribing once to `watchUserProfile` and `watchUserShelves`, expose `entriesByStatus(ShelfStatus)`, `statusForWork(String workId)`, `totalSavedCount`, `isFromCache`, `hasPendingWrites`, `toggleShelf(BookSummary, ShelfStatus)` (non-blocking local write with bounded fallback feedback), `removeFromShelf(workId)`, and `clear()` cancelling subscriptions and wiping state on sign-out.

#### 28. `lib/providers/book_detail_provider.dart` (Create)

*   **Type / Scope:** Book Details & Bounded Reviews State (`ChangeNotifier`)
*   **Proposed Changes:** Track `detailState: AsyncState<BookDetail>`, `reviews: List<UserReview>`, `averageRating: double?` (`null` when `reviews.isEmpty`), `reviewCount: int`, `reviewsFromCache: bool`, `hasPendingWrites: bool`, and `_isSubmitting: bool`. Implement `load(BookSummary summary)` (hydrating `/works/{workId}.json` and subscribing to `watchBookReviews`), `retryDetail()`, `submitReview(uid, authorName, rating, comment)` (never hanging an infinite spinner when offline), `deleteOwnReview(uid)`, and `dispose()` cancelling the review subscription.

#### 29. `lib/providers/book_chat_provider.dart` (Create — Gate 2)

*   **Type / Scope:** Lazy Book Club Chat State (`ChangeNotifier`)
*   **Proposed Changes:** Implement `startWatching(String workId)` (invoked only when `BookClubChatTab` mounts), `messages: List<ChatMessage>`, `isLoading`, `isFromCache`, `hasPendingWrites`, `errorMessage`, `isSending` lock with a 1-second send cooldown (`_lastSentAt`), `send(authorId, authorName, text)`, and `dispose()` cancelling the stream subscription on screen exit.

#### 30. `lib/widgets/book_cover_image.dart` (Create)

*   **Type / Scope:** Reusable Cached Cover & Hero Widget
*   **Proposed Changes:** Render `Hero(tag: 'cover_$workId')` wrapping `CachedNetworkImage` (when `coverUrl != null`) with explicit `width`/`height`/`fit: BoxFit.cover`, loading shimmer/placeholder, and a styled fallback card (`book title` + icon) whenever `coverUrl == null`, HTTP returns `404`, or the device is offline with an uncached thumbnail.

#### 31. `lib/widgets/async_state_view.dart` (Create)

*   **Type / Scope:** Reusable State Switcher (`idle`, `loading`, `empty`, `error`, `data`)
*   **Proposed Changes:** Wrap content transitions in `AnimatedSwitcher(duration: Duration(milliseconds: 220))`, showing centered loading spinner, distinct empty-query vs. empty-result messages, failure-specific icon/message (`offline`, `timeout`, `rateLimited`, `malformed`, `server`), and a Retry button invoking `onRetry`.

#### 32. `lib/widgets/offline_banner.dart` (Create)

*   **Type / Scope:** Non-Destructive Offline & Sync Banner
*   **Proposed Changes:** Render a compact `MaterialBanner`-style strip displaying `"Offline — showing cached books"` (or pending-sync notice) alongside a `"Retry"` `TextButton` without replacing cached lists underneath.

#### 33. `lib/widgets/book_card.dart` (Create)

*   **Type / Scope:** Responsive Book Card Widget
*   **Proposed Changes:** Render `BookCoverImage`, `title` (`maxLines: 2`, `TextOverflow.ellipsis`), `displayAuthors` (`maxLines: 1`, `TextOverflow.ellipsis`), `firstPublishYear`, and optional Open Library `ratings_average` badge inside `Expanded`/`Flexible` rows so narrow viewports never overflow.

#### 34. `lib/widgets/star_rating_bar.dart` (Create)

*   **Type / Scope:** Interactive & Display Star Rating Widget
*   **Proposed Changes:** Support read-only 5-star rendering (including `"No ratings yet"` when `count == 0`) and accessible tappable 1–5 star selection inside the review composer.

#### 35. `lib/widgets/review_tile.dart` (Create)

*   **Type / Scope:** Review Row Display Widget
*   **Proposed Changes:** Render reviewer `authorName`, star rating, formatted `updatedAt` (or `"Syncing..."` when `hasPendingWrites`), review text, and an edit/delete action menu restricted to the review owner (`review.uid == currentUid`).

#### 36. `lib/screens/auth_gate.dart` (Create)

*   **Type / Scope:** Root Auth Router Screen
*   **Proposed Changes:** Watch `AuthProvider`; when `user == null`, clear `ShelvesProvider` and return `AuthScreen`; when authenticated, ensure `ShelvesProvider.bindUser(user.uid)` runs once and return `MainShell`.

#### 37. `lib/screens/auth_screen.dart` (Create)

*   **Type / Scope:** Sign-In & Sign-Up Screen
*   **Proposed Changes:** `Scaffold` + `SafeArea` + `SingleChildScrollView` supporting toggle between Sign In and Sign Up (requiring display name >= 2 chars, valid email, password >= 6 chars), inline `AuthProvider.errorMessage` banner, and disabled submit button while `isSubmitting`.

#### 38. `lib/screens/main_shell.dart` (Create)

*   **Type / Scope:** 3-Tab Application Shell (Discover/Search, Shelves, Profile)
*   **Proposed Changes:**
    *   **Discover Tab:** `SearchBar`/input toggling inline between Curated Subject browsing (horizontal `ChoiceChip` bar for `kDiscoverSubjects`, `OfflineBanner` when stale/offline, `LayoutBuilder` switching 1–2 columns across `>= 520px`, `RefreshIndicator`) and Live Search (`AsyncStateView` showing `idle`, `loading`, `empty`, `timeout`, `offline`, and Retry).
    *   **Shelves Tab:** `DefaultTabController(length: 3)` (`Want to Read`, `Reading`, `Finished`) rendering `ShelfEntry` items directly from `ShelvesProvider` (including offline) with tap-to-open `BookDetailScreen` and quick remove action.
    *   **Profile Tab:** `SafeArea` + `SingleChildScrollView` displaying initials `CircleAvatar` (zero image-upload UI), `displayName`, `email`, live shelf counts per status, Debug Timeout simulation `SwitchListTile` bound to `DebugConfigProvider` (with helper note for the 5-minute demo), and Sign Out button.

#### 39. `lib/screens/book_detail_screen.dart` (Create)

*   **Type / Scope:** Book Details, Shelves, Reviews & Gated Tab Container
*   **Proposed Changes:** Accept `BookSummary`. When `kEnableBookClubChat == false`, render `Details & Reviews` body directly. When `true`, wrap in `DefaultTabController(length: 2)` (`Details & Reviews` | `Book Club Chat`) inside `Scaffold(resizeToAvoidBottomInset: true)`. Tab 1 displays `BookCoverImage` (`Hero`), forwarded metadata, `AsyncStateView`-wrapped synopsis + subjects (with inline Retry), 3-choice shelf `SegmentedButton`/`ChoiceChip` selector, community star summary (`avgRating` + `reviewCount` computed client-side), review composer/editor (`<= 500` chars), and bounded `ListView` of up to 20 reviews.

#### 40. `lib/screens/book_club_chat_tab.dart` (Create — Gate 2)

*   **Type / Scope:** Lazy Real-Time Text-Only Chat Tab
*   **Proposed Changes:** Stateful widget wrapped with lazy initialization (`initState` binds `BookChatProvider(workId)` only when Tab 2 builds). Uses `Column` -> `OfflineBanner`/`PendingSync` strip -> `Expanded(ListView.builder(reverse: true))` -> `SafeArea` text-only composer (`maxLength: 500`, zero image/attachment icons, `"Sending..."` label when `createdAt == null`, send button locked during `isSending`/cooldown).

#### 41. `lib/main.dart` (Modify)

*   **Type / Scope:** Application Entrypoint & Global Error Handlers
*   **Proposed Changes:** Initialize `WidgetsFlutterBinding`, `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)`, `SharedPreferences.getInstance()`, wire `FlutterError.onError` and `PlatformDispatcher.instance.onError` to `AppLogger`, mount `MultiProvider` (`DebugConfigProvider`, `AuthProvider`, `DiscoverProvider`, `ShelvesProvider`), and run `MaterialApp` pointing to `AuthGate`.

#### 42. `test/models/book_models_test.dart` (Create)

*   **Type / Scope:** Unit Tests — Normalization & Models
*   **Proposed Changes:** Verify `WorkId.normalize` strips `/works/` and rejects malformed/slash IDs; verify `fromSubjectJson` and `fromSearchJson` handle missing `author_name`, missing/`-1` `cover_i`, and `int` vs `double` `ratings_average`; verify `fromWorkJson` parses `String`, `{"value": ...}`, and `null` `description`; verify `BookSummary.coverUrl` appends `?default=false`.

#### 43. `test/services/open_library_service_test.dart` (Create)

*   **Type / Scope:** Unit Tests — API Client, Headers & Fault States
*   **Proposed Changes:** Inject `MockClient` to assert `User-Agent` header and `fields=` query parameter, verify `200` parsed output, empty `[]` -> `FailureKind.empty`, `SocketException` -> `FailureKind.offline`, `TimeoutException` / `isTimeoutSimulated` -> `FailureKind.timeout`, HTTP `429` -> `FailureKind.rateLimited`, and corrupt JSON -> `FailureKind.malformed`.

#### 44. `test/services/local_cache_service_test.dart` (Create)

*   **Type / Scope:** Unit Tests — Versioned Local Cache
*   **Proposed Changes:** Use `SharedPreferences.setMockInitialValues({})` to verify Discover JSON envelope round-trip, automatic cache wipe and `null` return on `schemaVersion` mismatch, and safe recovery on invalid JSON strings.

#### 45. `test/widgets/discover_and_error_states_test.dart` (Create)

*   **Type / Scope:** Widget & Responsive Overflow Tests
*   **Proposed Changes:** Pump `AsyncStateView` across `loading`, `empty`, `timeout`, and `offline` states verifying Retry callback fires; pump cached Discover + `OfflineBanner` verifying cached cards stay visible when Retry fails; pump `AuthScreen`, `MainShell`, and `BookDetailScreen` at `320x568` portrait and `640x360` landscape asserting zero Flutter overflow exceptions.

#### 46. `README.md` (Create)

*   **Type / Scope:** Public GitHub Repository Documentation
*   **Proposed Changes:** Document Readly's overview, feature list, architecture folder layout, Open Library & Firebase (`readly-5c893`) setup steps, GCP Android API key restriction notes, explicit justification for why Firebase Storage is not applicable (zero user uploads under Spark \$0 constraint), and commands to run tests and build the APK.

#### 47. `docs/Readly_Technical_Report.md` (Create, exported to `docs/Readly_Technical_Report.pdf`)

*   **Type / Scope:** ANU Deliverable 2 — Technical Project Report
*   **Proposed Changes:** Author Sections 2(a)–(e) directly matching the guidelines: (a) implemented features + Storage N/A justification, (b) screen navigation flow, (c) folder architecture + Provider diagram, (d) concise code logic explanations (`WorkId`, polymorphic `fromJson`, cache/offline split, `firestore.rules`), and (e) pasted `flutter analyze`/`flutter test` output plus physical Android online, Airplane Mode, Debug Timeout, and release `.apk` screenshots/results.

### Verification Plan

*   **Static Analysis & Linting:** Run `flutter analyze` and confirm zero errors and zero lint warnings.
*   **Unit & Widget Tests:** Run `flutter test` across all 4 test suites (`book_models_test.dart`, `open_library_service_test.dart`, `local_cache_service_test.dart`, `discover_and_error_states_test.dart`) and confirm 100% pass rate; save terminal output for Report Section 2(e).
*   **Firestore Rules & Indexes Deployment:** Run `npx -y firebase-tools@latest deploy --only firestore:rules,firestore:indexes --project readly-5c893 --non-interactive` and verify rules active in `readly-5c893`.
*   **Release APK Compilation:** Run `flutter build apk --release` producing `build/app/outputs/flutter-apk/app-release.apk`.
*   **Physical Android Device & Live Demo Verification (`<= 4:30` script):**
    1.  Uninstall any existing debug build, install `app-release.apk`, and sign up/sign in (CUJ 1).
    2.  Browse Discover genres online, then switch to Airplane Mode and restart app to confirm cached books + covers + `OfflineBanner` render and banner Retry preserves cached items (CUJ 2).
    3.  Test live Search across normal query, unmatched gibberish (`empty`), Airplane Mode (`offline` + Retry), and Profile `Debug Timeout` switch (`timeout` + Retry) (CUJ 3).
    4.  Open `BookDetailScreen`, save a book to `Reading`, submit and edit a star rating/review, verify `Shelves` renders offline, verify `Profile` counts + Sign Out into a second account leaves zero stale data (CUJs 4–5).
    5.  After Phase 4 (`kEnableBookClubChat = true`), verify real-time text messages between two accounts (device + emulator or second session) and re-run `flutter analyze`, `flutter test`, and release `.apk` install check (CUJ 6).

--------------------------------------------------------------------------------

*Drafted with EGM*