# AuraGlance development

- Use the existing Codex Cloud checkout. Keep source, specifications, technical documentation and PR material in English. Communicate with the Product Owner in Spanish.
- Read [CONTRIBUTING.md](CONTRIBUTING.md) and [Forever evidence](docs/FOREVER_FEASIBILITY.md) before changing game-facing code.
- Track subsequent features in GitHub Issues and OpenSpec. Use dedicated branches, Conventional Commits and owner-reviewed PRs. Keep publication under the owner's control.
- Use Lua 5.1 syntax, one addon namespace and native resources. Keep production code independent of LootGlance and external addons. Keep event handlers narrow and update only the affected frames.
- Validate API, frame lifecycle, combat behavior and performance against the actual Forever client. Report source inspection, offline tests and real-client results separately.
- Before a functional PR, synchronize the active OpenSpec tasks, README, compatibility evidence, test matrix and changelog.
