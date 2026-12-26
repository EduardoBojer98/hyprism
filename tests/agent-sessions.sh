#!/usr/bin/env bash
# agent-sessions against made-up Claude Code and Codex files in a throwaway folder: states, what each session asks or
# does, the sessions it must leave out (ended ones, a pid that is someone else's now), and answering a permission request.
#   tests/agent-sessions.sh
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
s=$PWD/config/scripts/.local/bin/agent-sessions
CLAUDE_CONFIG_DIR=$(mktemp -d)
export CLAUDE_CONFIG_DIR
export HOME=$CLAUDE_CONFIG_DIR/home CODEX_HOME=$CLAUDE_CONFIG_DIR/codex XDG_RUNTIME_DIR=$CLAUDE_CONFIG_DIR/run OLLAMA_HOST=127.0.0.1:1
mkdir -p "$HOME" "$CODEX_HOME/sessions" "$XDG_RUNTIME_DIR"
mkdir -p "$CLAUDE_CONFIG_DIR/sessions" "$CLAUDE_CONFIG_DIR/projects/p"
pids=()
trap 'kill "${pids[@]}" 2>/dev/null; rm -rf "$CLAUDE_CONFIG_DIR"' EXIT # some may have ended already
fail=0
# session N JSON [CONVERSATION LINE]...: a live process with a session file (JSON is merged in) and its conversation
session() {
    local id=00000000-0000-0000-0000-00000000000$1 more=$2 n=$1
    shift 2
    sleep 60 &
    pids+=("$!")
    jq -n --argjson pid "$!" --arg id "$id" --arg start "$(awk '{ print $22 }' "/proc/$!/stat")" --arg name "s$n" --argjson more "$more" \
        '{pid: $pid, sessionId: $id, procStart: $start, name: $name, cwd: "/x/shop", statusUpdatedAt: 5000} + $more' >"$CLAUDE_CONFIG_DIR/sessions/$!.json"
    printf '%s\n' "$@" >"$CLAUDE_CONFIG_DIR/projects/p/$id.jsonl"
}
said() { jq -nc --argjson c "$1" '{type: "assistant", message: {content: [$c]}}'; }
expect() { # expect NAME JQ-FILTER WANTED
    local got
    got=$(jq -r "$2" <<<"$json" 2>/dev/null)
    if [[ $got == "$3" ]]; then echo "ok: $1"; else
        echo "xx $1: expected '$3', got '$got'"
        fail=1
    fi
}

session 1 '{"status":"waiting","waitingFor":"permission prompt"}' "$(said '{"type":"tool_use","name":"Bash","input":{"command":"rm x","description":"Delete x"}}')"
session 2 '{"status":"waiting","waitingFor":"input needed"}' "$(said '{"type":"tool_use","name":"AskUserQuestion","input":{"questions":[{"question":"Tea or coffee?"}]}}')"
session 3 '{"status":"busy","promptedAt":3000}' "$(said '{"type":"tool_use","name":"Edit","input":{"file_path":"/x/a.css"}}')" '{"type":"user","message":{"content":"assistant"}}' '{"type":"assistant","mess'
session 4 '{"status":"idle"}' "$(said '{"type":"text","text":"## **Done**: see [the page](http://x)\nmore"}')"
session 5 '{"status":"idle","procStart":"1"}'
session 6 '{"status":"waiting","waitingFor":"dialog open"}' 'not json'
echo '{"pid":999999999,"status":"busy"}' >"$CLAUDE_CONFIG_DIR/sessions/gone.json"
echo '{"pid":' >"$CLAUDE_CONFIG_DIR/sessions/half.json"

