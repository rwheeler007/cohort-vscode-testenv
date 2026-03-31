# Cohort Test Environment

Isolated VS Code instance that simulates a fresh user install.

## Quick Start

```powershell
# First run — creates clean environment + installs extension from marketplace
.\launch-clean.ps1

# Full reset — wipe everything and start over
.\launch-clean.ps1 -Reset
```

## What This Does

- Launches VS Code with `--user-data-dir` and `--extensions-dir` pointing to local dirs
- No access to your normal extensions, settings, keybindings, or cached state
- Extension installs from the marketplace (same version users get)
- Workspace is an empty `workspace/` folder (no .cohort/, no .mcp.json)

## Verification

Inside the test VS Code instance, open a terminal and run:

```powershell
.\verify.ps1
```

This checks: Python, cohort package, server deps, desktop deps, Bun, Claude CLI, .cohort/ scaffolding, .mcp.json, and settings.local.json.

## What to Test

1. **Extension activation**: Does the Cohort status bar item appear?
2. **Scaffolding**: Open Cohort panel — does .cohort/ get created? Does .mcp.json have servers?
3. **Server start**: Does the server start? Check Output > Cohort channel.
4. **Channel session**: Does "Channel: #general" terminal appear? Does it confirm the dev-channels prompt?
5. **Agent messaging**: Post @python_developer in #general — does it route and respond?
6. **Bun auto-install**: If Bun is missing, does the install prompt appear?
7. **Settings.local.json**: After setup wizard, is the key 'cohort-api' (not 'cohort')? Does it have env?

## Files

| File | Purpose |
|------|---------|
| `launch-clean.ps1` | Launch isolated VS Code (with -Reset flag to wipe) |
| `verify.ps1` | Run inside test workspace to check dependencies |
| `workspace/` | Empty workspace folder (simulates user's project) |
| `user-data/` | Isolated VS Code settings/state (gitignored) |
| `extensions/` | Isolated extension installs (gitignored) |
