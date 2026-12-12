# Integration plan

## Verify the existing platform first
Inspect the Angular client and backend OpenAPI definitions; record endpoint, auth method, DTOs, error shape, pagination and event contracts. Do not invent endpoints. Reuse user-service relationships, room permissions, achievements and notifications. The private chat specification is a proposal, not proof that those APIs exist.

## Incremental delivery
1. Auth0 native PKCE login, native credential storage/refresh, and DPoP proof generation for authenticated HTTP and SSE are implemented in the mobile client. Keep environment configuration out of source and verify the native client’s API grant and session lifecycle against staging.
2. Replace local room discovery with a repository backed by the actual API. Add loading, empty, retry and pagination states. Keep Riverpod presentation state.
3. Integrate the official LiveKit Flutter SDK with backend-issued room tokens. Make a single application-scoped audio session controller. Handle permission denial, interruption, Bluetooth, reconnection, background service and iOS audio mode. Verify app-store requirements and real devices. No microphone is used by this starter.
4. Replace local profile/follow/notification demo providers with backend repositories. Preserve server-authoritative relationship and unread data.
5. Implement private messaging against the approved contract: membership authorization, requests, rate limits, idempotency, persistent ordering, cursor history, retries, realtime reconciliation and moderation. Do not call a local message sent until server acknowledgement. Add blocking and reporting before public launch.
6. Add native push registration and revocation, preference-aware delivery and deep links. Keep push delivery separate from persistent inbox state.
7. Add persisted appearance/locale preferences, then expand activities, room moderation, profile management and achievements using verified contracts.

## Safety gates
Authentication and per-resource authorization must be server-side. Never store sensitive tokens in ordinary preferences. No real user content should be logged. Establish deletion/retention, age safeguards and moderation policy before shipping messaging. No claims of E2EE unless implemented and verified.

## References
- https://docs.flutter.dev/app-architecture
- https://docs.flutter.dev/ui/internationalization
- https://pub.dev/packages/flutter_riverpod
- https://pub.dev/packages/go_router
- https://docs.livekit.io/client-sdk-flutter/

## Contract update
The user-provided route map is now recorded in API_REFERENCE.md. REALTIME.md supersedes any generic WebSocket plan for voice rooms and notifications. Private chat remains a separate proposed contract. See CONTRACT_GAPS.md before implementing.