# Codex: a process of that name with its rollout file open
cp "$(command -v sleep)" "$CLAUDE_CONFIG_DIR/codex-cli"
codex() { # codex NAME EVENT...
    local f=$CODEX_HOME/sessions/rollout-$1.jsonl n=$1
    shift
    printf '%s\n' '{"type":"session_meta","payload":{"cwd":"/x/api"}}' "{\"type\":\"response_item\",\"payload\":{\"type\":\"message\",\"role\":\"user\",\"content\":[{\"text\":\"$n\"}]}}" "$@" >"$f"
    "$CLAUDE_CONFIG_DIR/codex-cli" 60 9<"$f" &
    pids+=("$!")
}
start='{"timestamp":"1970-01-01T00:01:00Z","type":"event_msg","payload":{"type":"task_started"}}'
codex c1 "$start" '{"type":"response_item","payload":{"type":"function_call","name":"shell","call_id":"a","arguments":"{\"command\":[\"npm\",\"test\"]}"}}' '{"type":"event_msg","payload":{"type":"token_count","info":{"last_token_usage":{"total_tokens":50},"model_context_window":200},"rate_limits":{"primary":{"used_percent":12.4,"window_minutes":300}}}}'
codex c2 "$start" '{"type":"event_msg","payload":{"type":"task_complete","last_agent_message":"All green"}}'
codex c3 "$start" '{"type":"response_item","payload":{"type":"function_call","name":"shell","call_id":"b","arguments":"{\"cmd\":\"npm i\",\"sandbox_permissions\":\"require_escalated\",\"justification\":\"Install packages?\"}"}}'
session 7 '{"status":"busy"}' '{"type":"assistant","message":{"model":"gemma4-e4b-ctx1000:latest","usage":{"input_tokens":400,"cache_read_input_tokens":100},"content":[{"type":"text","text":"hm"}]}}'
echo '{"autoCompactWindow":200000,"hooks":{"Stop":[{"hooks":[{"type":"command","command":"mine"}]}]}}' >"$CLAUDE_CONFIG_DIR/settings.json"
session 8 '{"status":"busy"}' '{"type":"assistant","message":{"model":"claude-opus-5-6","usage":{"input_tokens":100000},"content":[{"type":"text","text":"hm"}]}}'
sleep 0.3 # the made-up codex processes take their name

json=$("$s" once)
expect "ended, reused and half-written ones are left out" '.sessions | map(.name) | sort | join(" ")' "c1 c2 c3 s1 s2 s3 s4 s6 s7 s8"
expect "a permission says what for" '.sessions[] | select(.name == "s1") | "\(.state) \(.need) \(.text)"' "waiting permission Delete x"
expect "a question is quoted" '.sessions[] | select(.name == "s2") | "\(.need) \(.text)"' "question Tea or coffee?"
expect "a busy one says what it does, since the prompt" '.sessions[] | select(.name == "s3") | "\(.text) \(.since)"' "Editing a.css 3"
expect "a finished one gives its last words, without Markdown" '.sessions[] | select(.name == "s4") | "\(.state) \(.text) \(.project)"' "idle Done: see the page shop"
expect "another dialog is named" '.sessions[] | select(.name == "s6") | "\(.need) \(.text)"' "dialog Dialog open"
expect "Codex: what it runs, its context" '.sessions[] | select(.name == "c1") | "\(.agent) \(.state) \(.text) \(.full) \(.project) \(.since)"' "Codex busy npm test 0.25 api 60"
expect "Codex: its limits" '.sessions[] | select(.name == "c1") | .limits[0] | "\(.name) \(.used)"' "Codex, 5 hours 12"
expect "Codex: finished" '.sessions[] | select(.name == "c2") | "\(.state) \(.text)"' "idle All green"
expect "Codex: a request to leave its sandbox may be waiting" '.sessions[] | select(.name == "c3") | "\(.state) \(.need) \(.text)"' "waiting maybe Install packages?"
expect "a local model is named, against its own context" '.sessions[] | select(.name == "s7") | "\(.agent) \(.full)"' "gemma4-e4b 0.5"
expect "context counts to where Claude Code sums up" '.sessions[] | select(.name == "s8") | "\(.agent)\(.full)"' "0.5"

# the hook goes in and out of settings.json and leaves the rest alone
was=$(jq -S . "$CLAUDE_CONFIG_DIR/settings.json")
"$s" hook on
"$s" hook on
json=$(jq . "$CLAUDE_CONFIG_DIR/settings.json")
expect "hook on: once, beside yours" '"\(.hooks.PermissionRequest | length) \(.hooks.Stop[0].hooks[0].command)"' "1 mine"
"$s" hook off
if [[ $(jq -S . "$CLAUDE_CONFIG_DIR/settings.json") == "$was" ]]; then echo "ok: hook off: as before"; else
    echo "xx hook off left something behind"
    fail=1
