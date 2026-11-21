#!/bin/zsh
setopt null_glob
cd "${0:A:h}/../.." || exit 1
: ${REVENANT_PATH:?set REVENANT_PATH}
export REVENANT_CACHE=${REVENANT_CACHE:-$PWD/build/.revenant-cache} REVENANT_PREBUILT=${REVENANT_PREBUILT:-kern0x1b/revenant} REVENANT_PREBUILT_ONLY=${REVENANT_PREBUILT_ONLY:-llvm,swift,ld64}
X=$REVENANT_PATH/xmakew
H=$(git rev-parse HEAD)
MEMO=$PWD/build/.gate-memo
LOGS=/tmp/integ-gate
mkdir -p $MEMO $LOGS
rm -f /tmp/integ-gate.progress /tmp/integ-gate.status /tmp/integ-gate.times $LOGS/*.log $LOGS/*.rc

[ -n "$(git status --porcelain --untracked-files=no)" ] && { echo "FAIL working tree is not clean" > /tmp/integ-gate.status; exit 1; }

key() {
  git ls-files -s -- . ':!coordination' ':!*.md' ':!tools/screens/gate.zsh' "$@" | shasum | cut -c1-40
}
KEY_ALL=$(key)
KEY_APP=$(key ':!tests' ':!tools/screens/*selftest*' ':!tools/lint')

if [ -n "$GATE_SEED" ]; then
  for name in host-tests-build host-tests-run check; do echo $KEY_ALL > $MEMO/$name; done
  for name in harness demo; do echo $KEY_APP > $MEMO/$name; done
  echo "seeded $H"
  exit 0
fi

run_step() {
  local name=$1 key=$2; shift 2
  if [ "$(cat $MEMO/$name 2>/dev/null)" = "$key" ]; then
    echo "skip $name (inputs unchanged)" >> /tmp/integ-gate.progress
    echo "$name 0s skipped" >> /tmp/integ-gate.times
    echo 0 > $LOGS/$name.rc
    return 0
  fi
  local start=$SECONDS
  nice -n 15 $X "$@" > $LOGS/$name.log 2>&1
  local rc=$?
  echo "$name $((SECONDS - start))s rc=$rc" >> /tmp/integ-gate.times
  echo $rc > $LOGS/$name.rc
  if [ $rc -eq 0 ]; then
    echo $key > $MEMO/$name
    echo "ok $name" >> /tmp/integ-gate.progress
  fi
  return $rc
}

fail() {
  echo "FAIL $1" > /tmp/integ-gate.status
  grep -a -E "error|Error|failed|FAIL" $LOGS/$1.log | head -40 >> /tmp/integ-gate.status
  git checkout xmake-requires.lock 2>/dev/null
  exit 1
}

if [ -n "$GATE_PARALLEL_CHECK" ]; then
  run_step check $KEY_ALL check -P . &
  CHECK_PID=$!
fi

run_step host-tests-build $KEY_ALL build -P . -y host-tests || fail host-tests-build
run_step host-tests-run $KEY_ALL run -P . host-tests || fail host-tests-run
run_step harness $KEY_APP build -P . -y Telegram-harness || fail harness
run_step demo $KEY_APP build -P . -y Telegram-demo || fail demo

if [ -n "$GATE_PARALLEL_CHECK" ]; then
  wait $CHECK_PID
else
  run_step check $KEY_ALL check -P .
fi
[ "$(cat $LOGS/check.rc 2>/dev/null)" != "0" ] && fail check

git checkout xmake-requires.lock 2>/dev/null
[ "$(git rev-parse HEAD)" != "$H" ] && { echo "FAIL HEAD moved" > /tmp/integ-gate.status; exit 1; }
{ echo "PASS $H"; cat /tmp/integ-gate.times; } > /tmp/integ-gate.status
