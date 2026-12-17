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

# Prints the space separated branch types to dispatch
# Scheduled runs are staggered so that stable minor branches are updated one month before the next-minor
# branch, which leaves time to merge-up the changes from the stable minor branches first
# Minor betas are released between mid February and early March, and between mid August and early September
# Any other month, or a manually triggered run, will dispatch all branch types
# $1 - GitHub event name e.g. schedule
# $2 - month number without a leading zero e.g. 6
scheduled_branch_types() {
    local EVENT_NAME=$1
    local MONTH=$2
    if [[ "$EVENT_NAME" == "schedule" ]]; then
      if [[ "$MONTH" == "6" ]] || [[ "$MONTH" == "12" ]]; then
        echo "prev-major-curr-minor curr-major-curr-minor"
        return
      elif [[ "$MONTH" == "1" ]] || [[ "$MONTH" == "7" ]]; then
        echo "curr-major-next-minor"
        return
      fi
    fi
    echo "prev-major-curr-minor curr-major-curr-minor curr-major-next-minor"
}

# Prints the current major of silverstripe/framework, which is the highest major that has a stable x.0.0 tag
# A major without a stable release yet, e.g. one only in development, is not the current major
# Prints nothing if no major has a stable x.0.0 tag
# $1 - path to repositories.json from silverstripe/supported-modules
# $2 - path to a JSON array of tags from the GitHub API
supported_major() {
    local MAJORS
    local MAJOR
    MAJORS=$(jq -r '.supportedModules[] | select(.packagist == "silverstripe/framework") | .majorVersionMapping | keys[]' "$1" | sort -rn) || return 1
    for MAJOR in $MAJORS; do
        if [[ $(tag_exists "$MAJOR.0.0" "$2") == "1" ]]; then
            echo "$MAJOR"
            return
        fi
    done
}

# Prints 1 if the tag exists, otherwise 0
# $1 - tag e.g. 6.0.0
# $2 - path to a JSON array of tags from the GitHub API
tag_exists() {
    jq -r --arg tag "$1" 'if any(.[]; .name == $tag) then 1 else 0 end' "$2"
}
