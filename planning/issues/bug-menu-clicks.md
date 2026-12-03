## Summary

During remote (automated) testing in Studio, the first click on a side-menu button right after closing a panel was sometimes ignored. A debug probe showed at least one of those clicks never reached Roblox at all, which points at the remote-control tooling rather than the game. It still needs a check with a real mouse and on touch.

## Steps to reproduce

1. Play in Studio and press PLAY
2. Open the Shop, close it with the X
3. Immediately click Worlds once

**Expected:** the Worlds panel opens on the first click.
**Seen in automated testing:** sometimes nothing happens until a second click.

## Notes

Already done in <code>ba1c51d</code>: no button is nested inside another button, and buttons act on release (<code>Kit.press</code>). If it reproduces by hand, log <code>UserInputService.InputBegan</code> with <code>PlayerGui:GetGuiObjectsAtPosition</code> to see what is under the click.
