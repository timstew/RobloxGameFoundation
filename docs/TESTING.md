# Verifying Pulse Relay

Run `./dev validate` from a clean checkout. It builds two local places. Use the starter for player-facing checks and the test place for the automated scenario. Never publish the test place.

## One player

1. Open `build/RobloxGameFoundation.rbxlx` and press Play. Verify a visible objective, countdown, meter and Charge button.
2. Press Charge at roughly half-second intervals. Check that the meter advances and the twelfth accepted pulse shows **Team Win**. Repeated taps within 0.35 seconds should never grant an extra point.
3. Check that the next round starts at zero after four seconds. Leave that round idle. Verify a timeout and another fresh round.
4. Stop Play. After changing source, rebuild and open the new file or confirm Rojo synced the changed source before starting another Play session.

## Two clients

Open `build/RelayTest.rbxlx` in Studio. From the **Edit** command bar run the following.

```luau
print(game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "PulseRelay"))
```

Studio launches one local server and two clients. The probes wait for both players and a round that starts with two participants. The first round may have a one-player target while the second client loads. Each client waits for its UI, sends Charge intents twice per second through the game remote, and reports a win after receiving at least one accepted action. The server verifies two distinct reports for the same winning round and ends the test.

Expect JSON with `passed` set to `true` and `clients` equal to `2`. A 60-second server timeout returns failure. If a session hangs, stop the test and check server and client Output for errors. Confirm test processes closed.

This scenario checks the game remote and replicated state. It bypasses the button. Use the starter and two manual clients to verify actual inputs, UI timing and late joins. Record device checks, cloud tests and player feedback separately.

## Checking a change

Record the Git revision, command, place, client count, observed outcome and any remaining gaps. The starter audit compares script sources including duplicates. Changes to mappings or non-script instances also need review in Studio.
