# Contributing to +1 Wings

## Workflow

1. **Pick an issue** from the current milestone and assign yourself. Unplanned work gets an issue first.
2. **Branch** from `main`: `feature/<issue>-<slug>`, `fix/<issue>-<slug>` or `chore/<issue>-<slug>`
   (for example `feature/12-legon-landmarks`).
3. **Commit** in small steps using [Conventional Commits](https://www.conventionalcommits.org):
   `feat(map): add Balme Library to the Legon world`, `fix(ui): ...`, `test(mock): ...`, `docs: ...`, `chore(ci): ...`.
4. **Rebuild the place file** if you changed anything in `src/`: `python3 tools/build-place.py src PlusOneWings.rbxlx`,
   and commit it with your change. CI fails if it is out of date.
5. **Open a pull request** into `main` with the template filled in, `Closes #<issue>`, labels and the milestone.
6. **Review and merge.** `main` is protected, so nobody pushes to it directly. A pull request can be merged only when:
   - it has been **reviewed by the maintainer** (@Maxorleans55), who merges it; an approval is welcome but not required, so the maintainer can also merge his own pull requests;
   - every review conversation is **resolved**;
   - the **`ci`** check is green (lint, mock-engine play-through, place file up to date);
   - the branch is **up to date with `main`** (use "Update branch" on the pull request if it isn't).

   Merges are **squash merges**, and the branch is deleted afterwards.

The rule is kept as code in `planning/rulesets/protect-main.json` and applied with `tools/github/protect-main.ps1`.

## Running it locally

```
luacheck src                                         # lint
lua5.1 tools/mock/run.lua src                        # mock-engine play-through
python3 tools/build-place.py src PlusOneWings.rbxlx  # rebuild the place, then open it in Roblox Studio
```

Or sync live into Studio with [Rojo](https://rojo.space) and `default.project.json`.

## Ground rules

- The server is authoritative. Clients send requests through the `Action` remote; the server validates and rate-limits them.
- Never invent Roblox asset, animation, game pass or product ids. Use real ids or leave the feature disabled (`id = 0`).
- Balance numbers live in `src/ReplicatedStorage/Wings/Config.lua`, not in the services.
- New behaviour gets a check in `tools/mock/run.lua`.

## Labels

| Group | Labels | Meaning |
|---|---|---|
| type | `epic`, `feature`, `bug`, `chore`, `docs`, `test` | What kind of work it is (exactly one) |
| area | `world-map`, `server`, `client-ui`, `gameplay`, `audio-art`, `ci-tooling` | Which part of the code it touches |
| priority | `P0` to `P3` | P0 blocks a release; P3 is nice to have |
| size | `S`, `M`, `L` | Half a day, one or two days, three days or more (split it) |
| status | `blocked`, `needs-review` | Workflow state |

Labels, milestones and the planned issues are kept as code in `planning/` and applied with
`tools/github/bootstrap.ps1`, so the setup can be reviewed and reproduced.
