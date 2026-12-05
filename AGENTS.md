# AI Engineering repository instructions

This repository is the canonical source for the versioned AI Engineering Bootstrap: a small, durable baseline for improving AI-assisted engineering setups across multiple repositories.

Do not turn it into a project-specific instruction set or a catalogue of every possible agent technique.

## Source of truth

- `BOOTSTRAP.md` is the canonical current bootstrap.
- `VERSION` is the canonical current baseline number.
- `CHANGELOG.md` records material baseline changes.
- `migrations/` explains semantic upgrades between adjacent versions.
- `templates/` contains small adoption templates, not generated copies of project instructions.
- `skills/` contains distributable agent procedures that are thin adapters over the bootstrap, not baseline content. Changing them does not require a baseline release, and they must not duplicate bootstrap guidance.
- `MAINTENANCE.md` is the source-repository radar, self-audit, subtractive-review, and release-gate runbook.

## Releases

Before advancing a baseline, follow `MAINTENANCE.md`. Run `scripts/verify-release.sh` before declaring a release complete; the same check must pass in CI.

Release invariant: a baseline version must not be advanced unless `BOOTSTRAP.md`, `VERSION`, `CHANGELOG.md`, the migration guide from the previous version, and `templates/.ai-engineering.yml` agree. If one is missing or inconsistent, the release is incomplete.

The script checks:

- the required files exist, the template's marker fields are intact, the workflow runs the script, the current changelog entry is not marked as pending, and each skill's `evals/evals.json` names its skill
- `BOOTSTRAP.md`, `VERSION`, `README.md`, `CHANGELOG.md`, the migration guide from the previous version, and `templates/.ai-engineering.yml` name the same version
- the migration chain is continuous, the current guide has its required headings, and the current changelog entry records `Removed` and `Maintenance review`
- every `vN-to-vM` reference in `BOOTSTRAP.md`, `README.md`, `CHANGELOG.md`, and `migrations/` has a guide
- `section N` and `sections N and M` in `BOOTSTRAP.md`, the current migration guide, `README.md`, this file, `MAINTENANCE.md`, and skills name an existing `BOOTSTRAP.md` heading
- relative Markdown links in `README.md`, this file, `MAINTENANCE.md`, `CHANGELOG.md`, `migrations/`, and skills resolve, as do backticked paths in those files whose first directory exists in this repository
- `BOOTSTRAP.md` repeats no line of 60+ characters, and skills copy no 60+-character `BOOTSTRAP.md` sentence verbatim; text is split into sentences only at a full stop, question mark, or exclamation mark, so a heading or list item without one is joined to the next sentence and a copy inside that joined text goes unnoticed
- skill frontmatter follows the Agent Skills specification, there is no root `.ai-engineering.yml`, and this file has at most 100 lines
- `skills/ai-engineering-upgrade/scripts/check-setup.sh` refuses this repository, accepts a marker built from the template, and rejects a branch name as `source_commit`

Once a baseline version has been adopted by a participating project, treat it as immutable. Further semantic changes belong in the next baseline version.

## Editing principles

- Baseline content obeys its own rules: every persistent instruction earns its context cost, every artifact, stage, or coordination boundary earns its coordination cost, and ablation applies before creation as well as after (`BOOTSTRAP.md` sections 1 and 11).
- Prefer native agent capabilities over custom orchestration or compatibility infrastructure where sufficient (`BOOTSTRAP.md` section 3).
- Do not add permanent complexity because a tool supports it.
- Preserve the tool-agnostic core where practical. Put tool-specific behavior in the bootstrap only when it materially affects repository setup decisions.
- Treat new industry terminology as a prompt to test an underlying engineering principle, not as a reason to add a section by name.
- Migration guidance tells an upgrade agent what changed, what to reassess, what to preserve, what was removed, and how to verify. It must not require participating repositories to mirror this repository's files or structure.

## Release review judgment

The script cannot judge these. Check them before declaring a release complete:

- whether the release-invariant files describe the same release
- broken internal references the script does not cover
- contradictions, and duplication that is not verbatim
- stale tool assumptions and unsupported example syntax
- unnecessary verbosity
- whether new persistent artifacts survive pre-creation ablation
- whether new orchestration complexity is justified
- whether migration guidance lets an older participating repository upgrade without replaying obsolete intermediate states or creating temporary infrastructure
- whether the latest radar, source self-audit, and subtractive release review satisfy `MAINTENANCE.md`

## Public scope and safety

This repository may be consumed by external users and coding agents. Keep examples generic and portable, and do not assume access to private repositories, private tooling, internal infrastructure, or personal context.

Do not store project-specific domain facts, secrets, credentials, production configuration, personal data, or task-specific context here.
