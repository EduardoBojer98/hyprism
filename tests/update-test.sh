#!/usr/bin/env bash
# Update test in a throwaway Arch or Fedora container: a computer set up with an older version (2.0.0) is brought to
# this code with the new installer, the way a user's update does it.
#
#   1. the old version installs (its own installer, from a full clone at that commit)
#   2. that clone is moved to the new code and the new installer runs
#   3. exit 0; every migration the old release didn't have ran, once; the old state folder is gone; no dead link is left in
#      ~/.config; your settings.json kept what you set; the doctor is clean; a second run runs no migration
#   4. rollback: after one more (empty) commit, `rollback --yes` returns to the recorded commit, drops previous-commit,
#      and the doctor is still clean
#   5. channels: against a remote with main and develop, `channel dev` switches and updates, `update` pulls a
#      new develop commit (an untracked file in the way of nothing doesn't stop it), `channel stable` goes back
#
# Needs the repo's history (CI checks out with fetch-depth: 0), not its tags. OLD_REF=<commit> picks another
# version to update from (docker run -e OLD_REF=...).
# A git worktree has no history inside the container: the test says so and passes without running.
#
# Run from the repo:  docker run --rm -v "$PWD":/mnt/repo:ro archlinux:latest (or fedora:latest) bash /mnt/repo/tests/update-test.sh [NEW_REF]
# NEW_REF is the commit or branch of the mounted repo to update to (default: its HEAD).
# (CI does the same: .github/workflows/ci.yml)
set -euo pipefail
new_ref=${1:-HEAD}
if [[ -f /mnt/repo/.git ]]; then
    echo "skipped: the mounted repo has no history (a worktree)"
    exit 0
fi
if command -v pacman >/dev/null; then
    pacman -Syu --noconfirm --needed sudo git which >/dev/null
else
    dnf install -y -q sudo git which >/dev/null
fi
useradd -m -s /bin/bash tester
echo 'tester ALL=(ALL) NOPASSWD: ALL' >/etc/sudoers.d/tester
git config --global --add safe.directory '*'
old_ref=${OLD_REF:-849af3f9cb918c302d41839095ab4f10cf43a8a6} # "chore(release): 2.0.0"
git -C /mnt/repo rev-parse --verify -q "$old_ref^{commit}" >/dev/null || {
    echo "xx the old version $old_ref is not in this clone (git fetch --unshallow; CI: fetch-depth: 0)"
    exit 1
}
new_sha=$(git -C /mnt/repo rev-parse --verify "$new_ref^{commit}")
old=/opt/hyprism-old
fail() {
    echo "xx $*"
    exit 1
}
# as COMMAND [PROFILE]: run as the test user, on that made-up computer when a profile is given
as() { sudo -u tester -H env ${2:+HYPRISM_ROOT="/opt/fixtures/$2"} bash -c "cd $old && $1"; }

echo "===== OLD VERSION (${old_ref:0:9})"
mkdir $old && chown tester: $old
sudo -u tester -H git config --global --add safe.directory '*' # the mounted repo belongs to another user
as "git clone -q /mnt/repo . && git checkout -q -B main $old_ref"
# 1.x installers asked which host the computer was; later ones detect it, so they get the made-up one: Docker shows
# them the real computer's hardware, and its modules' steps need a running system
bash /mnt/repo/tests/detect.sh make /opt/fixtures
case $(as 'cat VERSION') in 1.*) as './install.sh --yes --host default' ;; *) as './install.sh --yes' desktop-amd ;; esac

