#!/usr/bin/env python3
"""Claude Code hook: questions for the owner are reviewed by the advisor first (docs/instructions/workflow.md).

A hook cannot call the advisor. It holds back one unreviewed question once, and tells the model to consult the advisor,
which sees the whole session:

- Stop: the turn's last message asks the owner something and no advisor call followed the owner's last prompt.
- PreToolUse (AskUserQuestion): the same, for a question asked in the middle of a turn.
- UserPromptSubmit (argument `reset`): a new request, so it may hold back once again.

It never holds back twice for one request, and on any input it cannot read it stays silent.
"""

import json
import os
import re
import sys
import tempfile

PHRASES = ("请回复", "请确认", "请决定", "请选择", "是否同意", "要不要", "你决定", "由你决定", "需要你确认", "需要你决定",
           "should i ", "shall i ", "do you want", "would you like", "please confirm", "let me know whether")

REASON = ("decision-review: before asking the owner, have the advisor review the question. 1. Check this task's documents, "
          "the memory notes and Context for an explicit instruction, or an earlier decision on the same kind of question. "
          "2. Call the advisor with the question and what you found. 3. If it decides, act and record 'decided by the "
          "advisor, basis: ...' in the task log. Ask the owner only if it cannot decide, the question is one it never "
          "decides, or there is no advisor tool. Rules: docs/instructions/workflow.md.")


def records(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as handle:
            for line in handle:
                try:
                    yield json.loads(line)
                except ValueError:
                    continue
    except OSError:
        return


def blocks(record):
    content = (record.get("message") or {}).get("content")
    if isinstance(content, str):
        return [{"type": "text", "text": content}]
    return [block for block in content or [] if isinstance(block, dict)]


def is_owner_prompt(record):
    if record.get("type") != "user" or record.get("isMeta") or record.get("isCompactSummary"):
        return False
    if any(block.get("type") == "tool_result" for block in blocks(record)):
        return False
    origin = record.get("origin")
    return not isinstance(origin, dict) or origin.get("kind") in (None, "human")


def session_facts(path):
    """The last assistant text, and whether the advisor was consulted after the owner's last prompt."""
    text, reviewed = "", False
    for record in records(path):
        if is_owner_prompt(record):
            reviewed = False
        elif record.get("type") == "assistant":
            for block in blocks(record):
                if block.get("type") in ("server_tool_use", "tool_use") and block.get("name") == "advisor":
                    reviewed = True
                elif block.get("type") == "text" and block.get("text", "").strip():
                    text = block["text"]
    return text, reviewed


def asks(text):
    """Whether the message asks the reader something, code and links aside."""
    text = re.sub(r"```.*?```|`[^`]*`", " ", text, flags=re.S)
    text = re.sub(r"https?://\S+", " ", text)
    return "？" in text or bool(re.search(r"\?(\s|\*|\"|”|）|\)|$)", text)) or any(
        phrase in text.lower() for phrase in PHRASES)


def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    try:
        event = json.loads(sys.stdin.buffer.read().decode("utf-8"))
    except ValueError:
        return
    session = re.sub(r"[^A-Za-z0-9_-]", "", str(event.get("session_id", ""))) or "unknown"
    marker = os.path.join(os.environ.get("CYL_DECISION_REVIEW_STATE") or
                          os.path.join(tempfile.gettempdir(), "claude-decision-review"), session + ".held")
    if sys.argv[1:] == ["reset"]:
        if os.path.exists(marker):
            os.remove(marker)
        return
    before_tool = event.get("tool_name") == "AskUserQuestion"
    if event.get("stop_hook_active") or os.path.exists(marker):
        return
    text, reviewed = session_facts(event.get("transcript_path") or "")
    if reviewed or not (before_tool or asks(event.get("last_assistant_message") or text)):
        return
    try:
        os.makedirs(os.path.dirname(marker), exist_ok=True)
        with open(marker, "w", encoding="utf-8") as handle:
            handle.write("held\n")
    except OSError:
        return  # Without the marker it could hold back for ever.
    if before_tool:
        result = {"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "deny",
                                         "permissionDecisionReason": REASON}}
    else:
        result = {"decision": "block", "reason": REASON}
    json.dump(result, sys.stdout, ensure_ascii=False)


if __name__ == "__main__":
    main()
