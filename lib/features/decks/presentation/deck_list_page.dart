import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/responsive_content.dart';
import '../domain/deck.dart';
import 'deck_list_controller.dart';
import 'widgets/deck_tile.dart';

/// The library: every deck as a physical stack in its own hue, laid out
/// as a responsive grid. Search filters instantly on device.
class DeckListPage extends ConsumerWidget {
  const DeckListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decks = ref.watch(deckListControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Decks')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.deckNew),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New deck'),
      ),
      body: switch (decks) {
        AsyncLoading() => const LoadingView(label: 'Loading decks'),
        AsyncError(:final error) => ErrorStateView(
          message: failureFor(error).message,
          onRetry: () => ref.invalidate(deckListControllerProvider),
        ),
        AsyncData(:final value) => _DeckLibrary(decks: value),
      },
    );
  }
}

class _DeckLibrary extends ConsumerStatefulWidget {
  const _DeckLibrary({required this.decks});

  final List<Deck> decks;

  @override
  ConsumerState<_DeckLibrary> createState() => _DeckLibraryState();
}

class _DeckLibraryState extends ConsumerState<_DeckLibrary> {
  final _search = TextEditingController();
  var _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final decks = widget.decks;
    if (decks.isEmpty) {
      return Center(
        child: EmptyStateView(
          title: 'No decks yet',
          message: 'Create a deck to start collecting flashcards.',
          icon: Icons.style_outlined,
          actionLabel: 'Create deck',
          onAction: () => context.push(AppRoutes.deckNew),
        ),
      );
    }
    final query = _query.trim().toLowerCase();
    final visible = query.isEmpty
        ? decks
        : decks
              .where(
                (deck) =>
                    deck.name.toLowerCase().contains(query) ||
                    deck.description.toLowerCase().contains(query),
              )
              .toList();
    final totalCards = decks.fold<int>(0, (sum, d) => sum + d.cardCount);

    return RefreshIndicator(
      onRefresh: () => ref.read(deckListControllerProvider.notifier).refresh(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: ResponsiveContent(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${decks.length} ${decks.length == 1 ? 'deck' : 'decks'} · '
                      '$totalCards ${totalCards == 1 ? 'card' : 'cards'}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    if (decks.length > 3) ...[
                      const SizedBox(height: AppSpacing.smd),
                      TextField(
                        controller: _search,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: 'Search decks',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: () {
                                    _search.clear();
                                    setState(() => _query = '');
                                  },
                                  icon: const Icon(Icons.close_rounded),
                                ),
                        ),
                        onChanged: (value) => setState(() => _query = value),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (visible.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: EmptyStateView(
                  title: 'No matching decks',
                  message: 'Try a different word, or clear the search.',
                  icon: Icons.search_off_rounded,
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md + _gutter(context),
                0,
                AppSpacing.md + _gutter(context),
                112,
              ),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 200,
                  mainAxisSpacing: AppSpacing.lg,
                  crossAxisSpacing: AppSpacing.md,
                  childAspectRatio: 0.62,
                ),
                itemCount: visible.length,
                itemBuilder: (context, index) {
                  final deck = visible[index];
                  return LayoutBuilder(
                    builder: (context, constraints) => DeckTile(
                      key: ValueKey(deck.id),
                      deckId: deck.id,
                      name: deck.name,
                      totalCards: deck.cardCount,
                      subtitle: deck.description,
                      width: constraints.maxWidth,
                      heroTag: 'deck-stack-${deck.id}',
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  double _gutter(BuildContext context) =>
      ((MediaQuery.sizeOf(context).width - AppSpacing.contentMaxWidth) / 2)
          .clamp(0, double.infinity);
}
