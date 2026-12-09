bats_require_minimum_version 1.7.0

setup() {
    # GitHub Actions runs bash steps with -o pipefail
    set -o pipefail
    source "$BATS_TEST_DIRNAME/../funcs.sh"
}

# highest_minor

@test "highest_minor sorts minors numerically" {
    echo '[{"name":"6"},{"name":"6.0"},{"name":"6.1"},{"name":"6.2"},{"name":"6.10"},{"name":"5.4"},{"name":"16.3"},{"name":"pulls/6.1/x"}]' > "$BATS_TEST_TMPDIR/branches.json"
    run highest_minor 6 "$BATS_TEST_TMPDIR/branches.json"
    [ "$status" -eq 0 ]
    [ "$output" = "10" ]
}

@test "highest_minor prints null when the major has no minor branches" {
    echo '[]' > "$BATS_TEST_TMPDIR/branches.json"
    run highest_minor 6 "$BATS_TEST_TMPDIR/branches.json"
    [ "$status" -eq 0 ]
    [ "$output" = "null" ]
}

@test "highest_minor fails on invalid JSON" {
    echo 'not json' > "$BATS_TEST_TMPDIR/branches.json"
    run highest_minor 6 "$BATS_TEST_TMPDIR/branches.json"
    [ "$status" -ne 0 ]
}

# admin_branch

@test "admin_branch for prev-major-curr-minor" {
    run --separate-stderr admin_branch prev-major-curr-minor 6 3
    [ "$status" -eq 0 ]
    [ "$output" = "2.4" ]
    [ "$stderr" = "" ]
}

@test "admin_branch for curr-major-curr-minor" {
    run --separate-stderr admin_branch curr-major-curr-minor 6 1
    [ "$status" -eq 0 ]
    [ "$output" = "3.1" ]
    [ "$stderr" = "" ]
}

@test "admin_branch for curr-major-next-minor" {
    run --separate-stderr admin_branch curr-major-next-minor 6 1
    [ "$status" -eq 0 ]
    [ "$output" = "3" ]
    [ "$stderr" = "" ]
}

@test "admin_branch fails for an unknown branch type" {
    run --separate-stderr admin_branch schedule 6 1
    [ "$status" -eq 1 ]
    [ "$output" = "" ]
    [ "$stderr" = "ADMIN_BRANCH '' is non-numeric" ]
}

@test "admin_branch fails when the highest minor is missing" {
    run --separate-stderr admin_branch curr-major-curr-minor 6 ""
    [ "$status" -eq 1 ]
    [ "$output" = "" ]
    [ "$stderr" = "ADMIN_BRANCH '3.' is non-numeric" ]
}
