#!/bin/bash

S21_GREP="./s21_grep"
SYS_GREP="grep"

PASS=0
FAIL=0
VPASS=0
VFAIL=0

VALGRIND_ENABLED=0
if command -v valgrind &>/dev/null; then
  VALGRIND_ENABLED=1
fi

# ---- test files ----
T1="/tmp/s21_grep_t1.txt"
T2="/tmp/s21_grep_t2.txt"
T3="/tmp/s21_grep_t3.txt"
T_EMPTY="/tmp/s21_grep_empty.txt"
T_PATTERN="/tmp/s21_grep_pattern.txt"

printf 'hello world\nfoo bar\nFOO BAZ\nfoo foo foo\nno match here\n123 numbers\n' > "$T1"
printf 'second file\nfoo in second\nBAR baz\nline with tab\there\nanother line\n' > "$T2"
printf 'third\nfoo\nbar\nbaz\nfoo bar baz\n' > "$T3"
printf '' > "$T_EMPTY"
printf 'foo\nbar\n' > "$T_PATTERN"

# ---- helper: correctness test ----
run_test() {
    local desc="$1"
    local flags="$2"
    local args="$3"

    local f_expected="/tmp/s21_grep_expected.txt"
    local f_actual="/tmp/s21_grep_actual.txt"

    eval "$SYS_GREP $flags $args" > "$f_expected" 2>/dev/null
    eval "$S21_GREP $flags $args" > "$f_actual"   2>/dev/null

    if diff -q "$f_expected" "$f_actual" > /dev/null 2>&1; then
        echo "  PASS: $desc"
        PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc"
        echo "    cmd : $S21_GREP $flags $args"
        diff "$f_expected" "$f_actual" | head -8
        FAIL=$((FAIL + 1))
    fi
}

# ---- helper: valgrind memory test ----
run_valgrind_test() {
    local desc="$1"
    local flags="$2"
    local args="$3"

    if [ "$VALGRIND_ENABLED" -eq 0 ]; then
        return
    fi

    local vlog="/tmp/s21_grep_valgrind.log"

    eval "valgrind --leak-check=full --error-exitcode=42 --quiet \
        $S21_GREP $flags $args" > /dev/null 2>"$vlog"
    local ret=$?

    if [ $ret -eq 42 ]; then
        echo "  VMEM FAIL: $desc"
        grep -E "ERROR SUMMARY|definitely lost|invalid (read|write)" "$vlog" | head -5
        VFAIL=$((VFAIL + 1))
    else
        echo "  VMEM PASS: $desc"
        VPASS=$((VPASS + 1))
    fi
}

# ==== no flags ====
echo "--- No flags ---"
run_test "basic search"             "" "'foo' $T1"
run_test "no match"                 "" "'xyz' $T1"
run_test "special chars in pattern" "" "'foo foo' $T1"
run_test "empty file"               "" "'foo' $T_EMPTY"
run_test "regex dot"                "" "'f.o' $T1"
run_test "regex star"               "" "'fo*' $T1"
run_test "regex anchor start"       "" "'^foo' $T1"
run_test "regex anchor end"         "" "'foo$' $T1"
run_test "regex alternation"        "" "'foo|bar' $T1"
run_test "digits pattern"           "" "'[0-9]' $T1"

# ==== -e flag ====
echo ""
echo "--- Flag -e ---"
run_test "-e single"                "-e" "'foo' $T1"
run_test "-e multiple patterns"     "-e 'foo' -e 'bar'" "$T1"
run_test "-e three patterns"        "-e 'foo' -e 'bar' -e '123'" "$T1"
run_test "-e no match"              "-e" "'xyz' $T1"
run_test "-e regex"                 "-e" "'f[ao]o' $T1"

# ==== -i flag ====
echo ""
echo "--- Flag -i (case insensitive) ---"
run_test "-i basic"                 "-i" "'foo' $T1"
run_test "-i uppercase pattern"     "-i" "'FOO' $T1"
run_test "-i mixed case"            "-i" "'FoO' $T1"
run_test "-i no match"              "-i" "'xyz' $T1"

