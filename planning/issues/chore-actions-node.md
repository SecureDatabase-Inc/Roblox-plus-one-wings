## Summary

GitHub Actions warns that Node.js 20 actions are deprecated: <code>actions/checkout@v4</code> and <code>actions/upload-artifact@v4</code> are being forced to run on Node.js 24.

## Tasks

- [ ] Bump both actions in <code>.github/workflows/game.yml</code> to their current major versions that run on Node.js 24
- [ ] Confirm the workflow still lints, runs the mock play-through, builds and commits the place file

## Acceptance criteria

- The workflow run shows no deprecation annotations
