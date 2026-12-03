# Share the Verso Spotify app

Spotify allows each developer only one Development Mode app (Client ID) since February 2026, and another of my apps already has it, so Amber signs in through that same app instead of its own: Amber adds its own redirect URI (`com.calvinverso.amber://callback`) and the app is renamed to Verso, a more general name, since its name shows on the sign-in screen for both. Both apps share one rate limit and one five-person allowlist, which is enough for two people. Deleting the other app's Spotify app to make room was rejected because it would break that app.

Source: https://developer.spotify.com/blog/2026-02-06-update-on-developer-access-and-platform-security
