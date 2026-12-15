# Working on RobloxGameFoundation

- Keep this repository self-contained. Exclude credentials, private game code, production identifiers, player data and third-party assets without redistribution rights.
- Use strict Luau. Keep rules deterministic and configuration in `src/shared/Config.luau`. Clients send intent. The server owns time, membership, validation and rewards.
- Edit source files. Treat `build/` as disposable. Keep Studio probes in `tests/studio/` and outside the starter mapping.
- Run `./dev format` after Luau edits and `./dev validate` before delivery. Update tests alongside behavior.
- For gameplay or replication changes follow [the Studio checklist](docs/TESTING.md). Check the active place first. Respect existing user sessions and close test instances you create.
- Report local checks, Studio play, physical-device results and cloud verification separately. Publishing requires an explicit request and a verified target.
