# Contract gaps and release blockers

The mobile client contract checks use local user-service revision `efa952b` and live-communication-service revision `93c3f2f`, including the DTOs and authorization behavior used by current flows. Deployed service origins, the target Auth0 tenant settings and native Firebase app configuration are not available in this repository. Local mocks and Android emulator runs do not establish staging behavior. Use test accounts and non-production environments only.

| Feature | Existing starter | Required before production |
|---|---|---|
| Auth | Auth0 native login, credential restore/refresh, DPoP-bound API requests and logout are implemented | The native client must be authorized for the API audience; staging identity, refresh and logout behavior still need verification |
| Profiles | Native onboarding, avatar, language matrix, username availability and edits, and confirmed account deletion | Verify identity privacy, username policy and matrix constraints on staging |
| People | Authenticated search and reciprocal matchmaking, profile reads and connection lists, and visibility-filtered single/batch room presence with direct room entry | Staging verification; the separate batch-profile lookup has no current caller because list/search and live-room snapshot responses include the summaries used by mobile |
| Connections | Authenticated follower/following lists, follow/unfollow, block management, and per-follow live alerts | Verify relationship privacy, notification delivery and pagination on staging |
| Rooms | Native discovery uses keyset HTTP pages merged with realtime updates; creation, durable invitations, host settings, handoff, end-room and host idle keepalive use the live services | Staging; the local service filters personal bans after cursor generation, which can misalign `content` and `cursors` |
| Session | Muted LiveKit join, app-scoped media, joined snapshot reconciliation, leave, host handoff, cursor-paged audience and host/moderator kick/ban | Staging and physical-device lifecycle verification |
| Stage | Role-aware queue, seat, invitation, moderator, mute, Micro-Mic timing/extension and targeted invite responses, adaptive network mode, and native-language context from participant snapshots | Staging and device permission verification |
| Room chat | Server-backed text, reactions, topic/pin and host/moderator moderation | Staging/realtime verification; a separate comment-history call is unnecessary for current rooms because the joined snapshot includes the latest 50 comments and chat state; correction/GIF authoring is not exposed |
| Engagements | Server-backed activities, guesses, story lines, polls, and authorable word chains with host/moderator advance and stop controls | The separate Two Truths submission route remains unused; activity start accepts all three statements together; staging/realtime verification |
| Achievements | Reads progress and badges from the live service; no local earning calculation | Staging verification |
| Preferences | Server-backed theme, language, privacy, notification settings and reset | Verify default DTO and ETag behavior on staging |
| Notifications | Server-backed inbox, unread count, read/delete and SSE replay | FCM registration/revocation and staging delivery verification; native token acquisition needs Firebase app configuration for Android and iOS, which is not present in this repository |
| Private chat | Local prototype only | **No private chat routes in supplied contract.** Separate approved backend specification, safety, message requests, authorization, persistence, real-time delivery and tests required |

The remaining unintegrated route rows also include a separate social-count lookup, which duplicates the public-profile response expanded with `socialStats`, and a Two Truths statements route, which is not needed by the current single-request authoring flow because activity start accepts all three statements and the odd index together. These unused routes remain marked unintegrated in `API_COVERAGE` rather than being presented as release evidence.

Additional UI not backed by the supplied map: private audio calls, translation, ready-made content APIs, standalone report endpoints, and cross-user badge progress. Verify elsewhere or explicitly defer; do not make unsupported buttons appear operational. Room comment reply semantics need DTO verification (not explicitly described). The desktop screenshot is a visual reference, not evidence that every displayed action has a backend route. A production release requires a signed-off gap list; unsupported features must be disabled or absent rather than silently simulated.

The live service delivers a targeted Micro-Mic invitation as a realtime event and exposes no read or replay route for pending invites. The mobile app can respond when it observes the event before it expires; recovery after an offline or reconnect gap needs a service contract.
