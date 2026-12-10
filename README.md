# Amber

**Tend the flame together.**

Amber is an iOS concept about the small rituals that keep a relationship alive. Amber 1.0 tests one of them: a shared Spotify playlist for each month, where two people each add one song a day. Amber finds the month's playlist and shows how each person is keeping up.

It's an early experiment, kept here as a reference and possibly revisited later.

## What 1.0 does

- Signs in with Spotify (Authorization Code with PKCE, tokens kept in the Keychain)
- Finds each month's playlist by its name, like `DEC '26🔥`
- Shows this month's progress: today's song, songs added, days missing
- Tracks the current and longest streak, complete months and songs together
- Lists past months

## How it's built

- SwiftUI for the app, Swift Testing for the tests
- `AmberRules/`: the domain logic as plain Swift with no UI, built test-first
- `Amber/`: the SwiftUI views and the Keychain token store
- `AmberTests/`: tests for the rules and the Spotify Web API client
- `GLOSSARY.md`: the shared vocabulary (Month Playlist, Song, Streak and so on)
- `docs/adr/`: the decisions behind the design

Run the tests from Xcode with the `Amber` scheme and ⌘U.

## Limits

Amber runs on a Spotify app in Development Mode, so sign-in only works for accounts on that app's allowlist. That's why it isn't on the App Store. The Client ID in the code is public by design with PKCE; Amber never uses a client secret.
