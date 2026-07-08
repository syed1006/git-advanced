# Git Gym 🏋️

A self-contained playground for practicing **advanced git** — rebasing, history
rewriting, bisecting, recovering "lost" work, and more.

Each exercise script builds a small throwaway git repo under `sandbox/` with a
realistic mess already in it (tangled history, conflicts, a deleted branch, a
hidden bad commit…). You fix it with real git commands, then a checker verifies
your solution. Break anything — `./gym.sh start <n>` rebuilds the sandbox from
scratch.

## Quick start

```sh
./gym.sh list          # see all exercises + your progress
./gym.sh start 1       # build the sandbox and print the mission
cd sandbox/01-interactive-rebase
# ... do git things ...
cd ../..
./gym.sh check 1       # did you nail it?
```

Stuck?

```sh
./gym.sh hint 1        # a nudge
./gym.sh solution 1    # full spoiler
./gym.sh start 1       # wipe and retry (safe, sandboxes are disposable)
```

## The exercises

| #  | Exercise              | You'll practice                                          |
|----|-----------------------|----------------------------------------------------------|
| 01 | interactive-rebase    | `rebase -i`: squash, reword, drop                        |
| 02 | rebase-conflicts      | rebasing through a conflict, `--continue` / `--abort`    |
| 03 | rebase-onto           | `rebase --onto`: transplant a branch to a new base       |
| 04 | cherry-pick           | lifting one commit off a messy branch                    |
| 05 | reflog-rescue         | `reflog`: undo a hard reset, resurrect a deleted branch  |
| 06 | autosquash            | `commit --fixup` + `rebase -i --autosquash`              |
| 07 | bisect                | `bisect run`: binary-search 15 commits for the bug       |
| 08 | stash                 | `stash -u`, moving WIP to the correct branch             |
| 09 | reset-vs-revert       | undoing shared history vs private history                |
| 10 | split-commit          | `rebase -i` with `edit`: split one commit into two       |

Rough difficulty order — 01→03 build on each other; the rest stand alone.

## Tips

- `git log --oneline --all --graph` before and after every exercise — watching
  the graph change is half the learning.
- Interactive rebase opens your editor. If you prefer VS Code:
  `git config --global core.editor "code --wait"`.
- Mid-rebase panic button: `git rebase --abort`. Post-rebase panic button:
  exercise 05 (`git reflog`).
- Sandboxes are real, independent git repos — `.gitignore`d from this outer
  repo, so nothing you do inside them can hurt anything.

## Verify the gym itself

`tests/solutions.sh` solves every exercise non-interactively and asserts each
checker passes — run it after editing the exercises.
