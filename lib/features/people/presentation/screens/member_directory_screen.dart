import 'package:go_router/go_router.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/connections/data/connections_api.dart';
import 'package:sadafm_mobile/features/people/models/member_page.dart';
import 'package:sadafm_mobile/features/people/presentation/providers/member_directory.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class MemberDirectoryScreen extends ConsumerStatefulWidget {
  const MemberDirectoryScreen({this.list = 'matches', super.key});
  final String list;
  @override
  ConsumerState<MemberDirectoryScreen> createState() => _DirectoryState();
}

class _DirectoryState extends ConsumerState<MemberDirectoryScreen> {
  Timer? debounce;
  String term = '';
  final extra = <MemberQuery>[];
  final busy = <String>{};
  @override
  void dispose() {
    debounce?.cancel();
    super.dispose();
  }

  Future<void> follow(MemberSummary person) async {
    if (!busy.add(person.id)) return;
    setState(() {});
    try {
      await ConnectionsApi(ref.read(userClientProvider))
          .follow(person.id, !person.following);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(requestMessage(context, e))));
      }
    } finally {
      if (mounted) {
        ref.invalidate(memberPageProvider);
        setState(() {
          busy.remove(person.id);
          extra.clear();
        });
      }
    }
  }

  @override
  Widget build(BuildContext c) {
    final imageOrigin = Uri.parse(ref.watch(configurationProvider).userOrigin);
    final root = (
      term: term,
      list: widget.list,
      afterTime: null as String?,
      afterId: null as String?,
      page: 0,
    );
    final pages = [root, ...extra];
    return Scaffold(
      appBar: AppBar(
        title: Text(switch (widget.list) {
          'following' => c.l.following,
          'followers' => c.l.followers,
          _ => c.l.people,
        }),
      ),
      body: SafeArea(
        child: PageBody(
          children: [
            if (widget.list == 'matches') ...[
              Text(c.l.findPartner, style: c.text.headlineMedium),
              const SizedBox(height: 16),
              TextField(
                maxLength: 50,
                decoration: InputDecoration(
                  labelText: c.l.search,
                  prefixIcon: const Icon(Icons.search),
                ),
                onChanged: (v) {
                  debounce?.cancel();
                  debounce = Timer(const Duration(milliseconds: 300), () {
                    if (mounted) {
                      setState(() {
                        term = v.trim();
                        extra.clear();
                      });
                    }
                  });
                },
              ),
            ],
            for (final key in pages)
              ref
                  .watch(memberPageProvider(key))
                  .when(
                    loading: () => const LinearProgressIndicator(),
                    error: (e, _) =>
                        e is ApiFailure &&
                            e.problemType ==
                                'urn:SadaFM:user:problem:no-learning-language'
                        ? Text(c.l.matchNeedsLanguage)
                        : RequestFeedback(
                            e,
                            () => ref.invalidate(memberPageProvider(key)),
                          ),
                    data: (p) => Column(
                      children: [
                        if (key == root && p.members.isEmpty)
                          EmptyContent(
                            icon: Icons.people_outline,
                            text: switch (widget.list) {
                              'following' => c.l.noFollowing,
                              'followers' => c.l.noFollowers,
                              _ => c.l.noPeople,
                            },
                          ),
                        for (final member in p.members)
                          ListTile(
                            onTap: () => c.push(
                              '/people/${Uri.encodeComponent(member.id)}',
                            ),
                            isThreeLine: member.liveRoomId != null,
                            contentPadding: EdgeInsets.zero,
                            leading: PersonAvatar(
                              member.name,
                              imageUrl: member.avatarUrl,
                              imageOrigin: imageOrigin,
                            ),
                            title: Text(member.name),
                            subtitle: member.liveRoomId == null
                                ? Text(
                                    '@${member.username} · ${languageLabel(c, member.language)}',
                                  )
                                : Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '@${member.username} · ${languageLabel(c, member.language)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      TextButton.icon(
                                        style: TextButton.styleFrom(
                                          alignment: Alignment.centerLeft,
                                          padding: EdgeInsets.zero,
                                          minimumSize: const Size(0, 48),
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                          visualDensity: VisualDensity.compact,
                                        ),
                                        onPressed: () => c.push(
                                          '/room/${Uri.encodeComponent(member.liveRoomId!)}',
                                        ),
                                        icon: const Icon(
                                          Icons.headphones,
                                          size: 18,
                                        ),
                                        label: Text(c.l.joinLiveRoom),
                                      ),
                                    ],
                                  ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (widget.list == 'following' &&
                                    member.following)
                                  IconButton(
                                    tooltip: c.l.liveNotifications,
                                    onPressed: () => showModalBottomSheet<void>(
                                      context: c,
                                      useSafeArea: true,
                                      isScrollControlled: true,
                                      builder: (_) => _LiveNotificationsSheet(
                                        member: member,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.notifications_active_outlined,
                                    ),
                                  ),
                                IconButton.filledTonal(
                                  tooltip: member.following
                                      ? c.l.unfollow
                                      : c.l.follow,
                                  onPressed: busy.contains(member.id)
                                      ? null
                                      : () => follow(member),
                                  icon: Icon(
                                    member.following
                                        ? Icons.person_remove_outlined
                                        : Icons.person_add_alt,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (key == pages.last && p.next != null)
                          TextButton(
                            onPressed: () => setState(() => extra.add(p.next!)),
                            child: Text(c.l.showMore),
                          ),
                      ],
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

class _LiveNotificationsSheet extends ConsumerStatefulWidget {
  const _LiveNotificationsSheet({required this.member});
  final MemberSummary member;

  @override
  ConsumerState<_LiveNotificationsSheet> createState() =>
      _LiveNotificationsSheetState();
}

class _LiveNotificationsSheetState
    extends ConsumerState<_LiveNotificationsSheet> {
  bool loading = true;
  bool saving = false;
  bool? muted;
  Object? error;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(load);
  }

  Future<bool> _readMuted() async {
    final response = await ConnectionsApi(ref.read(userClientProvider))
        .liveNotifications(widget.member.id);
    final data = response.data;
    if (data is! Map<String, dynamic> || data['muted'] is! bool) {
      throw const FormatException('Invalid live notification preference');
    }
    return data['muted'] as bool;
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final value = await _readMuted();
      if (mounted) setState(() => muted = value);
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> setMuted(bool value) async {
    if (saving || loading) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await ConnectionsApi(ref.read(userClientProvider))
          .updateLiveNotifications(widget.member.id, muted: value);
      if (mounted) setState(() => muted = value);
    } catch (e) {
      try {
        final current = await _readMuted();
        if (current == value) {
          if (mounted) setState(() => muted = current);
          return;
        }
      } catch (_) {
        // Keep the original write error if reconciliation also fails.
      }
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      20,
      16,
      20,
      MediaQuery.viewInsetsOf(context).bottom + 40,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (loading)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.l.liveNotifications, style: context.text.titleLarge),
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
          )
        else if (error != null)
          RequestFeedback(error!, load)
        else if (muted != null)
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(context.l.liveNotifications),
            subtitle: Text(
              context.l.liveNotificationsDescription(widget.member.name),
            ),
            value: !muted!,
            onChanged: saving ? null : (enabled) => setMuted(!enabled),
          ),
      ],
    ),
  );
}
