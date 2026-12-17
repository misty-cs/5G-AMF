# free5GC re-test on current upstream (2026-11-28)

**Question.** free5gc/amf PR #283 (merged 2026-11-14) allocates a new 5G-GUTI at every Registration Accept. By source
inspection (2026-11-22) it also covers the AMF-change path. Does it remove Finding 3 at runtime, and do Findings 1 and 3
still hold on the current code?

**Build.** free5GC AMF main @ `9e73eb4` (2026-11-28 HEAD; includes PR #283 and everything up to `2b92cb7`, which the
paper cites). Same Dockerfile as before (`twoamf/amf-patched/Dockerfile`, `AMF_COMMIT=9e73eb4…`):
- `ch5/free5gc-amf:up9e73eb4` — upstream as released (log `build-up9e73eb4.log`)
- `ch5/free5gc-amf:up9e73eb4-fixed` — plus our #111 container fix, the same patch as `:fixed` (applies cleanly; `build-up9e73eb4-fixed.log`)
Other NFs, UERANSIM (`ch5/ueransim:patched`), T3512 = 30 s and the Experiment 3 steps (`scripts/exp3_observer.sh`) are unchanged.

**Testbed change needed.** Since free5gc/amf PR #251 (in `2b92cb7`) the AMF rejects an NF profile whose ipv4Address is a
hostname ("invalid IpEndPoint IPv4: ausf.free5gc.org"), so it could not select the v4.3.0 AUSF and every registration
was rejected (pilot moved to `runs_invalid/up_pilot_fix_hostnameNRF`). `twoamf/docker-compose.ip.yaml` + `twoamf/config_ip/`
give AUSF/UDM/PCF/NSSF/UDR fixed IPs and register them and the AMFs by IP; nothing else changes. The original compose
file and `config/` are untouched. Condition `up_oldip` checks that this override alone does not change the tested result.

**Runs.** `scripts/batch_uprecheck.sh`, interleaved, fresh deployment each; summary `scripts/summarise_uprecheck.py`
(copy of `summarise_gutirepair.py`, reads `up_*_r*`) → `uprecheck_runs.csv`; log `uprecheck_batch.log`.
Pilot `up_pilot_fix_ok` matches the `up_fix` rows and is excluded.

| Condition | n | Next periodic registration | GUTI it carries | Same as at move (radio) | Unserved | AMF1 transfer afterwards |
|---|---|---|---|---|---|---|
| up_fix: 9e73eb4 + #111 fix, AMF change | 10 | accepted 10/10 | AMF2's (cb0100), 10/10 | no, 10/10 | 2–4 ms | none |
| up_ctl: same build, same-AMF move | 10 | accepted 10/10 | AMF1's new GUTI, 10/10 | no, 10/10 | 2–9 ms | none |
| up_oldip: tested build (`:fixed`) under the override, AMF change | 5 | rejected #10, 5/5 | AMF1's old GUTI, 5/5 | yes, 5/5 | 10.06–10.11 s | 404, 5/5 |
| up_raw: 9e73eb4 as released, AMF change | 10 | none: device not registered | — | — | — | — |

**up_raw detail (Finding 1 on current code).** In 10/10 runs AMF2 logs "NAS MAC verification failed", fetches the context
from AMF1 successfully ("ContextTransfer from old AMF"), then sends Registration Reject; the UE reports
"Initial Registration failed [UNSPECIFIED_PROTOCOL_ERROR]" and stays MM-DEREGISTERED/ATTEMPTING-REGISTRATION to the end
of the run (~85 s after the move). Same failure as the paper's Finding 1 on `b626080`. No AMF panic in any run.

**Reading.**
- Finding 3 is fixed in current free5GC, verified at runtime: with the AMF change path working (our #111 fix), PR #283 gives
  the device an AMF2 GUTI at the move; the next periodic registration is accepted in 2–4 ms and carries a new value on the
  radio link (10/10). This matches our earlier ten-line repair (accepted 3–9 ms, 10/10).
- The override is neutral: the tested build under it reproduces the original result exactly (5/5 rejected, ~10 s, 404).
- Finding 1 still holds at runtime on current free5GC: unmodified, the registration with AMF change still fails, 10/10. So
  on the released code the GUTI fix is not reachable on this path until Finding 1 is fixed.
- Finding 2 (subscriptions) and 4 (Open5GS) were not re-run. Source at 9e73eb4: free5GC still only writes
  EventSubscriptionList when sending a context (`amf_service.go:124`, `ue_context.go:517`), never reads it; the MacFailed
  skip of the NAS message container is still at `handler.go:421`.
