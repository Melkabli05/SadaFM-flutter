# SadaFM mobile screenshot set

Captured on 2026-12-19 from the Android 15 (API 35) ARM64 emulator at 1080 × 2400 pixels. Each PNG is a direct emulator screenshot.

The default `lib/main.dart` entrypoint displays the sign-in-unavailable state because this checkout has no local Auth0 or service configuration. The navigable screens were captured from `lib/main_preview.dart`, which uses local demo fixtures and labels itself “Demo mode · no server connection.” It does not connect to an account or backend. Room audio and activity screens are UI previews; they do not represent a live session. A minimized local room player remains visible in several captures because the preview preserves it across tabs.

## Screenshots

| File | Screen or feature |
| --- | --- |
| [00-default-sign-in.png](00-default-sign-in.png) | Default app sign-in fallback |
| [01-rooms-discovery.png](01-rooms-discovery.png) | Rooms discovery, language filters, live room cards |
| [02-people-directory.png](02-people-directory.png) | People directory |
| [03-chats-inbox.png](03-chats-inbox.png) | Chat inbox |
| [04-alerts.png](04-alerts.png) | Alerts overview |
| [05-profile.png](05-profile.png) | Profile overview and achievement preview |
| [06-settings.png](06-settings.png) | Settings, appearance, language, blocked people |
| [07-blocked-people.png](07-blocked-people.png) | Blocked people page |
| [08-edit-profile.png](08-edit-profile.png) | Edit profile form |
| [09-language-level-picker.png](09-language-level-picker.png) | Language and proficiency picker |
| [11-profile-connections.png](11-profile-connections.png) | Follower list |
| [12-following-list.png](12-following-list.png) | Following list |
| [13-public-profile.png](13-public-profile.png) | Public profile action sheet with Message and Block |
| [14-chat-requests.png](14-chat-requests.png) | Chat requests inbox |
| [15-chat-request-detail.png](15-chat-request-detail.png) | Chat request detail and response actions |
| [16-conversation.png](16-conversation.png) | Conversation view |
| [17-message-composer-draft.png](17-message-composer-draft.png) | Conversation with an unsent message draft |
| [18-conversation-sent.png](18-conversation-sent.png) | Conversation after sending a local demo message |
| [19-create-room.png](19-create-room.png) | Create room sheet |
| [20-chat-inbox-returned.png](20-chat-inbox-returned.png) | Chat inbox after returning from a conversation |
| [20-create-room-language-picker.png](20-create-room-language-picker.png) | Create room language picker |
| [21-live-room.png](21-live-room.png) | Existing room stage and listeners |
| [22-create-room-draft.png](22-create-room-draft.png) | Create room form with a local draft |
| [23-switch-room-dialog.png](23-switch-room-dialog.png) | Confirmation before switching rooms |
| [24-host-room.png](24-host-room.png) | Locally created room in host view |
| [25-activity-picker.png](25-activity-picker.png) | Room activity picker |
| [26-quick-quiz-active.png](26-quick-quiz-active.png) | Quick Quiz activity preview |
| [27-hot-seat-active.png](27-hot-seat-active.png) | Hot Seat activity preview |
| [28-word-clue-active.png](28-word-clue-active.png) | Word Clue activity preview |
| [29-two-truths-active.png](29-two-truths-active.png) | Two Truths activity preview |
| [30-story-chain-active.png](30-story-chain-active.png) | Story Chain activity preview |
| [31-poll-active.png](31-poll-active.png) | Poll activity preview |
| [32-room-comment-draft.png](32-room-comment-draft.png) | Room comment composer draft |
| [33-room-comment-posted.png](33-room-comment-posted.png) | Room comment composer after submission |
| [34-room-mic-on.png](34-room-mic-on.png) | Local microphone toggle state |
| [35-room-comments.png](35-room-comments.png) | Room comments with submitted text visible |
| [36-leave-room-confirmation.png](36-leave-room-confirmation.png) | Leave room confirmation |
| [37-minimized-room-bar.png](37-minimized-room-bar.png) | Minimized room player |
| [38-rooms-arabic-filter.png](38-rooms-arabic-filter.png) | Rooms filtered by Arabic |
| [39-rooms-search.png](39-rooms-search.png) | Search with no matches under the active Arabic filter |
| [40-new-chat-filter.png](40-new-chat-filter.png) | New chat filter with people list |
| [42-message-actions.png](42-message-actions.png) | Long-press message actions |
| [43-message-reply.png](43-message-reply.png) | Reply composer with quoted message |
| [44-alerts-room-updates.png](44-alerts-room-updates.png) | Room updates alert filter |
| [45-alerts-social.png](45-alerts-social.png) | Social alert filter |
| [46-alert-item-actions.png](46-alert-item-actions.png) | Alert item actions |
| [47-alerts-menu.png](47-alerts-menu.png) | Alerts menu with bulk actions |
| [48-chats-unread.png](48-chats-unread.png) | Unread chats filter |
| [49-chat-muted.png](49-chat-muted.png) | Muted conversation state |
| [50-settings-arabic.png](50-settings-arabic.png) | Settings localized to Arabic, right-to-left layout |
| [51-rooms-arabic-rtl.png](51-rooms-arabic-rtl.png) | Rooms localized to Arabic, right-to-left layout |
| [52-alerts-unread.png](52-alerts-unread.png) | Unread alerts filter |
| [53-people-search.png](53-people-search.png) | People search results |

## Scope

These captures cover every route and interactive feature reachable in the local preview during this pass. Production-only flows that need server configuration, a real account, or live room services are not represented. The profile’s achievements are static demo content; there is no separate achievements route in this preview.