echo "===== SAME FOLDER, NEW CODE ($new_ref = ${new_sha:0:9})"
# something you set yourself, which the update must keep
as 'mkdir -p ~/.config/quickshell && echo "{\"bar\": {\"mine\": \"kept\"}}" > ~/.config/quickshell/settings.json'
as "git remote add new /mnt/repo && git fetch -q new $new_sha && git checkout -q -B main $new_sha"
as './install.sh --yes' desktop-amd 2>&1 | tee /tmp/update.log || fail "the new installer ended with an error"
# the migrations this update brings: in the new code, not in the old version
mig() { git -C /mnt/repo ls-tree --name-only "$1" migrations/ | sed -n 's|^migrations/\([0-9]\{4\}-.*\)\.sh$|\1|p'; }
new_migrations=$(comm -13 <(mig "$old_ref" | sort) <(mig "$new_sha" | sort))
[[ -n $new_migrations ]] || echo "note: ${old_ref:0:9} already has every migration"
for m in $new_migrations; do
    [[ $(grep -c "Migration $m" /tmp/update.log) == 1 ]] || fail "migration $m was not named exactly once in the output"
    [[ -e /home/tester/.local/state/hyprism/migrations/$m ]] || fail "migration $m left no record"
done
grep -q '"mine": *"kept"' /home/tester/.config/quickshell/settings.json || fail "the update lost what was set in settings.json"
[[ ! -e /home/tester/.local/state/linux-setup ]] || fail "the old state folder (linux-setup) is still there"
dead=$(find /home/tester/.config -xtype l)
[[ -z $dead ]] || fail "dead links under ~/.config:"$'\n'"$dead"
as './install.sh doctor' desktop-amd || fail "the doctor found problems"
as './install.sh --yes' desktop-amd >/tmp/second.log 2>&1 || fail "the second run ended with an error"
! grep -q '^.*Migration ' /tmp/second.log || fail "a second run ran a migration again"
echo "===== ROLLBACK"
before=$(as 'git rev-parse HEAD')
as 'git -c user.name=t -c user.email=t@t commit -q --allow-empty -m "artificial update"'
[[ $(as 'git rev-parse HEAD') != "$before" ]] || fail "the artificial update did not move HEAD"
state=/home/tester/.local/state/hyprism
echo "$before" >$state/previous-commit # the way lib/migrate.sh's update() records it
as './install.sh rollback --yes' desktop-amd || fail "rollback ended with an error"
[[ $(as 'git rev-parse HEAD') == "$before" ]] || fail "rollback did not return to the recorded commit"
[[ ! -e $state/previous-commit ]] || fail "rollback left previous-commit behind"
as './install.sh doctor' desktop-amd || fail "the doctor found problems after the rollback"

echo "===== CHANNELS (stable = main, dev = develop)"
# a remote of its own: main is this code, develop is one commit further
remote=/opt/hyprism-remote.git
git init -q --bare $remote && chown -R tester: $remote
commit() { as "git -c user.name=t -c user.email=t@t commit-tree HEAD^{tree} -p $1 -m '$2'"; }
dev=$(commit "$before" "dev work")
as "git remote set-url origin $remote && git push -q origin $before:refs/heads/main $dev:refs/heads/develop && git fetch -q origin && git branch -q -u origin/main"
[[ $(as './install.sh channel') == "stable (main)" ]] || fail "channel did not say stable (main)"
as './install.sh channel dev --yes' desktop-amd || fail "switching to dev ended with an error"
[[ $(as 'git rev-parse --abbrev-ref HEAD')/$(as 'git rev-parse HEAD') == "develop/$dev" ]] || fail "dev is not develop at its newest commit"
[[ ! -e $state/previous-commit ]] || fail "a channel switch left a rollback point (rollback is for updates)"
dev2=$(commit "$dev" "more dev work")
as "git push -q origin $dev2:refs/heads/develop && touch untracked-file"
as './install.sh update --yes' desktop-amd || fail "update on dev ended with an error"
[[ $(as 'git rev-parse HEAD') == "$dev2" ]] || fail "update did not pull develop's new commit (an untracked file must not stop it)"
[[ $(cat $state/previous-commit) == "$dev" ]] || fail "update did not record the commit before it"
as './install.sh channel stable --yes' desktop-amd || fail "switching back to stable ended with an error"
[[ $(as 'git rev-parse --abbrev-ref HEAD')/$(as 'git rev-parse HEAD') == "main/$before" ]] || fail "stable is not main"
echo "PASSED (update from ${old_ref:0:9} to ${new_sha:0:9})"
