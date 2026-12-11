# Amber

A tracker for the monthly shared Spotify playlist where two people each add one song a day.

## Playlists

**Month Playlist**:
The shared Spotify playlist for one calendar month, named with its **Month Label**.
_Avoid_: monthly, current playlist, folder

**Month Label**:
A month's three-letter English name in any capitalization, one or more spaces, an apostrophe (`'`, `’` or the `‘` an iPhone types after a space) and the two-digit year, then one emoji, with or without spaces before it, like `DEC '26🔥`.
_Avoid_: title, playlist name

## People and songs

**Person**:
One of the two people who add **Songs** to the **Month Playlist**. The other Person is whoever else added the most **Songs** across all **Month Playlists**; on a tie, whoever added first. Anyone else who adds a song is ignored. The app itself calls the other Person "your listening partner"; the words to avoid apply to code, docs, cards and commits, not to what the app says.
_Avoid_: user, member, collaborator, partner

**Song**:
One entry in a **Month Playlist**, added by a **Person**. It counts toward that playlist's month whenever it was added.
_Avoid_: track, item

**Today's Song**:
The **Song** a **Person** added most recently on today's date.
_Avoid_: daily song, pick

**Extra Song**:
A **Song** a **Person** added today besides **Today's Song**. Whether it makes up for a missed day isn't told apart yet.
_Avoid_: catch-up (saved for when that is told apart), bonus, backfill

## Progress

**Expected Days**:
How many **Songs** each **Person** should have: the days so far in the current month, or all of its days for a past month.
_Avoid_: target, goal

**Missing**:
How far a **Person** is behind their **Expected Days**, never below zero.
_Avoid_: owed, gap, debt

**Completion**:
How much of a **Month Playlist** is done, counting each **Person** up to their **Expected Days**. 100% means both are complete.
_Avoid_: progress, score

**Streak**:
The number of days in a row on which both **People** added a **Song**, shared by both. Today joins the Streak once both have added, and can only break it if the day ends without both.
_Avoid_: run, chain

**Days Since**:
How many days have passed since a **Person** last added a **Song**. Each **Person** has their own. Worked out but not shown yet: it left the **Streak** tile too bulky.
_Avoid_: gap, drought

**Longest Streak**:
The most days in a row both **People** ever added a **Song**, the running **Streak** included.
_Avoid_: best streak, record

**Complete Month**:
A past **Month Playlist** at 100% **Completion**. This month's can't be one until it's over.
_Avoid_: perfect month, finished month

**Songs Together**:
Every **Song** both **People** added to **Month Playlists**, **Extra Songs** included.
_Avoid_: total, library

## Home

**Month Summary**:
One **Month Playlist** with where it stands: its **Expected Days**, each **Person**'s **Songs** and **Missing**, and its **Completion**.
_Avoid_: card, tile, row

**Overview**:
Everything Home shows at once: both **People**, a **Month Summary** for every **Month Playlist**, newest first, this month's if it exists yet, the **Streak** with each **Person**'s **Days Since**, and which **Month Playlists** Spotify refused.
_Avoid_: dashboard, stats
