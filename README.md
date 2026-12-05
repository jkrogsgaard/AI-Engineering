# AI Engineering

> **For AI coding agents:** If you were pointed to this repository to set up or upgrade another repository, read `BOOTSTRAP.md` first and apply it to your current working repository. Treat it as an audit, not a template. Do not modify this baseline repository unless explicitly asked to do so.

A canonical, versioned baseline for setting up repositories for effective AI-assisted engineering.

The goal is not to copy one fixed repository structure everywhere. The goal is to give each repository the smallest amount of durable context, documentation, tooling, and orchestration that reliably improves engineering work.

## Quick start

Give your coding agent this prompt:

```text
Set up or upgrade this repository using the latest AI Engineering Bootstrap:

https://github.com/jkrogsgaard/AI-Engineering
```

That should be sufficient when the agent can read the repository. The README directs the agent to the canonical `BOOTSTRAP.md`, which then tells it how to inspect and improve the current working repository.

If the agent cannot access external GitHub repositories or the internet, provide `BOOTSTRAP.md` and the relevant migration guides directly instead.

Use the same prompt for new and existing repositories. The bootstrap adapts the setup to the repository instead of requiring one fixed structure.

## Current baseline

See `VERSION` for the current baseline version and `BOOTSTRAP.md` for the canonical bootstrap prompt.

Current version: **v10**.

## How projects consume the baseline

Projects should not blindly copy future baseline changes into their local AI instructions.

Instead, each participating repository records the baseline version and exact upstream source commit it was last reviewed against, using `templates/.ai-engineering.yml`. When a new baseline is released, it performs one upgrade audit across the adjacent migration guides, as described in `BOOTSTRAP.md` section 12.

The baseline version is therefore a **review provenance marker**, not a guarantee that every repository contains identical files.

### Running the audit as a skill

`skills/ai-engineering-upgrade/` packages the bootstrap and upgrade audit as an Agent Skills-compatible procedure. Install it once at user level so it is available in every repository, for example:

```sh
ln -s /path/to/AI-Engineering/skills/ai-engineering-upgrade ~/.claude/skills/ai-engineering-upgrade
```

or copy the directory into a repository's `.claude/skills/` (or `.agents/skills/` for tools that read that location). Then invoke `/ai-engineering-upgrade`, or ask the agent to upgrade the repository against this baseline. The skill fetches this repository at an exact commit and follows the canonical `BOOTSTRAP.md`; it duplicates no baseline content, so it does not change when a new baseline is released. Its bundled `skills/ai-engineering-upgrade/scripts/check-setup.sh` stops in this baseline repository and validates the target's provenance marker.

## Maintaining this repository

`AGENTS.md` holds the repository layout, release invariant, and editing rules. `MAINTENANCE.md` holds the radar, self-audit, subtractive review, and release gate. `./scripts/verify-release.sh` enforces the mechanical checks locally and in CI.

## License

MIT. See `LICENSE`.
