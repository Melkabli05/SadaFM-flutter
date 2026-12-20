# Realtime integration and state ownership

```mermaid
flowchart LR
  Mobile[Flutter app] -->|Authenticated HTTP| User[User service]
  Mobile -->|Authenticated HTTP| Live[Live communication service]
  User -->|Notification SSE; replay up to 100| Mobile
  Live -->|Discovery SSE; fresh snapshot| Mobile
  Live -->|Server reliable data| LK[LiveKit]
  LK -->|room-events and room-chat| Mobile
  Mobile <-->|Authorized audio tracks| LK
  LK -->|Signed webhook| Live
```

## Session lifecycle
1. Authenticate and resolve caller profile. Never use a UI-supplied actor ID to authorize a command.
2. Join/rejoin via participant join endpoint. Treat its snapshot, role and publish/mute state as authoritative; connect using returned LiveKit URL and token. Do not log either token.
3. Keep one app-scoped session independent of route lifetime; apply only events belonging to active room/session. Subscribe to room-events and room-chat; clients cannot publish room data. Send mutations over HTTP.
4. On reconnect/resume, subscribe and reconcile with a fresh joined snapshot. Buffer events during snapshot fetch if necessary, reconcile revisions/IDs according to verified payloads. Do not assume one global revision across unrelated event streams. Discard stale callbacks after leave or account switch.
5. Enforce server mute and publish eligibility locally before enabling microphone. Start muted when invited onto stage; Hot Seat can prevent self-unmute. Handle failed or delayed asynchronous LiveKit/Redis effects with pending states and reconciliation. Never treat HTTP success as proof the audio track changed.
6. Leave through participant leave; host with remaining participants may specify successorUserId. End room is a separate host-only DELETE. Resolve actual failure/reconnect semantics from controllers. Cancel listeners, timers and media tracks on confirmed exit or account change; prevent overlapping room joins.

The server emits `ROOM_IDLE_WARNING` for a solo host with `targetUserId`; it is a room event, so clients must show “Stay live” only to the matching host. The server-configured warning TTL defaults to 60 seconds. Keep the countdown and closure server-authoritative; a successful host `POST /api/v1/voice-rooms/{roomId}/keepalive` clears the warning.

## Discovery SSE
Authenticated /voice-rooms/feed; selected targetLanguage belongs to subscription identity. Initial snapshot replaces list, open/update/close/live-stat events update it. Reconnect starts a new snapshot; no durable event replay. Do not reuse room event reducer or notification replay cursor for this channel. Chat invitation cards use the same authenticated endpoint with `availabilityRoomIds` (up to 64 distinct UUIDs), not the directory stream. Each viewer-authorized `ROOM_AVAILABILITY` snapshot is complete for that scope; omission is unavailable, not evidence of closure. Scope changes replace the subscription; errors or disconnects clear Join until an exact matching snapshot arrives. The server periodically reconciles access and publishes updates on room/access events. No per-card polling is used. Dispose the old language-scoped subscription when selection changes and ignore stale HTTP page replies; merge paginated HTTP list with stream only according to verified identity and cursor behavior.

## Notification SSE
Authenticated /notifications/stream, optional Last-Event-ID. Persist cursor only with account-scoped successfully applied state; replay up to 100 missed inbox rows, not unlimited. Fetch inbox and authoritative unread count on reconnect/resume or possible gap. Deduplicate rows by ID; never increment blindly after replay. Native FCM is delivery, not source of truth. Automatic token creation is disabled. Only explicit device consent starts token registration; on resume or token rotation, reconcile the device token and remove a superseded token before registering its replacement. Store account-scoped opt-in and the last attempted token in private device storage before the POST, including ambiguous responses. Before logout revoke the token or invalidate it with Firebase; if neither succeeds keep the current account and allow retry rather than risk cross-account delivery. A confirmed account deletion cannot be blocked by local push cleanup. No foreground push duplicates are shown. Normal payloads lack accountId, so a tap opens the authenticated inbox, not the untrusted URL. A DM tap requires a matching account UUID and valid conversation UUID; the thread still checks server authorization. Current server DM notices are data-only and do not reliably produce native background notifications; no such delivery is claimed.

## Private messaging
Authenticated DM HTTP routes remain authoritative. The same notification SSE stream delivers transient DM_* events with no notification replay ID. A thread keeps a server-provided sequence watermark and fetches changes, reloading latest history when resetRequired is true. Reconnect refreshes inbox/unread and reconciles history. On access denial remove cached private history. Retry the exact frozen clientMsgId and payload; never invent a delivery receipt. Room invite cards subscribe to the shared discovery feed and never enable Join for unknown/closed rooms.

Voice-note capture and playback are foreground-only, stop on account/room lifecycle changes, and never share a capture session with LiveKit. The authenticated media grants authorize isolated signed HTTPS storage transfers; Auth0 and DPoP headers must never reach storage. After upload, retry the exact immutable media key, duration, reply and clientMsgId without uploading again. Historical reply context is an authorized separate bounded window; visiting it never advances unread state or merges old messages into the live cursor.

## Engagements
Use revision and IDs for ordering and serverNow for countdown display. Local clock is presentation only; never advance rounds, reveal quiz answers, assign scores or infer winners locally. Snapshot includes personal vote/guess and gamification. Public payloads intentionally omit hidden answers, oddIndex/explanation and source metadata until reveal; do not fetch or reconstruct them. Quiz reveal is system timer only. Poll state is distinct from activity state; verify coexistence and replacement behavior. Resync on foreground resume and after ambiguous mutation result.

## Security and failure behavior
Both HTTP services validate Auth0 access tokens with DPoP in the production configuration and the local `dev` profile. The mobile Auth0 SDK stores the DPoP key with native secure storage and generates a new proof for each HTTP request and SSE connection using that request's method and public URL. Send `Authorization: DPoP <access-token>` with its matching `DPoP` proof header; never send a sender-constrained token as Bearer, put tokens in URLs, or log credentials.

For local Android development, call the frontend proxy at `http://127.0.0.1:4200` with `adb reverse tcp:4200 tcp:4200`, and run both services with `MICRONAUT_ENVIRONMENTS=dev`. That profile allowlists the loopback proxy origins while leaving the production configuration unchanged. Do not call local backend ports directly or use a production API origin for a local proof. Android cleartext is enabled only with the explicit `LOCAL_DEVELOPMENT=true` build define; production and iOS origins remain HTTPS. The Auth0 native client must be authorized for the configured API audience before sign-in can return an API access token.

Internal dispatch/presence-visibility and webhook are forbidden for mobile. Parse the actual problem JSON schema; distinguish authentication, authorization, validation, throttling and transient failures using verified server behavior. Retry reads with bounded backoff; do not blindly retry mutations without documented idempotency. Cancel pending operations on logout. Use TLS and native secure credential storage; no credentials in repository.