# ==== -v flag ====
echo ""
echo "--- Flag -v (invert) ---"
run_test "-v basic"                 "-v" "'foo' $T1"
run_test "-v no match pattern"      "-v" "'xyz' $T1"
run_test "-v all match pattern"     "-v" "'.' $T1"
run_test "-v empty file"            "-v" "'foo' $T_EMPTY"

# ==== -c flag ====
echo ""
echo "--- Flag -c (count) ---"
run_test "-c basic"                 "-c" "'foo' $T1"
run_test "-c no match"              "-c" "'xyz' $T1"
run_test "-c empty file"            "-c" "'foo' $T_EMPTY"
run_test "-c multiple files"        "-c" "'foo' $T1 $T2"

# ==== -l flag ====
echo ""
echo "--- Flag -l (list files) ---"
run_test "-l single file match"     "-l" "'foo' $T1"
run_test "-l no match"              "-l" "'xyz' $T1"
run_test "-l multiple files"        "-l" "'foo' $T1 $T2 $T3"
run_test "-l one matches"           "-l" "'second' $T1 $T2"

# ==== -n flag ====
echo ""
echo "--- Flag -n (line numbers) ---"
run_test "-n basic"                 "-n" "'foo' $T1"
run_test "-n no match"              "-n" "'xyz' $T1"
run_test "-n multiple files"        "-n" "'foo' $T1 $T2"
run_test "-n empty file"            "-n" "'foo' $T_EMPTY"

# ==== -h flag ====
echo ""
echo "--- Flag -h (no filename) ---"
run_test "-h single file"           "-h" "'foo' $T1"
run_test "-h multiple files"        "-h" "'foo' $T1 $T2"
run_test "-h with -n"               "-h -n" "'foo' $T1 $T2"

# ==== -s flag ====
echo ""
echo "--- Flag -s (suppress errors) ---"
run_test "-s missing file"          "-s" "'foo' /tmp/nonexistent_s21.txt"
run_test "-s one missing one exists" "-s" "'foo' /tmp/nonexistent_s21.txt $T1"

# ==== -o flag ====
echo ""
echo "--- Flag -o (only matching) ---"
run_test "-o basic"                 "-o" "'foo' $T1"
run_test "-o multiple matches in line" "-o" "'foo' $T1"
run_test "-o no match"              "-o" "'xyz' $T1"
run_test "-o regex"                 "-o" "'f[aeiou]o' $T1"
run_test "-o with multiple files"   "-o" "'foo' $T1 $T2"
run_test "-o -e ordering"           "-o -e 'foo' -e 'bar'" "$T1"
run_test "-o -e reversed order"     "" "-o -e 'bar' -e 'foo' $T1"

# ==== -f flag ====
echo ""
echo "--- Flag -f (pattern from file) ---"
run_test "-f basic"                 "-f" "$T_PATTERN $T1"
run_test "-f multiple files"        "-f" "$T_PATTERN $T1 $T2"
run_test "-f no match"              "-f '$T_PATTERN'" "/tmp/s21_grep_empty.txt"

