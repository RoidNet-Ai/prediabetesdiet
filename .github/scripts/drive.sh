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
ls -l shots | head -30

if [ "${status}" -ne 0 ]; then
  echo "VERDICT: the driver reported a failure (${status})"
  exit "${status}"
fi
echo "VERDICT: the driver completed"