fi
echo '{broken' >"$CLAUDE_CONFIG_DIR/settings.json"
"$s" hook on 2>/dev/null
if [[ $(<"$CLAUDE_CONFIG_DIR/settings.json") == '{broken' ]]; then echo "ok: a broken settings.json is left alone"; else
    echo "xx a broken settings.json was overwritten"
    fail=1
fi

# a permission request, answered from the panel
request() { # request ANSWER INPUT-JSON [TOOL]: what the hook tells Claude Code, in json; what the panel saw, in asked
    local key="" i
    jq -n --argjson in "$2" --arg tool "${3:-Bash}" '{session_id: "00000000-0000-0000-0000-000000000001", tool_name: $tool, tool_input: $in,
        permission_suggestions: [{type: "setMode", mode: "acceptEdits"}, {type: "addRules", behavior: "allow", destination: "localSettings", rules: [{toolName: "Bash", ruleContent: "rm *"}]}]}' |
        "$s" hook >"$CLAUDE_CONFIG_DIR/out" &
    local h=$!
    for ((i = 0; i < 20; i++)); do
        asked=$("$s" once | jq -c '.sessions[] | select(.name == "s1") | .ask')
        key=$(jq -r '.key // empty' <<<"$asked")
        [[ -n $key ]] && break
        kill -0 "$h" 2>/dev/null || break
        sleep 0.1
    done
    [[ -n $key && -n $1 ]] && "$s" answer "$key" "$1"
    wait "$h"
    json=$(<"$CLAUDE_CONFIG_DIR/out")
}
request allow '{"command":"rm x","description":"harmless"}'
expect "allow reaches Claude Code, for this once" '.hookSpecificOutput.decision | tojson' '{"behavior":"allow"}'
json=$asked expect "the panel shows the command itself, not its description" '.full' "rm x"
request session '{"command":"rm x"}'
expect "for the session: only the suggested rule, only for the session" '.hookSpecificOutput.decision.updatedPermissions | map("\(.type) \(.destination) \(.rules[0].ruleContent)") | join(";")' "addRules session rm *"
request deny '{"command":"rm x\u202e\u001b[8m","run_in_background":true}'
expect "deny reaches Claude Code" '.hookSpecificOutput.decision.behavior' "deny"
json=$asked expect "hidden characters and unknown options are shown" '.full | (contains("u{202e}") or contains("\\u{202e}")) and contains("run_in_background")' "true"
request "" '{"questions":[]}' AskUserQuestion
if [[ -z $json ]]; then echo "ok: a question is left to its session"; else
    echo "xx a question was answered from the panel"
    fail=1
fi
if compgen -G "$XDG_RUNTIME_DIR/hyprism-agents-*/*.a*" >/dev/null; then
    echo "xx a request was left behind"
    fail=1
fi
if "$s" answer 00000000000000000000000000000000 allow 2>/dev/null; then
    echo "xx a request that is gone can't be answered"
    fail=1
else echo "ok: a request that is gone can't be answered"; fi
if "$s" open 999999999 2>/dev/null; then
    echo "xx opening an ended session must fail"
    fail=1
else echo "ok: opening an ended session fails"; fi
session 9 '{"status":"idle","hostSessionId":"local_00-9"}' "$(said '{"type":"text","text":"done"}')"
mkdir "$CLAUDE_CONFIG_DIR/bin"
printf '%s\n' '#!/bin/sh' "echo \"\$1\"" >"$CLAUDE_CONFIG_DIR/bin/xdg-open"
chmod +x "$CLAUDE_CONFIG_DIR/bin/xdg-open"
json=$(PATH=$CLAUDE_CONFIG_DIR/bin:$PATH "$s" open "${pids[-1]}" | jq -R .)
expect "one in the Claude app opens there, also when it isn't waiting" . "claude://code/continue?session=local_00-9"
exit "$fail"
