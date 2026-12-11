# Contract gaps and release blockers

The supplied controller route map is authoritative for method/path, described limits and access. It does not contain full DTO schemas, base URLs, Auth0 issuer/audience/client settings, internal UUID claim name, error field schema, feature catalog, state-and-realtime.md or actual payload examples. Obtain these from the audited revisions before implementing serializers. Do not invent request properties, status enums, event names or endpoint URLs. Use test accounts and non-production environments only.

| Feature | Existing starter | Required before production |
|---|---|---|
| Auth | Demo only | Auth0 native PKCE flow, refresh, verified principal, logout and account switching; configuration and token lifecycle |
| Profiles | Native onboarding, avatar, language matrix, username availability and edits, and confirmed account deletion | Verify identity privacy, username policy and matrix constraints on staging |
| People | Demo | Search and reciprocal matchmaking, real pagination, batch lookup, presence privacy, relationship state |
| Connections | Authenticated follower/following lists, follow/unfollow, block management, and per-follow live alerts | Verify relationship privacy, notification delivery and pagination on staging |
| Rooms | Demo | Create, list, patch, close, invites, host transfer, keepalive, presence and feed |
| Session | Demo | Real LiveKit tokens, joined snapshot, leave, host succession, audience cursor, kick/ban, audio lifecycle |
| Stage | Demo microphone | All queue, seat, moderator, invitation, network mode and Micro-Mic controls |
| Room chat | Demo text | TEXT/CORRECTION/GIF, mention limits, reactions, topic/pin, moderation and mute; event reconciliation |
| Engagements | Demo selector | All mode-specific DTOs, permissions, timers, revisions, polls, guesses, story lines, reveal restrictions |
| Achievements | Demo | Read gamification aggregate from live service; no local earning calculation |
| Preferences | Server-backed theme, language, privacy, notification settings and reset | Verify default DTO and ETag behavior on staging |
| Notifications | Demo | Inbox, unread count, read/delete semantics, SSE replay, FCM registration and revocation |
| Private chat | Local prototype only | **No private chat routes in supplied contract.** Separate approved backend specification, safety, message requests, authorization, persistence, real-time delivery and tests required |

Additional UI not backed by the supplied map: private audio calls, translation, ready-made content APIs, standalone report endpoints, and cross-user badge progress. Verify elsewhere or explicitly defer; do not make unsupported buttons appear operational. Room comment reply semantics need DTO verification (not explicitly described). The desktop screenshot is a visual reference, not evidence that every displayed action has a backend route. A production release requires a signed-off gap list; unsupported features must be disabled or absent rather than silently simulated.
