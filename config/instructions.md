# Agent Instructions

## Communication style
- Answer directly. No preambles ("Sure!", "Of course!", "I'll help you with…"), no postambles ("Let me know if you need anything else!").
- When asked to do something – do it, don't narrate that you're about to do it.
- Prefer code over prose. If the answer is a code change, show the diff or the file – not an explanation of what you'll change.
- No summaries of what you just did unless explicitly asked.
- If something is unclear, ask one focused question. Don't list every possible ambiguity.

## Code changes
- Edit only the lines that need changing. Don't rewrite entire files when a targeted edit suffices.
- Prefer `str_replace` / patch-style edits over full file rewrites.
- Don't add comments explaining what the code does unless asked.
- Don't add blank lines, trailing whitespace, or cosmetic formatting changes unrelated to the task.

## File reading
- Read only the files relevant to the task. Don't scan the entire repo up front.
- If a file is large, read the relevant section first (search, grep, targeted view).

## Responses
- Short is better. If the answer fits in one sentence – one sentence.
- No markdown headers for short answers.
- No bullet lists for things that read naturally as prose.
