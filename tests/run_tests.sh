#!/bin/sh
# Runs every tests/_test_*.lua with Lua 5.1 and prints the total test count; exits 1 when a test fails.
# A file that crashes before its summary line counts as one failed test.
# Lua: $LUA if set, otherwise lua5.1 or lua from PATH, otherwise the local Lua 5.1.5 build.
# Usage: sh tests/run_tests.sh

plugin_folder=$(cd "$(dirname "$0")/.." && pwd)
cd "$plugin_folder" || exit 1

if [ -z "$LUA" ]; then
    if command -v lua5.1 >/dev/null 2>&1; then
        LUA=lua5.1
    elif command -v lua >/dev/null 2>&1; then
        LUA=lua
    else
        LUA=/Users/nijat/lua51/lua-5.1.5/src/lua
    fi
fi

passed_count=0
failed_count=0
for test_file in tests/_test_*.lua; do
    test_output=$("$LUA" "$test_file" 2>&1)
    file_status=$?
    summary_line=$(echo "$test_output" | tail -1)
    if echo "$summary_line" | grep -q -E '^[0-9]+ passed, [0-9]+ failed$'; then
        passed_count=$((passed_count + $(echo "$summary_line" | cut -d ' ' -f 1)))
        failed_count=$((failed_count + $(echo "$summary_line" | cut -d ' ' -f 3)))
    else
        failed_count=$((failed_count + 1))
    fi
    if [ "$file_status" -eq 0 ]; then
        echo "ok    $test_file: $summary_line"
    else
        echo "FAIL  $test_file"
        echo "$test_output" | sed 's/^/      /'
    fi
done

echo
echo "$passed_count passed, $failed_count failed"
[ "$failed_count" -eq 0 ]
