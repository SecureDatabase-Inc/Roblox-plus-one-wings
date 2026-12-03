# Contributing to +1 Wings

## Workflow

1. **Pick an issue** from the current milestone and assign yourself. Unplanned work gets an issue first.
2. **Branch** from <code>main</code>: <code>feature/&lt;issue&gt;-&lt;slug&gt;</code>, <code>fix/&lt;issue&gt;-&lt;slug&gt;</code> or <code>chore/&lt;issue&gt;-&lt;slug&gt;</code>
   (for example <code>feature/12-legon-landmarks</code>).
3. **Commit** in small steps using [Conventional Commits](https://www.conventionalcommits.org):
   <code>feat(map): add Balme Library to the Legon world</code>, <code>fix(ui): ...</code>, <code>test(mock): ...</code>, <code>docs: ...</code>, <code>chore(ci): ...</code>.
4. **Rebuild the place file** if you changed anything in <code>src/</code>: <code>python3 tools/build-place.py src PlusOneWings.rbxlx</code>,
   and commit it with your change. CI fails if it is out of date.
5. **Open a pull request** into <code>main</code> with the template filled in, <code>Closes #&lt;issue&gt;</code>, labels and the milestone.
6. **Review and merge.** <code>main</code> is protected, so nobody pushes to it directly. A pull request can be merged only when:
   - it has been **reviewed by the maintainer** (@Maxorleans55), who merges it; an approval is welcome but not required, so the maintainer can also merge his own pull requests;
   - every review conversation is **resolved**;
   - the **<code>ci</code>** check is green (lint, mock-engine play-through, place file up to date);
   - the branch is **up to date with <code>main</code>** (use "Update branch" on the pull request if it isn't).

   Merges are **squash merges**, and the branch is deleted afterwards.

The rule is kept as code in <code>planning/rulesets/protect-main.json</code> and applied with <code>tools/github/protect-main.ps1</code>.

## Running it locally

~~~
luacheck src
lua5.1 tools/mock/run.lua src
python3 tools/build-place.py src PlusOneWings.rbxlx
~~~

Or sync live into Studio with [Rojo](https://rojo.space) and <code>default.project.json</code>.

## Ground rules

- The server is authoritative. Clients send requests through the <code>Action</code> remote; the server validates and rate-limits them.
- Never invent Roblox asset, animation, game pass or product ids. Use real ids or leave the feature disabled (<code>id = 0</code>).
- Balance numbers live in <code>src/ReplicatedStorage/Wings/Config.lua</code>, not in the services.
- New behaviour gets a check in <code>tools/mock/run.lua</code>.

## Labels

| Group | Labels | Meaning |
|---|---|---|
| type | <code>epic</code>, <code>feature</code>, <code>bug</code>, <code>chore</code>, <code>docs</code>, <code>test</code> | What kind of work it is (exactly one) |
| area | <code>world-map</code>, <code>server</code>, <code>client-ui</code>, <code>gameplay</code>, <code>audio-art</code>, <code>ci-tooling</code> | Which part of the code it touches |
| priority | <code>P0</code> to <code>P3</code> | P0 blocks a release; P3 is nice to have |
| size | <code>S</code>, <code>M</code>, <code>L</code> | Half a day, one or two days, three days or more (split it) |
| status | <code>blocked</code>, <code>needs-review</code> | Workflow state |

Labels, milestones and the planned issues are kept as code in <code>planning/</code> and applied with
<code>tools/github/bootstrap.ps1</code>, so the setup can be reviewed and reproduced.
