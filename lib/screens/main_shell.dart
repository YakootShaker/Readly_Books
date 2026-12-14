import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:readly/config/app_config.dart';
import 'package:readly/config/app_theme.dart';
import 'package:readly/models/async_state.dart';
import 'package:readly/models/book_models.dart';
import 'package:readly/models/user_models.dart';
import 'package:readly/providers/auth_provider.dart';
import 'package:readly/providers/debug_config_provider.dart';
import 'package:readly/providers/discover_provider.dart';
import 'package:readly/providers/shelves_provider.dart';
import 'package:readly/screens/book_detail_screen.dart';
import 'package:readly/widgets/async_state_view.dart';
import 'package:readly/widgets/book_card.dart';
import 'package:readly/widgets/offline_banner.dart';

/// 3-tab application shell: Discover (+ inline Search), Shelves, and Profile.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final discover = context.read<DiscoverProvider>();
      if (!discover.discoverState.hasData) {
        discover.loadDiscover();
      }
    });
  }

  void _openBookDetail(BookSummary book) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BookDetailScreen(summary: book),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _tabIndex,
          children: <Widget>[
            _DiscoverTab(onOpenBook: _openBookDetail),
            _ShelvesTab(onOpenBook: _openBookDetail),
            const _ProfileTab(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (index) {
          setState(() => _tabIndex = index);
        },
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Discover',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmarks_outlined),
            selectedIcon: Icon(Icons.bookmarks),
            label: 'Shelves',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _DiscoverTab extends StatefulWidget {
  const _DiscoverTab({required this.onOpenBook});

  final ValueChanged<BookSummary> onOpenBook;

  @override
  State<_DiscoverTab> createState() => _DiscoverTabState();
}

class _DiscoverTabState extends State<_DiscoverTab> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final discover = context.watch<DiscoverProvider>();

    if (discover.isSearchMode) {
      return Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    autofocus: true,
                    onChanged: discover.onSearchChanged,
                    decoration: InputDecoration(
                      hintText: 'Search books, authors, ISBN...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                discover.onSearchChanged('');
                              },
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                TextButton(
                  onPressed: () {
                    _searchController.clear();
                    discover.exitSearchMode();
                  },
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: AsyncStateView<List<BookSummary>>(
              state: discover.searchState,
              onRetry: discover.retrySearch,
              dataBuilder: (context, books) =>
                  _BookGridOrList(books: books, onOpenBook: widget.onOpenBook),
            ),
          ),
        ],
      );
    }

    final state = discover.discoverState;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  const Text(
                    'Discover',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  InkWell(
                    onTap: discover.enterSearchMode,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primarySoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.search,
                            size: 16,
                            color: AppTheme.primary,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Search',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: AppConfig.kDiscoverSubjects.map((subject) {
                    final selected = discover.selectedSubject == subject;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(AppConfig.subjectLabel(subject)),
                        selected: selected,
                        onSelected: (_) => discover.selectSubject(subject),
                        selectedColor: AppTheme.primary,
                        backgroundColor: AppTheme.surface,
                        side: BorderSide(
                          color: selected ? AppTheme.primary : AppTheme.border,
                        ),
                        labelStyle: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: selected ? Colors.white : AppTheme.textPrimary,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        showCheckmark: false,
                      ),
                    );
                  }).toList(),
                ),
              ),
              if (state.isStaleCache) ...<Widget>[
                const SizedBox(height: 10),
                OfflineBanner(
                  message: state.failure?.kind == FailureKind.timeout
                      ? 'Request timed out. Showing cached books.'
                      : 'You are offline. Showing saved data.',
                  onRetry: () => discover.loadDiscover(forceRefresh: true),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => discover.loadDiscover(forceRefresh: true),
            child: AsyncStateView<List<BookSummary>>(
              state: state,
              onRetry: () => discover.loadDiscover(forceRefresh: true),
              idleTitle: 'Loading books...',
              idleSubtitle: 'Fetching curated books from Open Library.',
              dataBuilder: (context, books) =>
                  _BookGridOrList(books: books, onOpenBook: widget.onOpenBook),
            ),
          ),
        ),
      ],
    );
  }
}

