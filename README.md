# Gambit

Standalone iMessage extension for iOS 17+. Open Gambit.xcodeproj and select the Gambit scheme. Select a signing team for both targets to install on devices. Both players need signed installs of the same build.

## First duel

1. In a one-to-one Messages conversation, open Gambit from the apps menu. Tap **Send a duel invite**, then use the Messages send arrow.
2. Each player solves three tactics. Tap a piece and a highlighted destination. Illegal taps are ignored. The first legal mistake ends the scored attempt. Review and replay are unscored.
3. Both players tap **Share today's result** and send the card. Open the other person's latest card to import results if Gambit wasn't active when it arrived.

## Rules and storage

Daily puzzles use Chicago time and repeat after 730 days. One scored set per device per day, shared across chats. Standings are per conversation. Each puzzle uses a fixed Lichess difficulty rating and a K-factor of 32 against the current player rating, rounded after each puzzle. Gambit ratings start at 1,000 and are separate from online chess accounts.

Each finished set banks one weekly point per solve, even solo. Most points takes the title when scores reset Saturday at midnight Central, after Friday’s games. Only paired days affect daily wins (more solves wins) and duel Elo (both start Saturday at the lower closing rating). Ties award no win or title. Late cards recalculate standings. Weeks with no results are skipped.

No server or account. Cards include up to 900 days of that sender's result masks for this conversation. Blind results are hidden by the interface only. Records are stored locally. Removing the extension can lose progress. The game assumes honest friends, matching clocks and matching puzzle banks.

## Weekly victory packs

Open Standings to claim a pack for each weekly title. Tap the seal to reveal one collectible. Reduce Motion skips the animation. [Browse all 115 designs](docs/Cards.md).

## Development

Run `bash scripts/test.sh` for the core tests. GitHub Actions builds an unsigned iOS app and verifies the embedded Messages extension on a hosted Mac. Installable builds require Apple signing.
