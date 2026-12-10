# Worktrees

- A worktree lives inside its main repo, under `.worktrees/<name>`, created from the main checkout: `git worktree add .worktrees/<name> <branch>` (`-b <branch> <base>` for a new branch). `.worktrees/` is ignored globally (`~/.gitignore`)
- Name: `<WI>-<Subject>` for a work-item branch (`PR/#3589-ApiActionCollection` → `3589-ApiActionCollection`), otherwise the branch's subject (`PR/#NOWI-Foo` → `Foo`, `feature/nodes-view` → `nodes-view`)
- Never a sibling folder in `~/dev`, never the `zz-` prefix: `zz-` marks internal, non-canonical projects hosted on our repos
- Keep a worktree only while it holds something origin lacks: unpushed commits, or untracked files it needs (test data…). Once everything is on origin, remove it with `git worktree remove`; it is recreated when needed
- Claude Code's own throwaway worktrees (`EnterWorktree`, `claude -w`) stay in `.claude/worktrees/`
