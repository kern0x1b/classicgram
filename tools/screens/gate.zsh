#!/bin/zsh
cd "${0:A:h}/../.." || exit 1
: ${REVENANT_PATH:?set REVENANT_PATH}
export REVENANT_CACHE=${REVENANT_CACHE:-$PWD/build/.revenant-cache} REVENANT_PREBUILT=${REVENANT_PREBUILT:-kern0x1b/revenant} REVENANT_PREBUILT_ONLY=${REVENANT_PREBUILT_ONLY:-llvm,swift,ld64}
X=$REVENANT_PATH/xmakew
H=$(git rev-parse HEAD)
rm -f /tmp/integ-gate.progress /tmp/integ-gate.status
for step in "build -P . -y host-tests" "run -P . host-tests" "build -P . -y Telegram-harness" "build -P . -y Telegram-demo" "check -P ."; do
  nice -n 15 $X ${=step} > /tmp/integ-gate.log 2>&1; rc=$?
  [ $rc -ne 0 ] && { echo "FAIL $step" > /tmp/integ-gate.status; grep -a -E "error|Error|failed|FAIL" /tmp/integ-gate.log | head -40 >> /tmp/integ-gate.status; git checkout xmake-requires.lock 2>/dev/null; exit 1; }
  echo "ok $step" >> /tmp/integ-gate.progress
done
git checkout xmake-requires.lock 2>/dev/null
[ "$(git rev-parse HEAD)" != "$H" ] && { echo "FAIL HEAD moved" > /tmp/integ-gate.status; exit 1; }
echo "PASS $H" > /tmp/integ-gate.status
