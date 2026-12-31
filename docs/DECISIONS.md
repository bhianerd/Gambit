# Release decisions

- Reuse the existing App Store Connect API-key signing and automatic export approach from the local Gambit release script and Claude development setup.
- Use GitHub-hosted macOS 26 (previous successful Gambit build). A manual release workflow is separate from public push and PR workflows.
- Store Apple authentication only as an encrypted secret named ASC_AUTH in the testflight environment, restricted to master. The JSON object has key_id, issuer_id, team_id and private_key fields. No credentials belong in Git, artifact outputs or logs.
- The release verifies the uploaded version/build in App Store Connect, waits for valid processing, and assigns the established Gambit Internal group.
- Dec 30, 2026: every release also goes to the external Friends group (public link) with What to Test and is submitted for TestFlight beta review, because Abs wants friends to get every build. Before this, builds 9 to 12 never reached Friends. App Store submission stays a separate decision.
