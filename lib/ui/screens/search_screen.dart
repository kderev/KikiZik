import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../../core/audio/kikizik_player_controller.dart';
import '../../core/models/music_models.dart';
import '../../core/storage/local_library_store.dart';
import '../../core/ytmusic/ytmusic_service.dart';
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
  final TextEditingController _controller = TextEditingController();
  Timer? _suggestDebounce;

  SearchFilter _filter = SearchFilter.all;
  List<String> _suggestions = const [];
  SearchResults? _results;
  bool _searching = false;
  bool _showSuggestions = false;
  String? _error;
  String _lastSubmittedQuery = '';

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
        if (!mounted || _controller.text.trim() != trimmed) return;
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
      final results = await widget.ytMusic.search(trimmed, filter: targetFilter);
      if (!mounted || _lastSubmittedQuery != trimmed) return;
      setState(() {
        _results = results;
        _searching = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Erreur lors de la recherche ($e)';
        _searching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Recherche',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _controller,
                focusNode: widget.focusNode,
                textInputAction: TextInputAction.search,
                onChanged: _onQueryChanged,
                onSubmitted: (q) => _submitSearch(q),
                decoration: InputDecoration(
                  hintText: 'Titre, artiste, album ou playlist...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _controller.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _controller.clear();
                            setState(() {
                              _suggestions = const [];
                              _showSuggestions = false;
                              _results = null;
                              _error = null;
                            });
                          },
                        )
                      : null,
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
        Divider(height: 1, color: scheme.outline),
        Expanded(child: _buildBody(context, theme, scheme)),
      ],
    );
  }

  Widget _buildBody(BuildContext context, ThemeData theme, ColorScheme scheme) {
    if (_showSuggestions && _suggestions.isNotEmpty) {
      return ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: _suggestions.length,
        itemBuilder: (context, idx) {
          final suggestion = _suggestions[idx];
          return ListTile(
            dense: true,
            leading: Icon(
              Icons.search_rounded,
              size: 18,
              color: scheme.onSurfaceVariant,
            ),
            title: Text(suggestion),
            onTap: () => _submitSearch(suggestion),
          );
        },
      );
    }

    if (_searching) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, style: TextStyle(color: scheme.onSurfaceVariant)),
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: () => _submitSearch(_controller.text),
                child: const Text('Reessayer'),
              ),
            ],
          ),
        ),
      );
    }

    final results = _results;
    if (results == null) {
      final history = widget.library.searchHistory;
      if (history.isEmpty) {
        return Center(
          child: Text(
            'Tape un artiste, un titre ou un album pour commencer.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        );
      }
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Recherches recentes',
            style: theme.textTheme.titleSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: history.map((term) {
              return InputChip(
                label: Text(term),
                onPressed: () => _submitSearch(term),
                onDeleted: () => widget.library.removeSearch(term),
              );
            }).toList(),
          ),
        ],
      );
    }

    if (results.isEmpty) {
      return Center(
        child: Text(
          'Aucun resultat pour "$_lastSubmittedQuery".',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        if (results.tracks.isNotEmpty) ...[
          _sectionTitle(theme, 'Titres'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              children: results.tracks.map((track) {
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
              }).toList(),
            ),
          ),
        ],
        if (results.artists.isNotEmpty) ...[
          _sectionTitle(theme, 'Artistes'),
          SizedBox(
            height: 215,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              itemCount: results.artists.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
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
          ),
        ],
        if (results.albums.isNotEmpty) ...[
          _sectionTitle(theme, 'Albums'),
          SizedBox(
            height: 222,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              itemCount: results.albums.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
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
          ),
        ],
        if (results.playlists.isNotEmpty) ...[
          _sectionTitle(theme, 'Playlists'),
          SizedBox(
            height: 222,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              itemCount: results.playlists.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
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
          ),
        ],
      ],
    );
  }

  Widget _sectionTitle(ThemeData theme, String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
      child: Text(
        label,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
