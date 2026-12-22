import 'dart:async';

import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/data/room_gif_search.dart';
import 'package:sadafm_mobile/features/rooms/models/room_gif.dart';

class RoomGifPicker extends StatefulWidget {
  const RoomGifPicker({
    required this.apiKey,
    required this.customerId,
    required this.language,
    super.key,
  });

  const RoomGifPicker.offline({super.key})
    : apiKey = null,
      customerId = null,
      language = null;

  final String? apiKey, customerId, language;

  @override
  State<RoomGifPicker> createState() => _RoomGifPickerState();
}

class _RoomGifPickerState extends State<RoomGifPicker> {
  final _query = TextEditingController();
  final _resultsScroll = ScrollController();
  http.Client? _client;
  RoomGifSearch? _search;
  Timer? _debounce;
  List<RoomGif> _results = const [];
  bool _loading = false;
  bool _failed = false;
  int _request = 0;
  bool get _offline => _search == null;

  @override
  void initState() {
    super.initState();
    if (widget.apiKey case final key?) {
      final client = http.Client();
      _client = client;
      _search = RoomGifSearch(client: client, apiKey: key);
      unawaited(_load(++_request));
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search?.cancel();
    _client?.close();
    _query.dispose();
    _resultsScroll.dispose();
    super.dispose();
  }

  void _changed(String _) {
    final request = ++_request;
    _debounce?.cancel();
    _search?.cancel();
    if (_resultsScroll.hasClients) _resultsScroll.jumpTo(0);
    setState(() {
      _loading = !_offline;
      _failed = false;
    });
    if (!_offline) {
      _debounce = Timer(
        const Duration(milliseconds: 350),
        () => _load(request),
      );
    }
  }

  Future<void> _load(int request) async {
    final search = _search;
    if (search == null) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final results = await search.search(
        _query.text,
        customerId: widget.customerId,
        locale: RoomGifSearch.localeForLanguage(widget.language ?? ''),
      );
      if (!mounted || request != _request) return;
      setState(() {
        _results = results;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  List<RoomGif> _samples(BuildContext context, String query) {
    final l = context.l;
    return [
          (
            id: 'wave',
            title: l.roomGifHello,
            keywords: 'wave hi hello salut hola welcome',
          ),
          (
            id: 'laugh',
            title: l.roomGifLaugh,
            keywords: 'laugh funny rire risa lol',
          ),
          (
            id: 'thanks',
            title: l.roomGifThanks,
            keywords: 'thanks heart love merci gracias شكر',
          ),
          (
            id: 'cheer',
            title: l.roomGifExcited,
            keywords: 'excited celebration cheer bravo super fiesta حماس',
          ),
          (
            id: 'idea',
            title: l.roomGifNiceIdea,
            keywords: 'idea tip lightbulb idée consejo فكرة',
          ),
          (
            id: 'coffee',
            title: l.roomGifCoffee,
            keywords: 'coffee café pause قهوة',
          ),
        ]
        .where(
          (sample) =>
              query.isEmpty ||
              sample.title.toLowerCase().contains(query) ||
              sample.keywords.contains(query),
        )
        .map((sample) => RoomGif.asset(id: sample.id, title: sample.title))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final query = _query.text.trim().toLowerCase();
    final results = _offline ? _samples(context, query) : _results;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SafeArea(
        top: false,
        child: FractionallySizedBox(
          heightFactor: keyboard > 0 ? .94 : .70,
          child: CustomScrollView(
            controller: _resultsScroll,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  Space.md,
                  Space.xs,
                  Space.sm,
                  Space.sm,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: Space.sm,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: InputDecorationTheme(
                              filled: false,
                              constraints: const BoxConstraints(),
                              child: SearchBar(
                                key: const ValueKey('room-gif-search'),
                                controller: _query,
                                onChanged: _changed,
                                textInputAction: TextInputAction.search,
                                leading: const Icon(Icons.search),
                                hintText: l.searchGifs,
                                trailing: [
                                  if (query.isNotEmpty)
                                    IconButton(
                                      tooltip: l.clearSearch,
                                      onPressed: () {
                                        _query.clear();
                                        _changed('');
                                      },
                                      icon: const Icon(Icons.clear),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: l.close,
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: Space.xs,
                        runSpacing: Space.xxs,
                        children: [
                          for (final shortcut in [
                            l.roomGifLaugh,
                            l.roomGifThanks,
                            l.roomGifExcited,
                          ])
                            ChoiceChip(
                              label: Text(shortcut),
                              selected: query == shortcut.toLowerCase(),
                              showCheckmark: true,
                              shape: query == shortcut.toLowerCase()
                                  ? SadaShapes.pill
                                  : SadaShapes.small,
                              chipAnimationStyle:
                                  SadaMotion.shouldReduceMotion(context)
                                  ? ChipAnimationStyle(
                                      enableAnimation:
                                          AnimationStyle.noAnimation,
                                      selectAnimation:
                                          AnimationStyle.noAnimation,
                                      avatarDrawerAnimation:
                                          AnimationStyle.noAnimation,
                                    )
                                  : null,
                              onSelected: (selected) {
                                _query.text = selected ? shortcut : '';
                                _changed(_query.text);
                              },
                            ),
                        ],
                      ),
                      if (query.isEmpty && !_loading && !_failed)
                        Text(
                          _offline ? l.gifs : l.roomGifTrending,
                          style: context.text.labelLarge,
                        ),
                    ],
                  ),
                ),
              ),
              if (_loading || _failed || results.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: _loading
                        ? const SadaLoadingIndicator(expressive: true)
                        : _failed
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(l.gifSearchFailed),
                              TextButton(
                                onPressed: () => _load(++_request),
                                child: Text(l.tryAgain),
                              ),
                            ],
                          )
                        : Text(l.noGifs),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.md,
                    0,
                    Space.md,
                    Space.md,
                  ),
                  sliver: SliverGrid.builder(
                    key: const ValueKey('room-gif-results'),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 220,
                          childAspectRatio: 1.6,
                          mainAxisSpacing: Space.sm,
                          crossAxisSpacing: Space.sm,
                        ),
                    itemCount: results.length,
                    itemBuilder: (context, index) =>
                        _tile(context, results[index]),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, RoomGif gif) {
    final title = gif.title.isEmpty ? context.l.gif : gif.title;
    final poster = gif.stillUrl;
    Widget fallback() => Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.sm),
        child: Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
    return Semantics(
      button: true,
      label: title,
      child: Card.filled(
        color: context.colors.surfaceContainer,
        clipBehavior: Clip.antiAlias,
        shape: SadaShapes.medium,
        child: InkWell(
          key: ValueKey('room-gif-tile-${gif.id}'),
          onTap: () => Navigator.pop(context, gif),
          child: ExcludeSemantics(
            child: SizedBox.expand(
              child: poster == null
                  ? fallback()
                  : gif.isAsset
                  ? Image.asset(
                      poster,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => fallback(),
                    )
                  : Image.network(
                      poster,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => fallback(),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
