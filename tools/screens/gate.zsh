#!/bin/zsh
setopt null_glob
cd "${0:A:h}/../.." || exit 1
: ${REVENANT_PATH:?set REVENANT_PATH}
export REVENANT_CACHE=${REVENANT_CACHE:-$PWD/build/.revenant-cache} REVENANT_PREBUILT=${REVENANT_PREBUILT:-kern0x1b/revenant} REVENANT_PREBUILT_ONLY=${REVENANT_PREBUILT_ONLY:-llvm,swift,ld64}
X=$REVENANT_PATH/xmakew
BUDGET_CLASS=${GATE_BUDGET_CLASS:-normal}
H=$(git rev-parse HEAD)
GATE=$PWD/build/.gate
MEMO=$GATE/memo
LOGS=$GATE/logs
mkdir -p $MEMO $LOGS
echo $BUDGET_CLASS > $GATE/budget-class
rm -f $GATE/progress $GATE/status $GATE/times $LOGS/*.log $LOGS/*.rc

[ -n "$(git status --porcelain --untracked-files=no)" ] && { echo "FAIL working tree is not clean" > $GATE/status; exit 1; }

KEYS=(${(f)"$(nice -n 15 $X l -P . tools/screens/gate_key.lua $REVENANT_PATH $PWD | grep -E '^[0-9a-f]{40}$')"})
if [ ${#KEYS} -lt 2 ]; then
  echo "FAIL gate key" > $GATE/status
  exit 1
fi
KEY_ALL=$KEYS[1]
KEY_APP=$KEYS[2]

if [ -n "$GATE_SEED" ]; then
  for name in host-tests-build host-tests-run check; do echo $KEY_ALL > $MEMO/$name; done
  for name in harness demo; do echo $KEY_APP > $MEMO/$name; done
  echo "seeded $H"
  exit 0
fi

run_step() {
  local name=$1 key=$2 mode=$3; shift 3
  if [ "$(cat $MEMO/$name 2>/dev/null)" = "$key" ]; then
    echo "skip $name (inputs unchanged)" >> $GATE/progress
    echo "$name 0s skipped" >> $GATE/times
    echo 0 > $LOGS/$name.rc
    return 0
  fi
  local start=$SECONDS
  if [ "$mode" = low ]; then
    $X l -P . $REVENANT_PATH/tools/budget.lua run --class $BUDGET_CLASS --jobs 1 --min 1 -- nice -n 15 $X "$@" > $LOGS/$name.log 2>&1
  else
    $X l -P . $REVENANT_PATH/tools/budget.lua run --class $BUDGET_CLASS --jobs 6 --min 2 -- nice -n 15 $X "$@" > $LOGS/$name.log 2>&1
  fi
  local rc=$?
  echo "$name $((SECONDS - start))s rc=$rc" >> $GATE/times
  echo $rc > $LOGS/$name.rc
  if [ $rc -eq 0 ]; then
    echo $key > $MEMO/$name
    echo "ok $name" >> $GATE/progress
  fi
  return $rc
}

fail() {
  echo "FAIL $1" > $GATE/status
  grep -a -E "error|Error|failed|FAIL" $LOGS/$1.log | head -40 >> $GATE/status
  git checkout xmake-requires.lock 2>/dev/null
  exit 1
}

run_step host-tests-build $KEY_ALL build -P . -y host-tests || fail host-tests-build

if [ -n "$GATE_PARALLEL_CHECK" ]; then
  run_step check $KEY_ALL low check -P . &
  CHECK_PID=$!
fi

run_step host-tests-run $KEY_ALL run -P . host-tests || fail host-tests-run
run_step harness $KEY_APP build -P . -y Telegram-harness || fail harness
run_step demo $KEY_APP build -P . -y Telegram-demo || fail demo

if [ -n "$GATE_PARALLEL_CHECK" ]; then
  wait $CHECK_PID
else
  run_step check $KEY_ALL low check -P .
fi
[ "$(cat $LOGS/check.rc 2>/dev/null)" != "0" ] && fail check

breakdown() {
  : > $GATE/breakdown
  local name
  for name in host-tests-build host-tests-run harness demo check; do
    echo "[$name]" >> $GATE/breakdown
    grep -aE '^timing:|build ok, spent|budget: waiting' $LOGS/$name.log >> $GATE/breakdown 2>/dev/null
  done
}

git checkout xmake-requires.lock 2>/dev/null
[ "$(git rev-parse HEAD)" != "$H" ] && { echo "FAIL HEAD moved" > $GATE/status; exit 1; }
breakdown
{ echo "PASS $H"; cat $GATE/times; } > $GATE/status
