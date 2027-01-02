#!/usr/bin/env bash
# Drive the installed app and keep the evidence.
#
# A script file rather than a multi-line `script:` block, because the emulator
# action runs each line of that block in its own shell: a variable exported on
# one line is empty on the next, which is how the first proof run died with
# KeyError: 'PKG'.
set +e

PKG=$(sed -n 's/^PKG=//p' apk/package.txt | head -1)
ACT=$(sed -n 's/^ACT=//p' apk/package.txt | head -1)
export PKG ACT SHOTS=shots
echo "== package ${PKG} activity ${ACT}"
if [ -z "${PKG}" ] || [ -z "${ACT}" ]; then
  echo "VERDICT: no package or activity to drive"
  exit 1
fi

python3 .github/scripts/proof_drive.py 2>&1 | tee drive.log
status=${PIPESTATUS[0]}

adb logcat -d > logcat.txt
echo "== ad lines"
grep -E "Ads: " logcat.txt | sort | uniq -c
echo "== fatal"
grep -c "FATAL EXCEPTION" logcat.txt
echo "== shots"
ls -l shots | head -40

# The five placements, each named by the line the app writes when it runs. A
# screenshot shows a screen; only the log shows that the ad itself loaded or
# showed, so each one has to appear here for the proof to be a proof.
# The app's ad lines come from the file the driver keeps per stage: logcat's
# ring buffer does not survive the reboot the locale change needs.
unproven=""
for placement in "banner loaded" "native loaded" "interstitial shown" \
                 "app-open shown" "rewarded earned"; do
  if grep -q "Ads: ${placement}" shots/ads_evidence.txt 2>/dev/null; then
    echo "proven: ${placement}"
  else
    echo "NOT PROVEN: ${placement}"
    unproven="${unproven} ${placement}"
  fi
done

if [ "${status}" -ne 0 ]; then
  echo "VERDICT: the driver reported a failure (${status})"
  exit "${status}"
fi
if [ -n "${unproven}" ]; then
  echo "VERDICT: placements with no evidence:${unproven}"
  exit 1
fi
echo "VERDICT: the driver completed and all five placements ran"
