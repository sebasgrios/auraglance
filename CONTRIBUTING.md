# Contributing to AuraGlance

The workflow follows the conventions reviewed in LootGlance at commit `8a09ac7`. The repositories and release artifacts are independent.

1. Link a GitHub Issue with acceptance criteria and Forever evidence.
2. Open an OpenSpec proposal for the next feature or compatibility change on a `spec/<change-id>` branch. Record the pinned client source and remaining client checks.
3. After the owner approves the proposal and it is on `main`, implement it on a separate branch such as `feat/001-native-group-auras`. Use Conventional Commits and assign the implementation PR to `@sebasgrios`.
4. Run the shared checks, update the documentation, and record actual client results before archiving the change. The owner approves merges and releases.

The initial prototype groups the first proposal and implementation locally to enable testing on an empty repository. Its OpenSpec change stays active pending client evidence.

Use Node 24, Python 3.11 or newer and Lua 5.1. From the repository root, run `npm ci` and `OPENSPEC_TELEMETRY=0 npm run check`. The package lockfile covers development tools only. Use `npm ci --cache /tmp/auraglance-npm` if the default cache is read-only. See the [test and release guide](docs/TESTING.md).
