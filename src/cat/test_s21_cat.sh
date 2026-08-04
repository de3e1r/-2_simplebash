S21_CAT="./s21_cat"
SYS_CAT="cat"

PASS=0
FAIL=0

# ---- test files ----
T_SIMPLE="/tmp/s21_t_simple.txt"
T_BLANKS="/tmp/s21_t_blanks.txt"
T_TABS="/tmp/s21_t_tabs.txt"
T_CTRL="/tmp/s21_t_ctrl.txt"
T_MULTI_A="/tmp/s21_t_multi_a.txt"
T_MULTI_B="/tmp/s21_t_multi_b.txt"

printf 'hello world\nfoo bar\nbaz\n' > "$T_SIMPLE"
printf 'line1\n\n\nline4\n\n\n\nline8\n' > "$T_BLANKS"
printf 'col1\tcol2\tcol3\nno\ttabs\there\n' > "$T_TABS"
printf 'normal\r\ncarriage\n\x01\x02\x03ctrl\n\x7f del\n' > "$T_CTRL"
printf 'file A line 1\nfile A line 2\n' > "$T_MULTI_A"
printf 'file B line 1\nfile B line 2\n' > "$T_MULTI_B"

run_test() {
    local desc="$1"
    local flags="$2"
    local files="$3"

    local f_expected="/tmp/s21_expected.txt"
    local f_actual="/tmp/s21_actual.txt"

    $SYS_CAT $flags $files > "$f_expected" 2>/dev/null
    $S21_CAT $flags $files > "$f_actual"   2>/dev/null

    if diff -q "$f_expected" "$f_actual" > /dev/null 2>&1; then
        echo "  PASS: $desc"
        PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc"
        echo "    flags : $flags"
        echo "    files : $files"
        diff "$f_expected" "$f_actual" | head -10
        FAIL=$((FAIL + 1))
    fi
}


echo "--- No flags ---"
run_test "no flags, simple file"   ""  "$T_SIMPLE"
run_test "no flags, blank lines"   ""  "$T_BLANKS"
run_test "no flags, tabs"          ""  "$T_TABS"
run_test "no flags, ctrl chars"    ""  "$T_CTRL"
run_test "no flags, multiple files" "" "$T_MULTI_A $T_MULTI_B"

echo ""
echo "--- Flag -n (--number) ---"
run_test "-n simple"         "-n" "$T_SIMPLE"
run_test "-n blank lines"    "-n" "$T_BLANKS"
run_test "-n tabs"           "-n" "$T_TABS"
run_test "-n ctrl chars"     "-n" "$T_CTRL"
run_test "-n multiple files" "-n" "$T_MULTI_A $T_MULTI_B"
run_test "--number long opt" "--number" "$T_SIMPLE"

echo ""
echo "--- Flag -b (--number-nonblank) ---"
run_test "-b simple"          "-b" "$T_SIMPLE"
run_test "-b blank lines"     "-b" "$T_BLANKS"
run_test "-b tabs"            "-b" "$T_TABS"
run_test "-b multiple files"  "-b" "$T_MULTI_A $T_MULTI_B"
run_test "--number-nonblank"  "--number-nonblank" "$T_BLANKS"

echo ""
echo "--- -b overrides -n ---"
run_test "-b -n: -b wins"  "-b -n" "$T_BLANKS"
run_test "-n -b: -b wins"  "-n -b" "$T_BLANKS"

echo ""
echo "--- Flag -E (show-ends, no non-printable) ---"
run_test "-E simple"          "-E" "$T_SIMPLE"
run_test "-E blank lines"     "-E" "$T_BLANKS"
run_test "-E ctrl chars"      "-E" "$T_CTRL"
run_test "--show-ends"        "--show-ends" "$T_SIMPLE"

echo ""
echo "--- Flag -e (implies -v, show $ and non-printable) ---"
run_test "-e simple"       "-e" "$T_SIMPLE"
run_test "-e ctrl chars"   "-e" "$T_CTRL"
run_test "-e tabs file"    "-e" "$T_TABS"
run_test "-e blank lines"  "-e" "$T_BLANKS"

echo ""
echo "--- Flag -T (show-tabs, no non-printable) ---"
run_test "-T simple"    "-T" "$T_SIMPLE"
run_test "-T tabs"      "-T" "$T_TABS"
run_test "-T ctrl"      "-T" "$T_CTRL"
run_test "--show-tabs"  "--show-tabs" "$T_TABS"

echo ""
echo "--- Flag -t (implies -v, show ^I and non-printable) ---"
run_test "-t simple"     "-t" "$T_SIMPLE"
run_test "-t tabs"       "-t" "$T_TABS"
run_test "-t ctrl chars" "-t" "$T_CTRL"

echo ""
echo "--- Flag -s (--squeeze-blank) ---"
run_test "-s blank lines"      "-s" "$T_BLANKS"
run_test "-s simple"           "-s" "$T_SIMPLE"
run_test "--squeeze-blank"     "--squeeze-blank" "$T_BLANKS"

echo ""
echo "--- Flag combinations ---"
run_test "-n -E"         "-n -E" "$T_BLANKS"
run_test "-b -E"         "-b -E" "$T_BLANKS"
run_test "-n -T"         "-n -T" "$T_TABS"
run_test "-s -n"         "-s -n" "$T_BLANKS"
run_test "-s -b"         "-s -b" "$T_BLANKS"
run_test "-e -T"         "-e -T" "$T_CTRL"
run_test "-n -e"         "-n -e" "$T_CTRL"
run_test "-b -s -E"      "-b -s -E" "$T_BLANKS"
run_test "-n -s -E"      "-n -s -E" "$T_BLANKS"
run_test "-t -n"         "-t -n" "$T_TABS"

echo ""
echo "--- Multiple files ---"
run_test "two files, no flags"  ""   "$T_SIMPLE $T_BLANKS"
run_test "two files, -n"        "-n" "$T_SIMPLE $T_BLANKS"
run_test "two files, -b"        "-b" "$T_SIMPLE $T_BLANKS"
run_test "two files, -s"        "-s" "$T_SIMPLE $T_BLANKS"
run_test "three files, -n -E"   "-n -E" "$T_SIMPLE $T_BLANKS $T_TABS"

echo ""
echo "============================="
echo "  PASSED: $PASS"
echo "  FAILED: $FAIL"
echo "  TOTAL : $((PASS + FAIL))"
echo "============================="

if [ $FAIL -ne 0 ]; then
    exit 1
fi
exit 0
