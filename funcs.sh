# Update JS support logic used by action.yml - sourced rather than executed
# Requires jq

# Prints the highest minor of the branches for a major
# $1 - major e.g. 6
# $2 - path to a JSON array of branches from the GitHub API
highest_minor() {
    local MAJOR=$1
    jq -r --arg major "$MAJOR" '[ .[] | select(.name | test("^" + $major + "\\.\\d+$")) | .name ] | sort_by(split(".") | .[1] | tonumber) | .[-1]' "$2"  | cut -d'.' -f2
}

# Prints the branch of silverstripe/admin that matches the branch type
# Exits with a non-zero status if the branch is non-numeric, so call it as a plain assignment
# $1 - branch type e.g. curr-major-curr-minor
# $2 - framework supported major e.g. 6
# $3 - framework highest minor e.g. 3
admin_branch() {
    local BRANCH_TYPE=$1
    local FRAMEWORK_SUPPORTED_MAJOR=$2
    local FRAMEWORK_HIGHEST_MINOR=$3
    local ADMIN_MAJOR
    local ADMIN_BRANCH
    if [[ "$BRANCH_TYPE" == "prev-major-curr-minor" ]]; then
      ADMIN_MAJOR=$((FRAMEWORK_SUPPORTED_MAJOR - 4))
      ADMIN_BRANCH="$ADMIN_MAJOR.4"
    elif [[ "$BRANCH_TYPE" == "curr-major-curr-minor" ]]; then
      ADMIN_MAJOR=$((FRAMEWORK_SUPPORTED_MAJOR - 3))
      ADMIN_BRANCH="$ADMIN_MAJOR.$FRAMEWORK_HIGHEST_MINOR"
    elif [[ "$BRANCH_TYPE" == 'curr-major-next-minor' ]]; then
      ADMIN_BRANCH=$((FRAMEWORK_SUPPORTED_MAJOR - 3))
    fi
    if ! [[ "$ADMIN_BRANCH" =~ ^[0-9]+$ ]] && ! [[ "$ADMIN_BRANCH" =~ ^[0-9]+\.[0-9]+$ ]]; then
      echo "ADMIN_BRANCH '$ADMIN_BRANCH' is non-numeric" >&2
      exit 1
    fi
    echo "$ADMIN_BRANCH"
}
