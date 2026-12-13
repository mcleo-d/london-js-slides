# Changelog

Entries are keyed by event.

## December 2026 - Event ids and tags (2026-12-13)

One event id for tags, archive branches and docs folders: YYYY-MM-host, for example 2026-11-slack.
Each 2026 event now has a -live tag (the deck as presented) and a -final tag (close-out). Older tags and branches stay as they are.
scripts/archive-event.sh now cuts the archive branch from the event's -final tag, with a fixture test (tests/run-archive-fixtures.sh).
Per-build tags are retired; docs/RELEASE.md has the convention and an event index.

## December 2026 - Repository move (2026-12-12)

The repository moved to the londonjs organisation. mcleo-d/london-js-slides is now a staging fork.
Added scripts/promote-to-upstream.sh with a fixture test (tests/run-promote-fixtures.sh).
Release documents updated for the two-repository layout.

## November 2026 - Slack

London.js at Slack deck (Monday 23 November 2026): 14 slides, play order set by the November entry file.
New lineup slide: speakers in running order with roles and talk titles. Agenda slide now shows the talk titles.
Slack design system: aubergine palette, Slack logo files used unmodified with Slack's written permission, Thank you, Slack slide.
Builds tagged nov2026-v83 to nov2026-v126 (cache-bust v=83 to v=126) and release candidates nov2026-rc1 to nov2026-rc12.
Pre-merge tidy-up (no slide changes): unused October assets removed (still on archive/october-2026), README archive list and content pack sizes corrected.
Merge SHAs: go-live 3c66c85ddc0eaa8f9e86226ee118f7b8439f51d9 (#38), slide 06 figures 5682965 (#46), render tool pin b9bf583 (#47). Presented on nov2026-v126.
Guest list: 97 names pre-registered with Salesforce for building entry. Final attendance 79 on the night.

## October 2026 - VEED.IO

October 2026 VEED.IO deck live; April and July entry files retired to their archive branches.
Post-event docs and tooling pass: export-pdf render wait and exports/ default, speaker-notes claim removed, docs updated for the October entry file.
Restyle: slides 02 to 11 adopt the VEED dark/lime system; Title keeps London.js yellow; Thanks QR border keeps yellow.
Fact-check: Host tile wording 'remote-first' confirmed against veed.io/about; pack citations corrected for London HQ and remote status.
Speaker headshot added to Talk 02 (with permission).
Speaker headshots added to both talk slides (with permission).
Housekeeping: who-to-find line updated for the night (Jordan not attending).
Title footer: wordmark vertically centred with the date block. Wi-Fi: both cards top-aligned.
Run of show: 10-minute welcome, two 20-minute talks with a changeover, presenter names in the agenda.
Merge SHAs: S3 build 93ca326 (#26), S4 go-live af631b2 (#27). Final attendance 95 (Meetup).

## July 2026 - incident.io

New deck for the London.js/incident.io co-branded event. incident.io is both host and sponsor; official SVG brand assets included with permission. April 2026 deck archived to `archive/april-2026`. Slides reordered from 10 to 12 slots and polished throughout. README and CHANGELOG added.
