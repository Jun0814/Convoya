# Development plan

Convoya is a final year project: an iOS app for group travel in several vehicles.

The work is split into two stages. Stage B does not start until the screens in Stage A are approved.

## Stage A — phone screens first

Build every screen with sample lists in Dart. No server, no API keys, no real GPS.

### Done

| Phase | What you can open |
| --- | --- |
| 0. Project setup | iOS-only Flutter app in this folder |
| 1. Design system | Shared colours, buttons, cards, text fields, empty states |
| 2. Accounts | Splash, onboarding, login, register, forgot password |
| 3. Home and convoys | Home dashboard, convoy list, create, join, convoy detail |
| Extra, so the buttons work | Trips, profile, notifications, sample map, walkie-talkie, place ideas |

Login, registration, create, join, and plan trip all work on the phone with the sample lists. Closing the app clears anything the user added.

### Still part of Stage A, not built yet

These stay as simple screens until you ask for the next pass:

- A fuller trip planner (several days, reorder stops)
- A navigation screen that looks like turn-by-turn directions
- Settings such as language or notification switches

The map and walkie-talkie screens are visual only. They are ready to be wired up later.

## Stage B — server and live services

Do not start this until Stage A is approved.

- Node.js, TypeScript, Express
- PostgreSQL and Prisma
- Redis
- Socket.IO for live locations
- Google Maps
- Google Gemini for place ideas
- WebRTC for real push-to-talk

When Stage B starts, replace each `MOCK DATA ONLY` list with the real response. The screen widgets can stay.

## How the code is kept simple

- One screen, one file.
- The sample list sits at the top of that file.
- Buttons use `setState`.
- The logged-in person is the one piece of shared state (`auth_session.dart`), because Login and Home both need it.
- No fake server and no `localhost` calls.
