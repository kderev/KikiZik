import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/audio/kikizik_player_controller.dart';
import '../../core/models/music_models.dart';
import '../../core/storage/local_library_store.dart';
import '../../core/ytmusic/ytmusic_service.dart';
import '../theme/kikizik_theme.dart';
import '../widgets/kiki_ui.dart';
import '../widgets/listening_state.dart';
import '../widgets/media_card.dart';
import '../widgets/track_tile.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.ytMusic,
    required this.player,
    required this.library,
    required this.focusNode,
    required this.onOpenCollection,
    required this.onOpenArtist,
  });

  final YtMusicService ytMusic;
  final KikiZikPlayerController player;
  final LocalLibraryStore library;
  final FocusNode focusNode;
  final void Function(String browseId) onOpenCollection;
  final void Function(String browseId) onOpenArtist;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const _curatedMoods = <({String label, String query, IconData icon})>[
    (
      label: 'Bandes originales',
      query: 'bande originale cinéma',
      icon: Icons.movie_filter_rounded,
    ),
    (
      label: 'Jazz nocturne',
      query: 'jazz nocturne',
      icon: Icons.nightlight_round,
    ),
    (label: 'Synthwave', query: 'synthwave', icon: Icons.auto_awesome_rounded),
    (label: 'French Touch', query: 'french touch', icon: Icons.album_rounded),
    (
      label: 'Lo-fi & Focus',
      query: 'lofi hip hop',
      icon: Icons.headphones_rounded,
    ),
    (
      label: 'Indie Rock',
      query: 'indie rock',
      icon: Icons.electric_bolt_rounded,
    ),
    (
      label: 'Classique',
      query: 'musique classique piano',
      icon: Icons.piano_rounded,
    ),
    (
      label: 'Soul & Funk',
      query: 'soul funk groove',
      icon: Icons.music_note_rounded,
    ),
  ];

  final TextEditingController _controller = TextEditingController();
  Timer? _suggestDebounce;

  SearchFilter _filter = SearchFilter.all;
  List<String> _suggestions = const [];
  SearchResults? _results;
  bool _searching = false;
  bool _showSuggestions = false;
  String? _error;
  String _lastSubmittedQuery = '';
  int _searchToken = 0;

  @override
  void dispose() {
    _suggestDebounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    final trimmed = value.trim();
    _suggestDebounce?.cancel();
    if (trimmed.isEmpty) {
      setState(() {
        _suggestions = const [];
        _showSuggestions = false;
      });
      return;
    }

    setState(() => _showSuggestions = true);
    _suggestDebounce = Timer(const Duration(milliseconds: 220), () async {
      try {
        final items = await widget.ytMusic.fetchSuggestions(trimmed);
        if (!mounted ||
            !_showSuggestions ||
            _controller.text.trim() != trimmed) {
          return;
        }
        setState(() => _suggestions = items);
      } catch (_) {
        // Ignore suggestion errors silently.
      }
    });
  }

  Future<void> _submitSearch(String query, {SearchFilter? filter}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    final targetFilter = filter ?? _filter;
    final token = ++_searchToken;
    _suggestDebounce?.cancel();
    _controller.text = trimmed;
    _controller.selection = TextSelection.collapsed(offset: trimmed.length);

    setState(() {
      _filter = targetFilter;
      _searching = true;
      _showSuggestions = false;
      _error = null;
      _lastSubmittedQuery = trimmed;
    });

    unawaited(widget.library.recordSearch(trimmed));

    try {
      final results = await widget.ytMusic.search(
        trimmed,
        filter: targetFilter,
      );
      if (!mounted || token != _searchToken) return;
      setState(() {
        _results = results;
        _searching = false;
      });
    } catch (_) {
      if (!mounted || token != _searchToken) return;
      setState(() {
        _error = 'Vérifie ta connexion, puis réessaie dans un instant.';
        _searching = false;
      });
    }
  }

  void _clearSearch() {
    _searchToken++;
    _suggestDebounce?.cancel();
    _controller.clear();
    setState(() {
      _suggestions = const [];
      _showSuggestions = false;
      _results = null;
      _error = null;
      _lastSubmittedQuery = '';
      _searching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ScreenHeader(
          eyebrow: 'Catalogue / Exploration',
          title: 'Recherche',
          tagline: 'Un titre, un artiste, une envie du moment.',
          padding: EdgeInsets.fromLTRB(28, 28, 28, 16),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: TextField(
                  controller: _controller,
                  focusNode: widget.focusNode,
                  textInputAction: TextInputAction.search,
                  onChanged: _onQueryChanged,
                  onSubmitted: (q) => _submitSearch(q),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: k.text,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Titre, artiste, album ou playlist…',
                    prefixIcon: Padding(
                      padding: const EdgeInsets.only(left: 14, right: 10),
                      child: Icon(
                        Icons.search_rounded,
                        size: 21,
                        color: k.accent,
                      ),
                    ),
                    prefixIconConstraints: const BoxConstraints(minWidth: 44),
                    suffixIcon: _controller.text.isNotEmpty
                        ? IconButton(
                            tooltip: 'Effacer la recherche',
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: _clearSearch,
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: SearchFilter.values.map((f) {
                    final selected = _filter == f;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(f.label),
                        selected: selected,
                        onSelected: (_) {
                          setState(() => _filter = f);
                          if (_controller.text.trim().isNotEmpty) {
                            _submitSearch(_controller.text, filter: f);
                          }
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: k.line),
        Expanded(child: _buildBody(context, k)),
      ],
    );
  }

  Widget _buildBody(BuildContext context, KikiPalette k) {
    if (_showSuggestions && _suggestions.isNotEmpty) {
      return ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        itemCount: _suggestions.length,
        itemBuilder: (context, idx) {
          final suggestion = _suggestions[idx];
          return ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListTile(
              dense: true,
              leading: Icon(Icons.search_rounded, size: 18, color: k.accent),
              title: Text(
                suggestion,
                style: TextStyle(color: k.text, fontWeight: FontWeight.w500),
              ),
              trailing: Icon(
                Icons.north_west_rounded,
                size: 16,
                color: k.textFaint,
              ),
              onTap: () => _submitSearch(suggestion),
            ),
          );
        },
      );
    }

    if (_searching) {
      return const ListeningState(title: 'Recherche dans le catalogue…');
    }

    if (_error != null) {
      return ListeningState(
        icon: Icons.cloud_off_rounded,
        title: 'Recherche indisponible',
        description: _error,
        action: FilledButton.icon(
          icon: const Icon(Icons.refresh_rounded, size: 18),
          onPressed: () {
            final query = _controller.text.trim().isNotEmpty
                ? _controller.text
                : _lastSubmittedQuery;
            _submitSearch(query);
          },
          label: const Text('Réessayer'),
        ),
      );
    }

    final results = _results;
    if (results == null) {
      return _buildDiscoveryEmpty(context, k);
    }

    if (results.isEmpty) {
      return ListeningState(
        icon: Icons.search_off_rounded,
        title: 'Aucun résultat pour « $_lastSubmittedQuery »',
        description: 'Essaie un autre terme ou change de filtre.',
        action: OutlinedButton(
          onPressed: _clearSearch,
          child: const Text('Nouvelle recherche'),
        ),
      );
    }

    var sectionIndex = 0;
    return CustomScrollView(
      slivers: [
        if (results.tracks.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: SectionHeader(index: ++sectionIndex, title: 'Titres'),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            sliver: SliverList.builder(
              itemCount: results.tracks.length,
              itemBuilder: (_, index) {
                final track = results.tracks[index];
                return TrackTile(
                  track: track,
                  library: widget.library,
                  isCurrent: widget.player.currentTrack?.id == track.id,
                  isPlaying: widget.player.isPlaying,
                  onTap: () => widget.player.playTrack(track),
                  onPlayNext: () => widget.player.playNext(track),
                  onAddToQueue: () => widget.player.addToQueue(track),
                  onOpenArtist: widget.onOpenArtist,
                  onOpenAlbum: widget.onOpenCollection,
                );
              },
            ),
          ),
        ],
        SliverList.list(
          children: [
            if (results.artists.isNotEmpty) ...[
              SectionHeader(index: ++sectionIndex, title: 'Artistes'),
              MediaShelf(
                itemCount: results.artists.length,
                itemBuilder: (_, idx) {
                  final artist = results.artists[idx];
                  return MediaCard(
                    title: artist.name,
                    subtitle: artist.subtitle ?? 'Artiste',
                    thumbnailUrl: artist.thumbnailUrl,
                    isCircular: true,
                    fallbackIcon: Icons.person_rounded,
                    onTap: () => widget.onOpenArtist(artist.id),
                  );
                },
              ),
            ],
            if (results.albums.isNotEmpty) ...[
              SectionHeader(index: ++sectionIndex, title: 'Albums'),
              MediaShelf(
                itemCount: results.albums.length,
                itemBuilder: (_, idx) {
                  final album = results.albums[idx];
                  return MediaCard(
                    title: album.title,
                    subtitle: album.subtitle,
                    thumbnailUrl: album.thumbnailUrl,
                    fallbackIcon: Icons.album_rounded,
                    onTap: () => widget.onOpenCollection(album.id),
                  );
                },
              ),
            ],
            if (results.playlists.isNotEmpty) ...[
              SectionHeader(index: ++sectionIndex, title: 'Playlists'),
              MediaShelf(
                itemCount: results.playlists.length,
                itemBuilder: (_, idx) {
                  final playlist = results.playlists[idx];
                  return MediaCard(
                    title: playlist.title,
                    subtitle: playlist.author,
                    thumbnailUrl: playlist.thumbnailUrl,
                    fallbackIcon: Icons.queue_music_rounded,
                    onTap: () => widget.onOpenCollection(playlist.id),
                  );
                },
              ),
            ],
            const SizedBox(height: 40),
          ],
        ),
      ],
    );
  }

  Widget _buildDiscoveryEmpty(BuildContext context, KikiPalette k) {
    final history = widget.library.searchHistory;

    return ListView(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 40),
      children: [
        if (history.isNotEmpty) ...[
          Eyebrow('Recherches récentes', color: k.textSoft),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: history.map((term) {
              return InputChip(
                avatar: Icon(Icons.history_rounded, size: 16, color: k.accent),
                label: Text(term),
                onPressed: () => _submitSearch(term),
                onDeleted: () => widget.library.removeSearch(term),
              );
            }).toList(),
          ),
          const SizedBox(height: 30),
        ],
        const Eyebrow('Ambiances & idées d’écoute'),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 900
                ? 4
                : constraints.maxWidth >= 540
                ? 2
                : 1;
            const gap = 12.0;
            final cardWidth = (constraints.maxWidth - gap * (cols - 1)) / cols;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (var i = 0; i < _curatedMoods.length; i++)
                  SizedBox(
                    width: cardWidth,
                    child: _MoodCard(
                      index: i + 1,
                      label: _curatedMoods[i].label,
                      icon: _curatedMoods[i].icon,
                      onTap: () => _submitSearch(_curatedMoods[i].query),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _MoodCard extends StatelessWidget {
  const _MoodCard({
    required this.index,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final int index;
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;
    return Hoverable(
      cursor: SystemMouseCursors.click,
      builder: (context, hovered) => Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: hovered ? k.elevated : k.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: hovered ? k.lineStrong : k.line),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: hovered
                        ? k.gold
                        : k.gold.withValues(alpha: k.isDark ? 0.14 : 0.22),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: hovered ? KikiZikColors.onGold : k.accent,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        index.toString().padLeft(2, '0'),
                        style: KikiText.mono(color: k.textFaint, size: 10.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                          color: hovered ? k.accent : k.text,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: hovered ? k.accent : k.textFaint,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
