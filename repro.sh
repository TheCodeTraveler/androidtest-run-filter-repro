#!/usr/bin/env bash
# usage: ./repro.sh <bug|control|fix>
# Needs a running Android emulator or device. Set DEVICE to its serial if there is more than one.
set -uo pipefail
cd "$(dirname "$0")" || exit
job=${1:?usage: ./repro.sh <bug|control|fix>}
mkdir -p logs
unexpected=0

# run <name> <command>...
run() {
	log="logs/$job-$1.log"
	shift
	"$@" ${DEVICE:+--device "$DEVICE"} ${arguments[@]+"${arguments[@]}"} 2>&1 | sed $'s/\033\\[[0-9;]*m//g' > "$log"
	code=${PIPESTATUS[0]}
	echo "$* ${arguments[*]-} => exit code $code"
	grep -aE '(INSTRUMENTATION_(RESULT: (passed|failed|skipped)|CODE)|^Error: |Test run summary|^  (error|total|failed|succeeded):)' "$log"
}

dotnet_run() {
	arguments=("$@")
	run run dotnet run -f net11.0-android
}

# expect <description> <command>...
expect() {
	local description=$1
	shift
	if "$@"; then
		echo "  ok: $description"
	else
		echo "  NOT AS EXPECTED: $description"
		tail -n 80 "$log"
		unexpected=1
	fi
}

printed() { grep -aqE -- "$1" "$log"; }
not_printed() { ! printed "$1"; }

# expect_results <passed> <failed> <skipped>
expect_results() {
	expect "$1 passed" printed "INSTRUMENTATION_RESULT: passed=$1"
	expect "$2 failed" printed "INSTRUMENTATION_RESULT: failed=$2"
	expect "$3 skipped" printed "INSTRUMENTATION_RESULT: skipped=$3"
}

filter=(-- --filter FullyQualifiedName~TestMethod1)

case $job in
	bug)
		dotnet_run "${filter[@]}"
		expect_results 1 1 1
		expect "there is no message about the filter" not_printed "^Error: |Unknown option"
		;;
	control)
		dotnet_run
		expect_results 1 1 1
		;;
	fix)
		patch -p1 < fix.patch || exit 1
		dotnet_run "${filter[@]}"
		expect_results 1 0 0
		patch -R -p1 < fix.patch
		;;
	*)
		echo "unknown job: $job"
		exit 64
		;;
esac

exit $unexpected
