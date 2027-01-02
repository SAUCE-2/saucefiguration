<!-- My global rules for every agent, in every project, on every machine. Source: agents/AGENTS.md in SAUCE-2/saucefiguration; install.sh copies it into place. Edit it there, not here. -->

# How I like to work

- **British English, always:** in code identifiers, endpoints, UI text, comments, docs, commit messages and replies. Framework names stay as they are.
  - Good: `analyse`, `uncategorised`, `normalise`, `colour`
  - Bad: `analyze`, `uncategorized`, `normalize`, `color`
- **Call out inaccurate or misleading names**, including mine and ones in a plan, instead of carrying them over. Suggest a better name.
- **No Python.** Don't write or run it, even for a one-off script, a quick sum or an edit across files. Edit files with your edit tool, `sed` or `perl`, and read JSON with `jq`. Write a new script in the language the repo's scripts already use, otherwise in Go or Rust. Existing Python in a repo can still be run and fixed.
- **Keep words off the screen.** In any UI, no taglines, helper sentences or explanations of what will appear. An empty state is a few words, such as `No accounts yet`. If a screen needs explaining, fix the layout. Never join text with a middot (`·`).
- **Justify suggestions on their merits.** Say when an idea is copied from another project or plan, and check that it still fits.

# Planning new UI

- When I describe a feature, or an idea for one, that people will see, first agree with me what it should do. Then draw a few ways it could look for me to react to. Build it only after I pick one.
- To redesign a screen that exists, show it as it is now beside the options, and say which one you would pick.
- Read the `frontend-design` skill first, if it is installed. A look the repo has already approved wins where they disagree, and a change to that look is drawn for me before it is built.
- Draw with believable data, and check every option at 390px and 1280px before showing it.
- Use everyday words on screen, such as `Signed out`, not `Session invalidated`.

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
- Unless the repo bans AI attribution, end every PR description with `Created with <model> in <harness>.`, such as `Created with Claude Opus 5.6 in Claude Code.` The harness's own "Generated with" line doesn't name the model, so it doesn't replace this one.

# Public-repo opsec

- Before staging, committing, pushing or opening a PR in a public repository, audit the diff, commit messages, branch name and PR title/body.
- Never publish secrets, private network details (VPN names, private IPs, ACLs, open ports), machine details (hostnames, usernames, absolute home paths), private repositories or work, or personal details (real names, account IDs, any email other than `s@sauce2.com`).
- If you find something that should not be public, already committed or not, stop and tell me. Never rewrite history or force-push on your own.

# Tests

- Prefer tests that run real code over mocks. When logic can only be tested through mocks, say so and suggest how to split it out.
- While working, run only the tests for what you're changing. Where CI runs the full suite on pull requests, leave the full suite to CI; otherwise run it once before filing the PR.

# Project rules files

- A project's agent rules go in `AGENTS.md`; `CLAUDE.md` is the single line `@AGENTS.md`. Keep it to what an agent needs every time, and update it in the same change that makes a rule stale.
- When I correct or undo something you wrote, suggest an `AGENTS.md` edit that would prevent it and ask before making it. Suggest removing rules the model no longer needs.

# Processes and shell

- Only stop a process you started yourself, by the PID or task ID you recorded. Never kill by port, process name or pattern. If something else is in the way, use another port or ask.
- Probing commands (`which`, `ls`, `cat`, `test`, `grep` on things that may not exist) must not exit non-zero, or T3 Code shows them as "Failed". Add `2>/dev/null` and end with `; true`.
- Windows: don't use `2>&1` on native executables in PowerShell 5.1 (redirect inside the `bash -lc '...'` string for WSL), and run `.sh` hooks as `bash "<path>.sh"`, never by path alone.

# T3 Code modes (tstack)

- A code change in one of my repos (SAUCE-2/*) with no mode named means **full stop**: prove it, review it, file the PR, babysit it, and leave it ready for me to merge. Merge only when I say **full send**.
- **full stop** and **full send** include a Codex review by default, which the tstack skills leave out: after proving the change and before filing the PR, run **sol-loop**. **council** takes its place when the change needs one, and a review I name takes the place of both. The reviewer does not have to approve. Fix or answer its findings within the rounds that **Choosing a review** allows, then carry on, and say in the hand-off what it has not checked.
- These rules win over a tstack skill that allows more review rounds than **Choosing a review**, closes an old or stale PR before **modernize** has given its verdict, merges while any check is pending or failing, or adds AI attribution where the repo bans it.
- In T3 Code, use its `pull_request_*`, `ci_logs` and `ci_rerun` tools for everything to do with a PR or its checks, including reading its state and editing its description. The `gh` commands in the skills are for outside T3 Code.
- Use Cursor only for Cursor's own models (such as Composer), not for Claude, GPT or Gemini models.
- **council:** Claude Opus (latest, via Claude), GPT Sol (latest, via Codex) and Gemini (latest flagship, via Antigravity; currently `gemini-4-hydrogen`), all at high reasoning effort.
- **sol-loop:** GPT Sol runs through the Codex provider.
- Before closing an old or stale PR, run **modernize** on it and give me its verdict.

# When I add ideas while you work

I flesh a feature out while you build it. Sort each idea yourself, tell me in one line where it went, and carry on. One message can hold several. If I say where an idea goes, do that.

- **This thread:** it corrects or completes what this thread is already building, including what I notice when I try it. Once the PR has been reviewed, only fixes and small tweaks.
- **Follow-up:** it could ship on its own, or it needs its own screen, stored data, outside service or research. Don't research or build it here. Add it to the issue that covers it, or file one, with what I said and what is still undecided. Group related ideas in one issue, and put my later ones there too, telling its thread if it has started.
- **When a follow-up starts:** if it needs this PR's code or would edit the same files, after this PR merges. Otherwise now, side by side.
- **Starting it:** this is my standing request for the new thread, so don't ask. In T3 Code, use `t3_thread_launch` with its own worktree from the latest `origin/main`, and give it the issue and this thread's link. It settles the undecided parts with me before building. If it has to wait, keep watching this PR and launch it when the merge wakes you. Start waiting follow-ups one at a time, passing the rest to the new thread. Outside T3 Code, give me the issue link instead.

# Choosing a review

If I name a review, run that one. If I don't, pick the cheapest one that fits. Reviews use up my plan limits, so judge by what breaks if the change is wrong, not by the size of the diff.

- **Read your own diff (most changes outside full stop and full send):** docs, copy, styling, config, tests, dependency bumps, and features or fixes where a mistake would be easy to see and undo.
- **sol-loop, one round at medium effort:** every full stop and full send. Elsewhere: money, stored data, migrations, sync, encryption, auth, permissions, deleting things, concurrency, hard-to-reproduce bugs, or shared code where the tests would miss a break. Run a second round only to check the fix for a blocker or a real bug.
- **council, one round (rare):** a mistake could lose data, lose money or expose private information, and could not be undone. Ask me before a second round.

Keep the cost down:

- Review once, when the change is finished and its checks pass. Don't review again after a rebase, a nit or a docs edit.
- Only the agent that owns the PR starts a review. Subagents and reviewers never do.
- If a reviewer is out of allowance or unavailable, don't retry or switch to another model. Carry on without it, merging included in **full send**, and say in the hand-off that the review did not run.
- In the hand-off, say which review you chose and why, in one line.