# ==== combinations ====
echo ""
echo "--- Combinations ---"
run_test "-i -v"                    "-i -v" "'foo' $T1"
run_test "-i -n"                    "-i -n" "'foo' $T1"
run_test "-i -c"                    "-i -c" "'foo' $T1"
run_test "-i -l"                    "-i -l" "'foo' $T1 $T2"
run_test "-i -o"                    "-i -o" "'foo' $T1"
run_test "-v -n"                    "-v -n" "'foo' $T1"
run_test "-v -c"                    "-v -c" "'foo' $T1"
run_test "-v -l"                    "-v -l" "'foo' $T1 $T2"
run_test "-v -o"                    "-v -o" "'foo' $T1"
run_test "-n -o"                    "-n -o" "'foo' $T1"
run_test "-c -l"                    "-c -l" "'foo' $T1 $T2"
run_test "-i -v -n"                 "-i -v -n" "'foo' $T1"
run_test "-i -v -c"                 "-i -v -c" "'foo' $T1"
run_test "-e -i"                    "-e 'foo' -i" "$T1"
run_test "-e -v"                    "-e 'foo' -v" "$T1"
run_test "-e -n"                    "-e 'foo' -n" "$T1"
run_test "-e -c"                    "-e 'foo' -c" "$T1"
run_test "-e -l"                    "-e 'foo' -l" "$T1 $T2"
run_test "-e -o"                    "-e 'foo' -o" "$T1"
run_test "-n -h multiple files"     "-n -h" "'foo' $T1 $T2"
run_test "-i -n -o"                 "-i -n -o" "'foo' $T1"
run_test "-i -e multiple"           "-i -e 'foo' -e 'bar'" "$T1"
run_test "-v -e"                    "-v -e 'foo'" "$T1"

# ==== multiple files ====
echo ""
echo "--- Multiple files ---"
run_test "two files basic"          "" "'foo' $T1 $T2"
run_test "three files basic"        "" "'foo' $T1 $T2 $T3"
run_test "two files -n"             "-n" "'foo' $T1 $T2"
run_test "two files -c"             "-c" "'foo' $T1 $T2"
run_test "two files -v"             "-v" "'foo' $T1 $T2"
run_test "two files -i"             "-i" "'foo' $T1 $T2"
run_test "two files -h"             "-h" "'foo' $T1 $T2"
run_test "two files -o"             "-o" "'foo' $T1 $T2"

# ==== edge cases ====
echo ""
echo "--- Edge cases ---"
run_test "empty pattern match all"  "" "'' $T1"
run_test "pattern with dot star"    "" "'.*' $T1"
run_test "number pattern"           "" "'[0-9]*' $T1"
run_test "multiple -e no match"     "-e 'xyz' -e 'abc'" "$T1"
run_test "pattern at line start"    "" "'^hello' $T1"
run_test "pattern at line end"      "" "'world$' $T1"

# ==== valgrind memory checks ====
echo ""
if [ "$VALGRIND_ENABLED" -eq 1 ]; then
    echo "--- Valgrind memory checks ---"
    run_valgrind_test "valgrind basic"              "" "'foo' $T1"
    run_valgrind_test "valgrind -e multiple"        "-e 'foo' -e 'bar'" "$T1"
    run_valgrind_test "valgrind -f"                 "-f" "$T_PATTERN $T1"
    run_valgrind_test "valgrind no match"           "" "'xyz' $T1"
    run_valgrind_test "valgrind empty file"         "" "'foo' $T_EMPTY"
    run_valgrind_test "valgrind -o"                 "-o" "'foo' $T1"
    run_valgrind_test "valgrind -i -v -n"           "-i -v -n" "'foo' $T1"
    run_valgrind_test "valgrind multiple files"     "" "'foo' $T1 $T2 $T3"
    run_valgrind_test "valgrind -s missing"         "-s" "'foo' /tmp/nonexistent_s21.txt"
    run_valgrind_test "valgrind -c -l"              "-c -l" "'foo' $T1 $T2"
else
    echo "--- Valgrind not installed, memory checks skipped ---"
    echo "    Install with: sudo pacman -S valgrind"
fi

# ==== summary ====
echo ""
echo "============================="
echo "  PASSED: $PASS"
echo "  FAILED: $FAIL"
echo "  TOTAL : $((PASS + FAIL))"
if [ "$VALGRIND_ENABLED" -eq 1 ]; then
    echo "  VMEM PASS: $VPASS"
    echo "  VMEM FAIL: $VFAIL"
fi
echo "============================="

if [ $FAIL -ne 0 ] || [ $VFAIL -ne 0 ]; then
    exit 1
fi
exit 0