class _BookGridOrList extends StatelessWidget {
  const _BookGridOrList({
    required this.books,
    required this.onOpenBook,
  });

  final List<BookSummary> books;
  final ValueChanged<BookSummary> onOpenBook;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 520;
        if (!isWide) {
          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount: books.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final book = books[index];
              return BookCard(
                book: book,
                onTap: () => onOpenBook(book),
              );
            },
          );
        }

        return GridView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            mainAxisExtent: 112,
          ),
          itemCount: books.length,
          itemBuilder: (context, index) {
            final book = books[index];
            return BookCard(
              book: book,
              onTap: () => onOpenBook(book),
            );
          },
        );
      },
    );
  }
}

class _ShelvesTab extends StatefulWidget {
  const _ShelvesTab({required this.onOpenBook});

  final ValueChanged<BookSummary> onOpenBook;

  @override
  State<_ShelvesTab> createState() => _ShelvesTabState();
}

class _ShelvesTabState extends State<_ShelvesTab> {
  ShelfStatus _selectedStatus = ShelfStatus.reading;

  @override
  Widget build(BuildContext context) {
    final shelves = context.watch<ShelvesProvider>();
    final items = shelves.entriesByStatus(_selectedStatus);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'My Shelves',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppTheme.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: ShelfStatus.values.map((status) {
                    final selected = _selectedStatus == status;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedStatus = status),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: selected ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            status.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight:
                                  selected ? FontWeight.w600 : FontWeight.w500,
                              color: selected
                                  ? AppTheme.primary
                                  : AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              if (shelves.isFromCache || shelves.hasPendingWrites) ...<Widget>[
                const SizedBox(height: 10),
                OfflineBanner(
                  message: shelves.hasPendingWrites
                      ? 'Saved offline — syncing when connected.'
                      : 'Showing cached shelves.',
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.bookmarks_outlined,
                          size: 38,
                          color: AppTheme.textSecondary,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'No books in ${_selectedStatus.label}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Open any book from Discover to add it to a shelf.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final entry = items[index];
                    return BookCard(
                      book: entry.toBookSummary(),
                      subtitleBadge: '${entry.status.label} · tap to open',
                      onTap: () => widget.onOpenBook(entry.toBookSummary()),
                      trailing: IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        color: AppTheme.textSecondary,
                        tooltip: 'Remove from shelf',
                        onPressed: () => shelves.removeFromShelf(entry.workId),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _ProfileTab extends StatelessWidget {
  const _ProfileTab();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final shelves = context.watch<ShelvesProvider>();
    final debugConfig = context.watch<DebugConfigProvider>();

    final user = auth.user;
    final profile = shelves.profile;
    final displayName = profile?.displayName ??
        (user?.displayName?.trim().isNotEmpty == true
            ? user!.displayName!
            : 'Reader');
    final email = profile?.email ?? user?.email ?? '';
    final initials = (profile ??
            UserProfile(
              uid: user?.uid ?? '',
              displayName: displayName,
              email: email,
            ))
        .initials;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: <Widget>[
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Profile',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          CircleAvatar(
            radius: 40,
            backgroundColor: AppTheme.primary,
            child: Text(
              initials,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            displayName,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          if (email.isNotEmpty) ...<Widget>[
            const SizedBox(height: 2),
            Text(
              email,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: _MetricCard(
                  count: shelves.countByStatus(ShelfStatus.wantToRead),
                  label: 'Want to Read',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricCard(
                  count: shelves.countByStatus(ShelfStatus.reading),
                  label: 'Reading',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricCard(
                  count: shelves.countByStatus(ShelfStatus.finished),
                  label: 'Finished',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.border),
            ),
            child: SwitchListTile(
              title: const Text(
                'Simulate timeout (debug)',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textPrimary,
                ),
              ),
              subtitle: const Text(
                'Forces Open Library requests to time out for demo testing.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              value: debugConfig.simulateTimeout,
              onChanged: debugConfig.setSimulateTimeout,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: auth.isSubmitting ? null : auth.signOut,
              child: const Text('Sign Out'),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.count,
    required this.label,
  });

  final int count;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: <Widget>[
          Text(
            '$count',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
