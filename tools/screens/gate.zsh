#!/bin/zsh
setopt null_glob
cd "${0:A:h}/../.." || exit 1
: ${REVENANT_PATH:?set REVENANT_PATH}
export REVENANT_CACHE=${REVENANT_CACHE:-$PWD/build/.revenant-cache}
X=$REVENANT_PATH/xmakew
H=$(git rev-parse HEAD)
GATE=$PWD/build/.gate
MEMO=$GATE/memo
LOGS=$GATE/logs
mkdir -p $MEMO $LOGS
rm -f $GATE/progress $GATE/status $GATE/times $LOGS/*.log $LOGS/*.rc

[ -n "$(git status --porcelain --untracked-files=no)" ] && { echo "FAIL working tree is not clean" > $GATE/status; exit 1; }

KEYS=(${(f)"$(nice -n 15 $X l -P . tools/screens/gate_key.lua $REVENANT_PATH $PWD | grep -E '^[0-9a-f]{40}$')"})
if [ ${#KEYS} -lt 2 ]; then
  echo "FAIL gate key" > $GATE/status
  exit 1
fi
KEY_ALL=$KEYS[1]
KEY_APP=$KEYS[2]

run_step() {
  local name=$1 key=$2; shift 2
  if [ "$(cat $MEMO/$name 2>/dev/null)" = "$key" ]; then
    echo "skip $name (inputs unchanged)" >> $GATE/progress
    echo "$name 0s skipped" >> $GATE/times
    echo 0 > $LOGS/$name.rc
    return 0
  fi
  local start=$SECONDS
  nice -n 15 "$@" > $LOGS/$name.log 2>&1
  local rc=$?
  echo "$name $((SECONDS - start))s rc=$rc" >> $GATE/times
  echo $rc > $LOGS/$name.rc
  if [ $rc -eq 0 ]; then
    echo $key > $MEMO/$name
    echo "ok $name" >> $GATE/progress
  fi
  return $rc
}

# A build that rewrites xmake-requires.lock did not build the commit: the gate fails and names the file.
# The lock is not reverted here, so the change stays visible in git diff.
# It appends to status: fail() has already written the failing step's name there.
lock_unchanged() {
  if ! git diff --quiet HEAD -- xmake-requires.lock; then
    echo "FAIL xmake-requires.lock changed during the gate; the build did not use the commit's lock" >> $GATE/status
    exit 1
  fi
}

fail() {
  echo "FAIL $1" > $GATE/status
  lock_unchanged
  grep -a -E "error|Error|failed|FAIL" $LOGS/$1.log | head -40 >> $GATE/status
  exit 1
}

run_step host-tests $KEY_ALL zsh -c "$X build -P . -y host-tests && $X run -P . host-tests" || fail host-tests

run_step harness $KEY_APP $X build -P . -y Telegram-harness || fail harness
run_step demo $KEY_APP $X build -P . -y Telegram-demo || fail demo
run_step check $KEY_ALL $X check -P . || fail check

breakdown() {
  : > $GATE/breakdown
  local name
  for name in host-tests harness demo check; do
    echo "[$name]" >> $GATE/breakdown
    grep -aE '^timing:|build ok, spent' $LOGS/$name.log >> $GATE/breakdown 2>/dev/null
  done
}

lock_unchanged
[ "$(git rev-parse HEAD)" != "$H" ] && { echo "FAIL HEAD moved" > $GATE/status; exit 1; }
breakdown
{ echo "PASS $H"; cat $GATE/times; } > $GATE/status
