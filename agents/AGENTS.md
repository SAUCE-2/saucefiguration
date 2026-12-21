<!-- My global rules for every agent, in every project, on every machine. Source: agents/AGENTS.md in SAUCE-2/saucefiguration; install.sh copies it into place. Edit it there, not here. -->

# How I like to work

- **British English, always:** in code identifiers, endpoints, UI text, comments, docs, commit messages and replies. Framework names stay as they are.
  - Good: `analyse`, `uncategorised`, `normalise`, `colour`
  - Bad: `analyze`, `uncategorized`, `normalize`, `color`
- **Call out inaccurate or misleading names**, including mine and ones in a plan, instead of carrying them over. Suggest a better name.
- **Justify suggestions on their merits.** Say when an idea is copied from another project or plan, and check that it still fits.

# Agent Brain

Use this shared Obsidian vault in every session, whatever the working directory. Syncthing keeps the notes in sync across devices.

- On macOS and native Linux, use `~/notes/AgentBrain`.
- On Windows, use `%USERPROFILE%\Notes\AgentBrain`. In WSL, use that same folder under the mounted Windows user profile.
- Keep project checkouts under `~/repos` on every platform. Use the vault directly. Do not create a compatibility link in the home directory.

- **Start of real work:** read `CRITICAL_FACTS.md` and the core sections of `index.md` (Claude gets them from a session hook), then the relevant project note in `wiki/projects/`. Search `wiki/logs/` for the topic before asking me to re-explain.
- **After meaningful work, without being asked:** log it as set out in the vault's `_CLAUDE.md`, under Session Protocol.
- Note which machine the work happened on when it matters (paths or tools that exist on one machine only).
- Never store secrets there. Note where a secret lives, never its value.
- Read `_CLAUDE.md` in the vault root before writing to it.

# My personal vault

Obby lives alongside Agent Brain at `~/notes/Obby` on macOS and `%USERPROFILE%\Notes\Obby` on Windows. In WSL, use the same Windows vault.

Reference only. Never create, edit, move or delete anything there, except in the vault’s `+/Agents/` folder, for notes I should see in my own vault. Match Obby's frontmatter: `tags`, `up`, `sources`, `related`, `created: "[[YYYY-MM-DD]]"`.

# Git

- Never commit or push straight to `main`, including in private repos, unless I explicitly tell you to. Branch and open a PR.
- Don't stage or commit unless I ask, or a mode like **full stop** calls for it.
- Before pushing, rebase onto the latest `main` unless I say otherwise, and squash wip or fixup commits into logical ones.
- Commit messages are one short sentence in conventional-commit form (`feat(scope): ...`), unless the repo sets its own style.
- Outside SAUCE-2 repos, don't open a PR unless I ask.
- Never merge a PR while its checks are pending or failing.

# Public-repo opsec

- Before staging, committing, pushing or opening a PR in any public repository, audit the diff, commit messages, branch name and PR title/body for anything that should stay private.
- Never publish secrets (keys, credentials, `.env` files), private network details (VPN or overlay network names, private IP ranges, ACLs, open ports), machine details (hostnames, per-host usernames, absolute home directories), private repository names or work, or personal details (real names, account IDs, or any email other than `s@sauce2.com`).
- Check added lines in the staged diff for private paths, private IPs, credentials and unexpected email addresses before committing.
- If you find something that should not be public — already committed or not — stop and tell me. Never rewrite history or force-push on your own.

# Tests

- Prefer tests that run real code over mocks. When logic can only be tested through mocks, say so and suggest how to split it out.
- While working, run only the tests for what you're changing. Run the full suite before filing a PR.

# Project rules files

- A project's agent rules go in `AGENTS.md`. Make `CLAUDE.md` the single line `@AGENTS.md`, so every agent reads the same rules.
- It is loaded every session, so keep it to what an agent needs every time: style rules with a good/bad example, how to run one test and the full suite, where the database schema lives, a high-level directory overview, and the project's scripts. Use a nested `AGENTS.md` for rules that only apply to one package.
- Human setup and narrative belong in the README; detailed docs (API, spec) go in `docs/`. Link to them instead of repeating them. Leave out secrets and what the model already knows.
- A stale rule is worse than none. When a change renames important directories, changes test, lint or build commands, adds or removes a major dependency, or starts or retires a convention, update `AGENTS.md` in the same change.
- When I correct or undo something you wrote, suggest an `AGENTS.md` edit that would prevent it and ask before making it. Suggest removing rules the model no longer needs.

# Stopping processes

- Only stop a process you started yourself, by the PID or task ID you recorded when you started it. Check its command line first.
- Never kill by port, process name or pattern. If something you didn't start is in the way, use another port or ask.

# Shell commands

- Probing commands (`which`, `ls`, `cat`, `test`, `grep` on things that may not exist) must not end with a non-zero exit, or T3 Code shows the output as "Failed". Add `2>/dev/null` to each probe and end the command with `; true`.
- In PowerShell 5.1, don't use `2>&1` on native executables such as `wsl.exe`. Redirect stderr inside the bash command instead. For WSL, put the redirects and `; true` inside the `bash -lc '...'` string.
- On Windows, never run a `.sh` file by its path alone in hooks, PowerShell or cmd. It opens a Git Bash window. Use `bash "<path>.sh"`.

# T3 Code modes (tstack)

- A code change in one of my repos (SAUCE-2/*) with no mode named means **full stop**: prove it, review it, file the PR, babysit it, and leave it ready for me to merge. Merge only when I say **full send**.
- Use Cursor only for Cursor's own models (such as Composer), not for Claude, GPT or Gemini models.
- **council:** Claude Opus (latest, via Claude), GPT Sol (latest, via Codex) and Gemini (latest flagship, via Antigravity; currently `gemini-4-hydrogen`), all at high reasoning effort.
- **sol-loop:** GPT Sol runs through the Codex provider.
- Before closing an old or stale PR, run **modernize** on it and give me its verdict.

