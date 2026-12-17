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

# scheduled_branch_types

@test "scheduled_branch_types dispatches the stable minor branch types in June and December" {
    for month in 6 12; do
        run scheduled_branch_types schedule "$month"
        [ "$status" -eq 0 ]
        [ "$output" = "prev-major-curr-minor curr-major-curr-minor" ]
    done
}

@test "scheduled_branch_types dispatches the next minor branch type in January and July" {
    for month in 1 7; do
        run scheduled_branch_types schedule "$month"
        [ "$status" -eq 0 ]
        [ "$output" = "curr-major-next-minor" ]
    done
}

@test "scheduled_branch_types dispatches all branch types in any other month" {
    for month in 2 3 4 5 8 9 10 11; do
        run scheduled_branch_types schedule "$month"
        [ "$status" -eq 0 ]
        [ "$output" = "prev-major-curr-minor curr-major-curr-minor curr-major-next-minor" ]
    done
}

@test "scheduled_branch_types dispatches all branch types when triggered manually" {
    for month in 1 6 7 12; do
        run scheduled_branch_types workflow_dispatch "$month"
        [ "$status" -eq 0 ]
        [ "$output" = "prev-major-curr-minor curr-major-curr-minor curr-major-next-minor" ]
    done
}

# supported_major

write_repositories() {
    echo '{"supportedModules":[{"packagist":"silverstripe/admin","majorVersionMapping":{"6":["3"],"7":["4"]}},{"packagist":"silverstripe/framework","majorVersionMapping":{'"$1"'}}]}' > "$BATS_TEST_TMPDIR/repositories.json"
}

@test "supported_major ignores a newer major without a stable x.0.0 tag" {
    write_repositories '"5":["5"],"6":["6"],"7":["7"]'
    echo '[{"name":"7.0.0-alpha1"},{"name":"6.3.0"},{"name":"6.0.0"},{"name":"5.0.0"}]' > "$BATS_TEST_TMPDIR/tags.json"
    run supported_major "$BATS_TEST_TMPDIR/repositories.json" "$BATS_TEST_TMPDIR/tags.json"
    [ "$status" -eq 0 ]
    [ "$output" = "6" ]
}

@test "supported_major prints the newest major once it has a stable x.0.0 tag" {
    write_repositories '"5":["5"],"6":["6"],"7":["7"]'
    echo '[{"name":"7.0.0"},{"name":"6.0.0"},{"name":"5.0.0"}]' > "$BATS_TEST_TMPDIR/tags.json"
    run supported_major "$BATS_TEST_TMPDIR/repositories.json" "$BATS_TEST_TMPDIR/tags.json"
    [ "$status" -eq 0 ]
    [ "$output" = "7" ]
}

@test "supported_major sorts majors numerically" {
    write_repositories '"9":["9"],"10":["10"]'
    echo '[{"name":"10.0.0"},{"name":"9.0.0"}]' > "$BATS_TEST_TMPDIR/tags.json"
    run supported_major "$BATS_TEST_TMPDIR/repositories.json" "$BATS_TEST_TMPDIR/tags.json"
    [ "$status" -eq 0 ]
    [ "$output" = "10" ]
}

@test "supported_major prints nothing when no major has a stable x.0.0 tag" {
    write_repositories '"6":["6"],"7":["7"]'
    echo '[{"name":"7.0.0-alpha1"},{"name":"6.0.0-rc1"}]' > "$BATS_TEST_TMPDIR/tags.json"
    run supported_major "$BATS_TEST_TMPDIR/repositories.json" "$BATS_TEST_TMPDIR/tags.json"
    [ "$status" -eq 0 ]
    [ "$output" = "" ]
}

@test "supported_major fails on invalid repositories JSON" {
    echo 'not json' > "$BATS_TEST_TMPDIR/repositories.json"
    echo '[{"name":"6.0.0"}]' > "$BATS_TEST_TMPDIR/tags.json"
    run supported_major "$BATS_TEST_TMPDIR/repositories.json" "$BATS_TEST_TMPDIR/tags.json"
    [ "$status" -ne 0 ]
}

# tag_exists

@test "tag_exists prints 1 when the tag exists" {
    echo '[{"name":"6.1.0"},{"name":"6.0.0"},{"name":"5.4.0"}]' > "$BATS_TEST_TMPDIR/tags.json"
    run tag_exists 6.0.0 "$BATS_TEST_TMPDIR/tags.json"
    [ "$status" -eq 0 ]
    [ "$output" = "1" ]
}

@test "tag_exists prints 0 when the tag does not exist" {
    echo '[{"name":"6.0.0-rc1"},{"name":"16.0.0"},{"name":"5.0.0"}]' > "$BATS_TEST_TMPDIR/tags.json"
    run tag_exists 6.0.0 "$BATS_TEST_TMPDIR/tags.json"
    [ "$status" -eq 0 ]
    [ "$output" = "0" ]
}

@test "tag_exists prints 0 when there are no tags" {
    echo '[]' > "$BATS_TEST_TMPDIR/tags.json"
    run tag_exists 6.0.0 "$BATS_TEST_TMPDIR/tags.json"
    [ "$status" -eq 0 ]
    [ "$output" = "0" ]
}

@test "tag_exists fails on invalid JSON" {
    echo 'not json' > "$BATS_TEST_TMPDIR/tags.json"
    run tag_exists 6.0.0 "$BATS_TEST_TMPDIR/tags.json"
    [ "$status" -ne 0 ]
}
