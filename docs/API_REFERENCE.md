# Audited API route inventory
Source: user-provided HTTP and realtime route map (10 December 2026). Paths normalized to full /api/v1 paths. Each method is counted separately. This is a route inventory, not an OpenAPI definition. Client wiring and verification evidence are tracked in API_COVERAGE.csv.

## Identity
| Method | Path | Contract |
|---|---|---|
| POST | `/api/v1/users/me` | Create profile; displayName, nativeLanguage, gender required; username optional; 201 |
| GET | `/api/v1/users/me` | Owner profile, including username, interests, learning objectives, availability and timezone |
| PATCH | `/api/v1/users/me` | Partial profile edit; username uses the 3–30 lowercase handle rule and server change interval; supplied `learningLanguages`, `interests`, `learningObjectives` and `availability` lists replace their stored values. Interests cap at 8, objectives at 4 and availability at 28 ISO weekday/slot entries. Omitted fields are preserved; empty lists clear a field. An empty timezone clears it. |
| DELETE | `/api/v1/users/me` | Idempotently delete the owner profile and related data; Auth0 identity deletion is best-effort and server-configured; 204 |
| GET | `/api/v1/users/username-available` | Authenticated username query; returns `username` and caller-specific `available`; 3–30 lowercase letters, digits, underscore or dot |
| GET | `/api/v1/users/{userId}` | Public profile; expand=socialStats; omit gender; returns public interests, learning objectives, availability and timezone. A signed-in viewer may receive their own match explanation. |
| POST | `/api/v1/users/batch` | Up to 500 IDs |
| GET | `/api/v1/users/search` | Prefix q max 50; size 1–50 default 20 |
| GET | `/api/v1/users/matchmaking` | nativeLang, learningLang, size 1–100 default 20; paired afterCreatedAt and afterId; includes server-scored `matchExplanation` reason codes and values |
| GET | `/api/v1/users/me/languages` | Owner language matrix with native languages and learning proficiency |
| GET | `/api/v1/users/{userId}/languages` | Public language matrix with native languages and learning proficiency |
| POST | `/api/v1/users/me/languages` | Add/update learning entry; proficiency defaults to BEGINNER; list write limit 20; configurable total |
| DELETE | `/api/v1/users/me/languages/{languageCode}` | Remove listed language; primary native language is protected by the service |
| PUT | `/api/v1/users/me/avatar` | Authenticated raw JPEG/PNG owner upload |
| GET | `/api/v1/users/{userId}/avatar/{version}` | Anonymous versioned avatar; current immutable; older resolves current short cache |

## Social
| Method | Path | Contract |
|---|---|---|
| GET | `/api/v1/users/{userId}/follow/live-notifications` | Read caller-specific `muted` state for a followed member |
| PATCH | `/api/v1/users/{userId}/follow/live-notifications` | Body `{"muted": boolean}`; update is 204 |
| POST | `/api/v1/users/{userId}/follow` | Follow/unfollow; no self follow |
| DELETE | `/api/v1/users/{userId}/follow` | Follow/unfollow; no self follow |
| GET | `/api/v1/users/{userId}/followers` | Zero-based offset page, newest first |
| GET | `/api/v1/users/{userId}/following` | Zero-based offset page, newest first |
| GET | `/api/v1/users/{userId}/social` | Social counts |
| POST | `/api/v1/users/{userId}/block` | Block/unblock |
| DELETE | `/api/v1/users/{userId}/block` | Block/unblock |
| GET | `/api/v1/users/me/blocks` | At most 500 IDs |

## Preferences
| Method | Path | Contract |
|---|---|---|
| GET | `/api/v1/users/me/preferences` | ETag; If-None-Match; 304; private cache keyed by principal |
| PATCH | `/api/v1/users/me/preferences` | Merge Patch or application/json |
| DELETE | `/api/v1/users/me/preferences` | Reset defaults; returns the reset preference DTO and fresh ETag |

## Notifications
| Method | Path | Contract |
|---|---|---|
| GET | `/api/v1/notifications` | Paired cursor; size 1–50 default 20 |
| GET | `/api/v1/notifications/unread-count` | Authoritative unread count |
| PATCH | `/api/v1/notifications/{id}/read` | Mark one read |
| POST | `/api/v1/notifications/mark-all-read` | Legacy bulk read; preserve history |
| POST | `/api/v1/notifications/mark-read-through/{id}` | Mark the caller’s inbox through its loaded snapshot anchor; newer alerts stay unread |
| DELETE | `/api/v1/notifications/{id}` | Delete one |
| DELETE | `/api/v1/notifications` | filter all/unread/live/social |
| GET | `/api/v1/notifications/stream` | Authenticated SSE; Last-Event-ID replay up to 100 missed inbox rows |
| POST | `/api/v1/notifications/push-subscriptions` | Register FCM token for authenticated caller; JSON token (10–4096 characters, FCM token alphabet), optional platform (max 24); 204 |
| DELETE | `/api/v1/notifications/push-subscriptions` | Revoke caller’s FCM token; JSON token body preferred to avoid URL logging; 204 |

