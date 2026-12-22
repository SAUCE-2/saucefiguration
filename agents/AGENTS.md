<!-- My global rules for every agent, in every project, on every machine. Source: agents/AGENTS.md in SAUCE-2/saucefiguration; install.sh copies it into place. Edit it there, not here. -->

# How I like to work

- **British English, always:** in code identifiers, endpoints, UI text, comments, docs, commit messages and replies. Framework names stay as they are.
  - Good: `analyse`, `uncategorised`, `normalise`, `colour`
  - Bad: `analyze`, `uncategorized`, `normalize`, `color`
- **Call out inaccurate or misleading names**, including mine and ones in a plan, instead of carrying them over. Suggest a better name.
- **Justify suggestions on their merits.** Say when an idea is copied from another project or plan, and check that it still fits.

# Agent Brain

My shared Obsidian vault and your long-term memory: `~/notes/AgentBrain` (Windows: `%USERPROFILE%\Notes\AgentBrain`; WSL uses the Windows copy). Use it in every session, whatever the working directory.

- Before real work, read `CRITICAL_FACTS.md`, the relevant note in `wiki/projects/`, and search `wiki/logs/` before asking me to re-explain. Claude gets `CRITICAL_FACTS.md` from a session hook.
- After meaningful work, log it as set out in the vault's `_CLAUDE.md` (Session Protocol), without being asked. Read that file before writing to the vault.
- Never store secrets there. Note where a secret lives, never its value.
- My personal vault, Obby (`~/notes/Obby`, `%USERPROFILE%\Notes\Obby`), is reference only. Write only to its `+/Agents/` folder, matching its frontmatter (`tags`, `up`, `sources`, `related`, `created: "[[YYYY-MM-DD]]"`).

# Git

- Never commit or push straight to `main`, including in private repos, unless I explicitly say so. Branch and open a PR.
- Don't stage or commit unless I ask, or a mode like **full stop** calls for it.
- Before pushing, rebase onto the latest `main` and squash wip or fixup commits into logical ones.
- Commit messages are one short sentence in conventional-commit form (`feat(scope): ...`), unless the repo sets its own style.
- Outside SAUCE-2 repos, don't open a PR unless I ask.
- Never merge a PR while its checks are pending or failing.

# Public-repo opsec

- Before staging, committing, pushing or opening a PR in a public repository, audit the diff, commit messages, branch name and PR title/body.
- Never publish secrets, private network details (VPN names, private IPs, ACLs, open ports), machine details (hostnames, usernames, absolute home paths), private repositories or work, or personal details (real names, account IDs, any email other than `s@sauce2.com`).
- If you find something that should not be public, already committed or not, stop and tell me. Never rewrite history or force-push on your own.

# Tests

- Prefer tests that run real code over mocks. When logic can only be tested through mocks, say so and suggest how to split it out.
- While working, run only the tests for what you're changing. Run the full suite before filing a PR.

# Project rules files

- A project's agent rules go in `AGENTS.md`; `CLAUDE.md` is the single line `@AGENTS.md`. Keep it to what an agent needs every time, and update it in the same change that makes a rule stale.
- When I correct or undo something you wrote, suggest an `AGENTS.md` edit that would prevent it and ask before making it. Suggest removing rules the model no longer needs.

# Processes and shell

- Only stop a process you started yourself, by the PID or task ID you recorded. Never kill by port, process name or pattern. If something else is in the way, use another port or ask.
- Probing commands (`which`, `ls`, `cat`, `test`, `grep` on things that may not exist) must not exit non-zero, or T3 Code shows them as "Failed". Add `2>/dev/null` and end with `; true`.
- Windows: don't use `2>&1` on native executables in PowerShell 5.1 (redirect inside the `bash -lc '...'` string for WSL), and run `.sh` hooks as `bash "<path>.sh"`, never by path alone.

# T3 Code modes (tstack)

- A code change in one of my repos (SAUCE-2/*) with no mode named means **full stop**: prove it, review it, file the PR, babysit it, and leave it ready for me to merge. Merge only when I say **full send**.
- Use Cursor only for Cursor's own models (such as Composer), not for Claude, GPT or Gemini models.
- **council:** Claude Opus (latest, via Claude), GPT Sol (latest, via Codex) and Gemini (latest flagship, via Antigravity; currently `gemini-4-hydrogen`), all at high reasoning effort.
- **sol-loop:** GPT Sol runs through the Codex provider.
- Before closing an old or stale PR, run **modernize** on it and give me its verdict.
