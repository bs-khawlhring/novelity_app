import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/models/book_model.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../providers/home_provider.dart';

final genreFilterProvider = StateProvider<String?>((ref) => null);
final searchProvider = StateProvider<String>((ref) => '');

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const List<String> _genres = [
    'Fantasy',
    'Adventure',
    'Romance',
    'Horror',
    'Sci-Fi',
    'General',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final booksAsync = ref.watch(booksProvider);
    final progressAsync = ref.watch(userProgressListProvider);
    final selectedGenre = ref.watch(genreFilterProvider);
    final search = ref.watch(searchProvider);
    final horizontalPadding =
        MediaQuery.of(context).size.width > 700 ? 32.0 : 20.0;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      drawer: _buildDrawer(context, ref),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFFE50914),
        foregroundColor: Colors.white,
        onPressed: () => context.go(AppRoutes.scanner),
        icon: const Icon(Icons.qr_code_scanner_rounded),
        label: const Text('Scan'),
      ),
      body: booksAsync.when(
        data: (books) {
          final filteredBooks = _filterBooks(
            books: books,
            selectedGenre: selectedGenre,
            search: search,
          );

          final recentProgress = progressAsync.maybeWhen(
            data: (items) => items,
            orElse: () => <UserProgress>[],
          );

          final continueReading = _buildContinueReadingBooks(
            books: books,
            progressItems: recentProgress,
          );

          final featuredBook = filteredBooks.isNotEmpty
              ? filteredBooks.first
              : (books.isNotEmpty ? books.first : null);

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(booksProvider);
              ref.invalidate(userProgressListProvider);
              await Future.wait([
                ref.read(booksProvider.future),
                ref.read(userProgressListProvider.future),
              ]);
            },
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                _buildAppBar(context),
                SliverToBoxAdapter(
                  child: _HeroFeature(
                    book: featuredBook,
                    horizontalPadding: horizontalPadding,
                    onRead: featuredBook == null
                        ? null
                        : () => context.go('${AppRoutes.reader}/${featuredBook.id}/1'),
                    onScan: () => context.go(AppRoutes.scanner),
                  ),
                ),
                SliverToBoxAdapter(
                  child: _SearchBar(
                    horizontalPadding: horizontalPadding,
                    onChanged: (value) => ref.read(searchProvider.notifier).state =
                        value.toLowerCase(),
                  ),
                ),
                SliverToBoxAdapter(
                  child: _GenreChips(
                    horizontalPadding: horizontalPadding,
                    genres: _genres,
                    selectedGenre: selectedGenre,
                    onSelect: (genre) =>
                        ref.read(genreFilterProvider.notifier).state = genre,
                  ),
                ),
                if (continueReading.isNotEmpty)
                  SliverToBoxAdapter(
                    child: _fadeSlide(
                      delay: 60,
                      child: _HomeSection(
                        horizontalPadding: horizontalPadding,
                        title: 'Continue Reading',
                        subtitle: 'Pick up where you left off',
                        child: SizedBox(
                          height: 230,
                          child: ListView.separated(
                            padding:
                                EdgeInsets.symmetric(horizontal: horizontalPadding),
                            scrollDirection: Axis.horizontal,
                            itemCount: continueReading.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 14),
                            itemBuilder: (_, index) {
                              final item = continueReading[index];
                              return _ContinueReadingCard(
                                book: item.book,
                                progress: item.progress,
                                onTap: () => context.go(
                                  '${AppRoutes.reader}/${item.book.id}/${item.progress.currentPage <= 0 ? 1 : item.progress.currentPage}',
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                if (filteredBooks.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        30,
                        horizontalPadding,
                        120,
                      ),
                      child: _EmptyState(search: search, selectedGenre: selectedGenre),
                    ),
                  )
                else ...[
                  SliverToBoxAdapter(
                    child: _fadeSlide(
                      delay: 120,
                      child: _HomeSection(
                        horizontalPadding: horizontalPadding,
                        title: 'Trending Now',
                        subtitle: 'Fresh uploads and popular reads',
                        child: SizedBox(
                          height: 260,
                          child: ListView.separated(
                            padding:
                                EdgeInsets.symmetric(horizontal: horizontalPadding),
                            scrollDirection: Axis.horizontal,
                            itemCount: filteredBooks.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 16),
                            itemBuilder: (_, index) => _FeaturedBookCard(
                              book: filteredBooks[index],
                              index: index,
                              onTap: () => context.go(
                                '${AppRoutes.reader}/${filteredBooks[index].id}/1',
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  ..._buildGenreSections(context, filteredBooks, horizontalPadding),
                ],
                const SliverToBoxAdapter(
                  child: SizedBox(height: 120),
                ),
              ],
            ),
          );
        },
        loading: () => _HomeLoadingState(horizontalPadding: horizontalPadding),
        error: (error, _) => _HomeErrorState(
          message: 'Failed to load your library.',
          onRetry: () => ref.invalidate(booksProvider),
        ),
      ),
    );
  }

  List<Book> _filterBooks({
    required List<Book> books,
    required String? selectedGenre,
    required String search,
  }) {
    return books.where((book) {
      final genres = book.genres.isEmpty ? ['General'] : book.genres;
      final matchesGenre =
          selectedGenre == null || genres.contains(selectedGenre);
      final matchesSearch = search.isEmpty ||
          book.title.toLowerCase().contains(search) ||
          book.author.toLowerCase().contains(search);
      return matchesGenre && matchesSearch;
    }).toList();
  }

  List<_ContinueReadingItem> _buildContinueReadingBooks({
    required List<Book> books,
    required List<UserProgress> progressItems,
  }) {
    final byBookId = {for (final book in books) book.id: book};
    final results = <_ContinueReadingItem>[];

    for (final progress in progressItems) {
      final book = byBookId[progress.bookId];
      if (book != null) {
        results.add(_ContinueReadingItem(book: book, progress: progress));
      }
    }

    return results;
  }

  List<Widget> _buildGenreSections(
    BuildContext context,
    List<Book> books,
    double horizontalPadding,
  ) {
    final grouped = <String, List<Book>>{};

    for (final book in books) {
      final genres = book.genres.isEmpty ? ['General'] : book.genres;
      for (final genre in genres) {
        grouped.putIfAbsent(genre, () => []).add(book);
      }
    }

    return grouped.entries.map((entry) {
      return SliverToBoxAdapter(
        child: _fadeSlide(
          delay: 180,
          child: _HomeSection(
            horizontalPadding: horizontalPadding,
            title: entry.key,
            subtitle: 'Curated for your next session',
            child: SizedBox(
              height: 220,
              child: ListView.separated(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                scrollDirection: Axis.horizontal,
                itemCount: entry.value.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (_, index) => _BookShelfCard(
                  book: entry.value[index],
                  index: index,
                  onTap: () => context.go(
                    '${AppRoutes.reader}/${entry.value[index].id}/1',
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }).toList();
  }

  SliverAppBar _buildAppBar(BuildContext context) {
    return SliverAppBar(
      pinned: true,
      backgroundColor: const Color(0xAA080B12),
      expandedHeight: 96,
      surfaceTintColor: Colors.transparent,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF111725),
                Color(0xFF080B12),
              ],
            ),
          ),
        ),
        titlePadding: const EdgeInsetsDirectional.only(start: 20, bottom: 18),
        title: const Row(
          children: [
            Text(
              'Novelity',
              style: TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 14),
          child: Builder(
            builder: (context) {
              return Material(
                color: Colors.white.withValues(alpha: 0.08),
                shape: const CircleBorder(),
                child: IconButton(
                  icon: const Icon(Icons.menu_rounded, color: Colors.white),
                  onPressed: () => Scaffold.of(context).openDrawer(),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDrawer(BuildContext context, WidgetRef ref) {
    final user = Supabase.instance.client.auth.currentUser;

    return Drawer(
      backgroundColor: const Color(0xFF111725),
      child: SafeArea(
        child: FutureBuilder(
          future: Supabase.instance.client
              .from('profiles')
              .select()
              .eq('id', user?.id ?? '')
              .maybeSingle(),
          builder: (context, snapshot) {
            final data = snapshot.data;
            final name = data?['full_name'] ?? 'User';
            final email = user?.email ?? '';
            final avatarUrl = data?['avatar_url'];

            return Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.primaryColor.withValues(alpha: 0.28),
                        Colors.transparent,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: () => _pickAndUploadAvatar(context),
                        child: CircleAvatar(
                          radius: 38,
                          backgroundColor: Colors.white.withValues(alpha: 0.12),
                          backgroundImage:
                              avatarUrl != null ? NetworkImage(avatarUrl) : null,
                          child: avatarUrl == null
                              ? const Icon(
                                  Icons.person_rounded,
                                  color: Colors.white,
                                  size: 34,
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        email,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    children: [
                      _drawerItem(context, Icons.home_rounded, 'Home', AppRoutes.home),
                      _drawerItem(
                        context,
                        Icons.person_rounded,
                        'Profile',
                        AppRoutes.profile,
                      ),
                      _drawerItem(
                        context,
                        Icons.bookmark_rounded,
                        'Bookmarks',
                        AppRoutes.bookmarks,
                      ),
                      _drawerItem(
                        context,
                        Icons.bar_chart_rounded,
                        'Progress',
                        AppRoutes.progress,
                      ),
                      _drawerItem(
                        context,
                        Icons.qr_code_scanner_rounded,
                        'Scanner',
                        AppRoutes.scanner,
                      ),
                      const SizedBox(height: 16),
                      ListTile(
                        leading:
                            const Icon(Icons.logout_rounded, color: Colors.white),
                        title: const Text(
                          'Logout',
                          style: TextStyle(color: Colors.white),
                        ),
                        onTap: () {
                          ref.read(authNotifierProvider.notifier).signOut();
                        },
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _drawerItem(
    BuildContext context,
    IconData icon,
    String title,
    String route,
  ) {
    return ListTile(
      leading: Icon(icon, color: Colors.white),
      title: Text(title, style: const TextStyle(color: Colors.white)),
      onTap: () {
        Navigator.pop(context);
        context.go(route);
      },
    );
  }

  Future<void> _pickAndUploadAvatar(BuildContext context) async {
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(source: ImageSource.gallery);

      if (file == null) return;

      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      final bytes = await file.readAsBytes();
      final fileName = user.id;

      await Supabase.instance.client.storage
          .from('profile-pictures')
          .uploadBinary(
            fileName,
            bytes,
            fileOptions: const FileOptions(upsert: true),
          );

      final baseUrl = Supabase.instance.client.storage
          .from('profile-pictures')
          .getPublicUrl(fileName);
      final url = '$baseUrl?v=${DateTime.now().millisecondsSinceEpoch}';

      await Supabase.instance.client
          .from('profiles')
          .update({'avatar_url': url})
          .eq('id', user.id);

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to update avatar')),
      );
    }
  }
}

class _ContinueReadingItem {
  final Book book;
  final UserProgress progress;

  const _ContinueReadingItem({
    required this.book,
    required this.progress,
  });
}

class _HeroFeature extends StatelessWidget {
  final Book? book;
  final double horizontalPadding;
  final VoidCallback? onRead;
  final VoidCallback onScan;

  const _HeroFeature({
    required this.book,
    required this.horizontalPadding,
    required this.onRead,
    required this.onScan,
  });

  @override
  Widget build(BuildContext context) {
    return _fadeSlide(
      child: Container(
        height: 430,
        margin: EdgeInsets.fromLTRB(horizontalPadding, 12, horizontalPadding, 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          color: const Color(0xFF151A26),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 28,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (book?.coverUrl != null)
                CachedNetworkImage(
                  imageUrl: book!.coverUrl!,
                  fit: BoxFit.cover,
                )
              else
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF2A3147),
                        Color(0xFF0F121A),
                      ],
                    ),
                  ),
                ),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.1),
                      Colors.black.withValues(alpha: 0.35),
                      Colors.black.withValues(alpha: 0.92),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 18,
                left: 18,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      color: Colors.white.withValues(alpha: 0.12),
                      child: const Text(
                        'Featured Tonight',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 22,
                right: 22,
                bottom: 24,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book?.title ?? 'Scan your first book',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        height: 1.02,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      book != null
                          ? '${book!.author} • ${book!.totalPages > 0 ? '${book!.totalPages} pages' : 'Ready to read'}'
                          : 'Build your library and unlock a richer reading queue.',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 15,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _HeroButton(
                          label: book == null ? 'Scan Book' : 'Read Now',
                          icon: book == null
                              ? Icons.qr_code_scanner_rounded
                              : Icons.play_arrow_rounded,
                          isPrimary: true,
                          onTap: book == null ? onScan : onRead,
                        ),
                        _HeroButton(
                          label: 'Add More',
                          icon: Icons.add_rounded,
                          onTap: onScan,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool isPrimary;

  const _HeroButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    final background =
        isPrimary ? Colors.white : Colors.white.withValues(alpha: 0.14);
    final foreground = isPrimary ? Colors.black : Colors.white;

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: foreground),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: foreground,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  final double horizontalPadding;
  final ValueChanged<String> onChanged;

  const _SearchBar({
    required this.horizontalPadding,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return _fadeSlide(
      delay: 40,
      child: Padding(
        padding: EdgeInsets.fromLTRB(horizontalPadding, 0, horizontalPadding, 10),
        child: TextField(
          style: const TextStyle(color: Colors.white),
          onChanged: onChanged,
          decoration: InputDecoration(
            hintText: 'Search titles, authors, moods...',
            hintStyle: const TextStyle(color: Colors.white54),
            prefixIcon: const Icon(Icons.search_rounded, color: Colors.white),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.08),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide.none,
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          ),
        ),
      ),
    );
  }
}

class _GenreChips extends StatelessWidget {
  final double horizontalPadding;
  final List<String> genres;
  final String? selectedGenre;
  final ValueChanged<String?> onSelect;

  const _GenreChips({
    required this.horizontalPadding,
    required this.genres,
    required this.selectedGenre,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return _fadeSlide(
      delay: 80,
      child: SizedBox(
        height: 52,
        child: ListView(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          scrollDirection: Axis.horizontal,
          children: [
            _chip(
              label: 'All',
              selected: selectedGenre == null,
              onTap: () => onSelect(null),
            ),
            ...genres.map(
              (genre) => _chip(
                label: genre,
                selected: selectedGenre == genre,
                onTap: () => onSelect(genre),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: const Color(0xFFE50914),
        backgroundColor: Colors.white.withValues(alpha: 0.08),
        side: BorderSide.none,
        labelStyle: TextStyle(
          color: Colors.white.withValues(alpha: selected ? 1 : 0.88),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _HomeSection extends StatelessWidget {
  final double horizontalPadding;
  final String title;
  final String subtitle;
  final Widget child;

  const _HomeSection({
    required this.horizontalPadding,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(horizontalPadding, 0, horizontalPadding, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _HomeLoadingState extends StatelessWidget {
  final double horizontalPadding;

  const _HomeLoadingState({required this.horizontalPadding});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const NeverScrollableScrollPhysics(),
      slivers: [
        const SliverAppBar(
          pinned: true,
          backgroundColor: Color(0xAA080B12),
          expandedHeight: 96,
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              18,
              horizontalPadding,
              16,
            ),
            child: Column(
              children: [
                _skeletonBox(height: 430, radius: 28),
                const SizedBox(height: 18),
                _skeletonBox(height: 58, radius: 18),
                const SizedBox(height: 18),
                Row(
                  children: List.generate(
                    3,
                    (index) => Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: index == 2 ? 0 : 10),
                        child: _skeletonBox(height: 42, radius: 999),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Align(
                  alignment: Alignment.centerLeft,
                  child: _skeletonBox(width: 150, height: 24, radius: 10),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 230,
                  child: Row(
                    children: List.generate(
                      2,
                      (index) => Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: index == 1 ? 0 : 14),
                          child: _skeletonBox(height: 230, radius: 24),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HomeErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _HomeErrorState({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_rounded, color: Colors.white70, size: 36),
              const SizedBox(height: 14),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Check your connection and try again.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: onRetry,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContinueReadingCard extends StatelessWidget {
  final Book book;
  final UserProgress progress;
  final VoidCallback onTap;

  const _ContinueReadingCard({
    required this.book,
    required this.progress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final totalPages = book.totalPages <= 0 ? 1 : book.totalPages;
    final currentPage = progress.currentPage <= 0 ? 1 : progress.currentPage;
    final completion = (currentPage / totalPages).clamp(0.0, 1.0);

    return _fadeScale(
      child: SizedBox(
        width: 320,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(24),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                color: const Color(0xFF151A26),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.22),
                    blurRadius: 20,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(24),
                    ),
                    child: SizedBox(
                      width: 118,
                      height: double.infinity,
                      child: book.coverUrl != null
                          ? CachedNetworkImage(
                              imageUrl: book.coverUrl!,
                              fit: BoxFit.cover,
                            )
                          : Container(
                              color: const Color(0xFF22293A),
                              child: const Icon(
                                Icons.book_rounded,
                                color: Colors.white,
                                size: 34,
                              ),
                            ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            book.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            book.author,
                            style: const TextStyle(color: Colors.white70),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Page $currentPage of ${book.totalPages > 0 ? book.totalPages : '?'}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: completion,
                              minHeight: 8,
                              backgroundColor: Colors.white.withValues(alpha: 0.08),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFFE50914),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Icon(
                                Icons.play_circle_fill_rounded,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${(completion * 100).round()}% completed',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeaturedBookCard extends StatelessWidget {
  final Book book;
  final int index;
  final VoidCallback onTap;

  const _FeaturedBookCard({
    required this.book,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _fadeScale(
      child: SizedBox(
        width: 182,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(24),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                color: const Color(0xFF131826),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: book.coverUrl != null
                        ? CachedNetworkImage(
                            imageUrl: book.coverUrl!,
                            fit: BoxFit.cover,
                          )
                        : Container(
                            color: const Color(0xFF252B3A),
                            child: const Icon(
                              Icons.menu_book_rounded,
                              color: Colors.white,
                              size: 40,
                            ),
                          ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.18),
                          Colors.black.withValues(alpha: 0.88),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    top: 14,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            height: 1.08,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          book.author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BookShelfCard extends StatelessWidget {
  final Book book;
  final int index;
  final VoidCallback onTap;

  const _BookShelfCard({
    required this.book,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _fadeScale(
      child: SizedBox(
        width: 150,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(22),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                color: const Color(0xFF121826),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(22),
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: book.coverUrl != null
                            ? CachedNetworkImage(
                                imageUrl: book.coverUrl!,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                color: const Color(0xFF252B3A),
                                child: const Icon(
                                  Icons.book_rounded,
                                  color: Colors.white,
                                  size: 36,
                                ),
                              ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          book.author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String search;
  final String? selectedGenre;

  const _EmptyState({
    required this.search,
    required this.selectedGenre,
  });

  @override
  Widget build(BuildContext context) {
    final detail = search.isNotEmpty
        ? 'No titles matched "$search".'
        : selectedGenre != null
            ? 'No books found in $selectedGenre right now.'
            : 'Your library is empty.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.local_movies_rounded,
              color: Colors.white,
              size: 34,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Nothing to show yet',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 15,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

Widget _fadeSlide({required Widget child, int delay = 0}) {
  return TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: Duration(milliseconds: 420 + delay),
    curve: Curves.easeOutCubic,
    builder: (context, value, _) {
      return Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 18 * (1 - value)),
          child: child,
        ),
      );
    },
  );
}

Widget _fadeScale({required Widget child}) {
  return TweenAnimationBuilder<double>(
    tween: Tween(begin: 0.92, end: 1),
    duration: const Duration(milliseconds: 360),
    curve: Curves.easeOutBack,
    builder: (context, value, _) {
      return Transform.scale(
        scale: value,
        child: Opacity(
          opacity: value.clamp(0.0, 1.0).toDouble(),
          child: child,
        ),
      );
    },
  );
}

Widget _skeletonBox({
  double? width,
  required double height,
  required double radius,
}) {
  return TweenAnimationBuilder<double>(
    tween: Tween(begin: 0.35, end: 0.75),
    duration: const Duration(milliseconds: 1100),
    curve: Curves.easeInOut,
    builder: (context, value, _) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: LinearGradient(
            colors: [
              Colors.white.withValues(alpha: value * 0.22),
              Colors.white.withValues(alpha: value * 0.08),
              Colors.white.withValues(alpha: value * 0.22),
            ],
          ),
        ),
      );
    },
    onEnd: () {},
  );
}