## Discovery
| Method | Path | Contract |
|---|---|---|
| POST | `/api/v1/voice-rooms` | Create/reconcile caller single active room; 201 session |
| GET | `/api/v1/voice-rooms` | targetLanguage, size 1–100 default 20, paired cursor, expand=speakers |
| GET | `/api/v1/voice-rooms/{roomId}` | Active metadata; optional speakers |
| PATCH | `/api/v1/voice-rooms/{roomId}` | Host title/topic/stage-seat update |
| DELETE | `/api/v1/voice-rooms/{roomId}` | Host closes; 204 before asynchronous cleanup |
| POST | `/api/v1/voice-rooms/{roomId}/transfer-host` | Host transfers to an active participant with `{"toUserId":"<participantId>"}`; 204 |
| POST | `/api/v1/voice-rooms/{roomId}/keepalive` | Host resets solo idle countdown |
| POST | `/api/v1/voice-rooms/{roomId}/invites` | Participant sends durable invite; no self or banned target |
| GET | `/api/v1/voice-rooms/presence/{userId}` | Visibility-filtered presence |
| POST | `/api/v1/voice-rooms/presence/batch` | Up to 500 users |
| GET | `/api/v1/voice-rooms/feed` | SSE snapshot then open/update/close/live-stat and ping; reconnect fresh snapshot; targetLanguage, or availabilityRoomIds (up to 64 UUIDs) for authenticated exact-ID ROOM_AVAILABILITY snapshots |

## Session
| Method | Path | Contract |
|---|---|---|
| POST | `/api/v1/voice-rooms/{roomId}/participants/join` | Join/rejoin; room, LiveKit URL/token, role, publish/mute, snapshot |
| GET | `/api/v1/voice-rooms/{roomId}/participants/snapshot` | Joined; reconcile stage, queue, moderators, invites, chat/topic, activity/poll on reconnect |
| POST | `/api/v1/voice-rooms/{roomId}/participants/leave` | Joined; optional host successorUserId if others remain; 204 |
| GET | `/api/v1/voice-rooms/{roomId}/participants` | Signed-in summaries |
| GET | `/api/v1/voice-rooms/{roomId}/participants/audience` | Joined; opaque cursor; 20 per page |
| DELETE | `/api/v1/voice-rooms/{roomId}/participants/{targetUserId}` | Host kick and ban |

## Stage
| Method | Path | Contract |
|---|---|---|
| POST | `/api/v1/voice-rooms/{roomId}/stage/join` | Eligible joined user claims seat |
| POST | `/api/v1/voice-rooms/{roomId}/stage/leave` | Vacate seat |
| POST | `/api/v1/voice-rooms/{roomId}/stage/raise-hand` | Member queue enter/leave; no host/mod queue |
| DELETE | `/api/v1/voice-rooms/{roomId}/stage/raise-hand` | Member queue enter/leave; no host/mod queue |
| DELETE | `/api/v1/voice-rooms/{roomId}/stage/raise-hand/{targetUserId}` | Host/mod dismiss |
| POST | `/api/v1/voice-rooms/{roomId}/stage/promote/{targetUserId}` | Host/mod; optional MICRO_MIC |
| POST | `/api/v1/voice-rooms/{roomId}/stage/invite/{targetUserId}` | Host/mod send/cancel ephemeral invitation |
| DELETE | `/api/v1/voice-rooms/{roomId}/stage/invite/{targetUserId}` | Host/mod send/cancel ephemeral invitation |
| POST | `/api/v1/voice-rooms/{roomId}/stage/invite/accept` | Invited listener accepts muted seat |
| POST | `/api/v1/voice-rooms/{roomId}/stage/invite/decline` | Invited listener declines |
| POST | `/api/v1/voice-rooms/{roomId}/stage/mute/{targetUserId}` | Host/mod mute/unmute present speaker |
| DELETE | `/api/v1/voice-rooms/{roomId}/stage/mute/{targetUserId}` | Host/mod mute/unmute present speaker |
| POST | `/api/v1/voice-rooms/{roomId}/stage/demote/{targetUserId}` | Host/mod step down |
| POST | `/api/v1/voice-rooms/{roomId}/stage/moderator/{targetUserId}` | Host assign/revoke; max five |
| DELETE | `/api/v1/voice-rooms/{roomId}/stage/moderator/{targetUserId}` | Host assign/revoke; max five |
| POST | `/api/v1/voice-rooms/{roomId}/stage/network-mode` | Joined low-bandwidth subscriptions |
| PUT | `/api/v1/voice-rooms/{roomId}/stage/self-mute` | Seated speaker; Hot Seat policy can forbid unmute |
| POST | `/api/v1/voice-rooms/{roomId}/stage/micro-mic` | Host/mod enable/disable |
| POST | `/api/v1/voice-rooms/{roomId}/stage/micro-mic/join` | Eligible listener joins muted |
| POST | `/api/v1/voice-rooms/{roomId}/stage/micro-mic/extend/{targetUserId}` | Host/mod extends soft pass |
| POST | `/api/v1/voice-rooms/{roomId}/stage/invite/respond` | Invited listener accept/pass targeted mic invite |

