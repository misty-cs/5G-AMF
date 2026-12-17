#!/bin/sh
# Re-test of Experiment 3 on free5GC AMF main @ 9e73eb4 (2026-11-28), which includes free5gc/amf PR #283
# (merged 2026-11-14). Same steps as batch_gutirepair.sh (exp3_observer.sh, T3512 = 30 s), interleaved:
#   up_fix  : 9e73eb4 + our #111 container fix (ch5/free5gc-amf:up9e73eb4-fixed), AMF change   (comparable to gr_base/gr_rep)
#   up_raw  : 9e73eb4 as released upstream (ch5/free5gc-amf:up9e73eb4), AMF change
#   up_ctl  : up9e73eb4-fixed, same-AMF move (gNB2 -> AMF1)
#   up_oldip: the tested build (ch5/free5gc-amf:fixed) under the IP-registration override, AMF change (r1-5 only;
#             shows that the override alone does not change the tested-build result)
# All runs use docker-compose.ip.yaml (see that file: needed since PR #251).
set -u
cd "$(dirname "$0")/.."
T=$PWD
export COMPOSE_FILE=docker-compose.yaml:docker-compose.ip.yaml
U=UE_IMAGE=ch5/ueransim:patched
A1=AMF1_CFG=../config_ip/amf1cfg.yaml
A2=AMF2_CFG=../config_ip/amf2cfg_t3512.yaml
for i in 1 2 3 4 5 6 7 8 9 10; do
  env AMF_IMAGE=ch5/free5gc-amf:up9e73eb4-fixed $U $A1 $A2 sh scripts/exp3_observer.sh up_fix_r$i
  env AMF_IMAGE=ch5/free5gc-amf:up9e73eb4 $U $A1 $A2 sh scripts/exp3_observer.sh up_raw_r$i
  env AMF_IMAGE=ch5/free5gc-amf:up9e73eb4-fixed $U AMF1_CFG=../config_ip/amf1cfg_ctl_t3512.yaml $A2 GNB2_CFG=gnb2cfg_ctl.yaml sh scripts/exp3_observer.sh up_ctl_r$i
  [ $i -le 5 ] && env AMF_IMAGE=ch5/free5gc-amf:fixed $U $A1 $A2 sh scripts/exp3_observer.sh up_oldip_r$i
done
(cd twoamf && docker compose --profile ran --profile ue down -v >/dev/null 2>&1)
echo UPRECHECK_BATCH_DONE
