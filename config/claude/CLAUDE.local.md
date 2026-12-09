# Work machine layer

Merged into the shared CLAUDE.md by the claude module: a `## ` heading repeated here replaces the shared section, a new one is appended. Nothing above the first `## ` is merged.

## Push

- Never push to origin after committing unless told otherwise

## Branches, worktrees and merges

- Branch names: `PR/#<WI>-Subject` is the one linear branch of an ADO work item, the only one that reaches origin, every commit with a body. Work is split into local leaves that extend its name (`PR/#<WI>-Subject-Detail`), never pushed, each brought back as one squashed commit by `gf land`. Full procedure and the `gf` script: skill `gitflow`
- Worktrees: name the directory `wt-<project>-<feature-or-branch>`. Never use the `zz-` prefix for a worktree: `zz-` marks internal, non-canonical projects hosted on our repos, not throwaway worktrees
- Merges: a ticket branch enters its integration branch through its PR, completed as a merge (no fast-forward) whose message is rewritten in English with a 3 to 5 line body (`gf pr-message`). Elsewhere, merge feature branches with `--no-ff`, keep the default subject (`Merge branch 'x' into y`) and add a 3 to 5 line body: enough to know what it was about and why, not the details. A merge lacking this body gets reworded (same tree, parents and dates), never squashed

## Azure DevOps work items

When work is tied to an ADO work item (a `PR/#<id>-*` branch, or the user names one), keep its state in step with the work: `az boards work-item update --id <id> --state "<state>"`. User Story and Bug share these steps:

| When | State |
|---|---|
| A WI is created and will be tackled now (ask the user if unclear) | `New`, assigned to the user; otherwise it stays `Proposed` |
| The ticket branch `PR/#<id>-*` is created | `Active` (from `Proposed`, `New` or `Reopened`; a `Proposed` WI goes through `New` and the assignment first) |
| The PR is published, not draft (created without `--draft`, or a draft switched with `--draft false`) | `Review` |
| The PR is completed: approved and merged (`az repos pr show` status `completed`) | `Merge request` |

- `Merge request` is the last state the user may set. Never set `Resolved`, `InTest`, `ReleaseTest`, `Closed` or `Removed`, and leave alone a WI already past `Merge request`: colleagues take over from there
- Only move forward: a WI already at or past the target state stays as it is, and moving back needs the user's go-ahead
- Assign an unassigned WI with `--assigned-to "$(az account show --query user.name -o tsv)"`; ask before taking one assigned to a colleague
- Link the PR to its WI (`az repos pr create --work-items <id>`) and never let ADO move the WI on completion (`--transition-work-items false`; in the web UI, untick "Complete associated work items")
- Run the update as soon as its step happens. The gitflow guard's permission prompt is the confirmation: a state-only update needs no AskUserQuestion. When starting on an existing `PR/#<id>-*` branch, read the state once (`az boards work-item show --id <id> --query 'fields."System.State"'`) and catch up if it lags behind the branch or the PR
- A `Task` only goes to `Active` with its branch, never `Closed`. A `#NOWI` branch has no WI: nothing to update
- `az devops` defaults point at `conferosas/peren`; another project needs `--org`/`--project`