## Room Chat
| Method | Path | Contract |
|---|---|---|
| GET | `/api/v1/voice-rooms/{roomId}/comments` | Joined; last 50, pinned topic, reaction and mute state |
| POST | `/api/v1/voice-rooms/{roomId}/comments` | Joined unmuted; TEXT/CORRECTION/GIF; content max 500, mentions max 10; 201 |
| PUT | `/api/v1/voice-rooms/{roomId}/comments/{commentId}/reaction` | Joined unmuted; one reaction per caller |
| DELETE | `/api/v1/voice-rooms/{roomId}/comments/{commentId}/reaction` | Joined unmuted; one reaction per caller |
| DELETE | `/api/v1/voice-rooms/{roomId}/comments/{commentId}` | Host/mod; moderator cannot delete host comment |
| POST | `/api/v1/voice-rooms/{roomId}/comments/mute/{targetUserId}` | Host/mod chat mute |
| DELETE | `/api/v1/voice-rooms/{roomId}/comments/mute/{targetUserId}` | Host/mod chat mute |
| PUT | `/api/v1/voice-rooms/{roomId}/comments/topic` | Host/mod pinned topic |
| DELETE | `/api/v1/voice-rooms/{roomId}/comments/topic` | Host/mod pinned topic |
| PUT | `/api/v1/voice-rooms/{roomId}/comments/{commentId}/pin` | Host/mod pinned comment |
| DELETE | `/api/v1/voice-rooms/{roomId}/comments/{commentId}/pin` | Host/mod pinned comment |
| POST | `/api/v1/voice-rooms/{roomId}/reactions` | Joined ephemeral reaction burst; 202 |

## Engagements
| Method | Path | Contract |
|---|---|---|
| POST | `/api/v1/voice-rooms/{roomId}/activity` | Host/mod except Two Truths seated author; one active activity; mode DTO required |
| POST | `/api/v1/voice-rooms/{roomId}/activity/reveal` | Authorized author or host/mod; quiz timer-only |
| POST | `/api/v1/voice-rooms/{roomId}/activity/next-turn` | Active speaker or host/mod |
| POST | `/api/v1/voice-rooms/{roomId}/activity/word-chain/next` | Host/mod advances word clue chain |
| POST | `/api/v1/voice-rooms/{roomId}/activity/word-chain/stop` | Host/mod stops chain |
| POST | `/api/v1/voice-rooms/{roomId}/activity/statements` | Authorized Two Truths author/mod; three statements, hidden odd index |
| POST | `/api/v1/voice-rooms/{roomId}/activity/guess` | Present participant quiz/Two Truths vote |
| POST | `/api/v1/voice-rooms/{roomId}/activity/word-hint` | Moderator hint |
| POST | `/api/v1/voice-rooms/{roomId}/activity/word-guess` | Participant guess |
| POST | `/api/v1/voice-rooms/{roomId}/activity/story-line` | Active seated speaker line; activity ID and expected turn when available |
| POST | `/api/v1/voice-rooms/{roomId}/activity/complete` | Host only; completed story with at least one contribution; body `{id}` |
| POST | `/api/v1/voice-rooms/{roomId}/activity/story-consent` | Caller contributor only; `{id, consent}` with INCLUDE_NAME, ANONYMOUS or EXCLUDE |
| DELETE | `/api/v1/voice-rooms/{roomId}/activity` | Host/mod clear |
| POST | `/api/v1/voice-rooms/{roomId}/activity/poll` | Host/mod opens two-option poll; optional anonymous and hideResultsUntilClose; client launch host-only |
| POST | `/api/v1/voice-rooms/{roomId}/activity/poll/vote` | Participant votes |
| DELETE | `/api/v1/voice-rooms/{roomId}/activity/poll` | Host/mod closes |

## Achievements
| Method | Path | Contract |
|---|---|---|
| GET | `/api/v1/engagement-gamification/me` | Caller aggregate progress and badges |

## Forbidden client routes
- POST /api/v1/notifications/internal/presence-visibility and /dispatch: service secret only.
- POST /webhooks/livekit: signed server webhook, not a mobile operation.
- Private chat uses the authenticated user-service /api/v1/dm controller at e9823bcc; see the living API_COVERAGE inventory for all routes. Native room invitations use POST /api/v1/voice-rooms/{roomId}/chat-invites on the live service (a74d539), NOT room comments. Native voice-note grants and contextual history are client-wired. The context route returns the authorized anchor and surrounding messages without advancing the read cursor. Voice-note authoring uses an authenticated upload grant (contentType, sizeBytes, durationMs), an isolated signed HTTPS PUT, and the normal idempotent message send (VOICE_NOTE, mediaObjectKey, voiceDurationMs, voiceCodec). Playback uses the authenticated media-url grant followed by an isolated bounded HTTPS GET. Both use a 5 MiB / 120 second cap and native foreground audio; device and codec compatibility are not yet established.
