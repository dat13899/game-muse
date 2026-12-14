# Adoption Plan

> **Generated**: 2026-12-14
> **Project phase**: Production (`modes.rigor: minimal`)
> **Engine**: Godot 4.3 (Mobile, GDScript)
> **Template version**: v1.1 (`project.yaml` present)

## Step 1: Fix Blocking Gaps
- None. `project.yaml` present, no v1.0 legacy config conflicts.

## Step 2: Fix High-Priority Gaps
### 2a. Missing `design/game-brief.md`
- **Problem**: `minimal` workflow reads `design/game-brief.md` as source of truth for features and stories.
- **Fix**: Run `/reverse-document` to generate `design/game-brief.md` from existing `.gd` files.
- [x] `design/game-brief.md` created

### 2b. Missing `docs/engine-reference/godot/VERSION.md` (if offline engine checks needed)
- **Problem**: Engine reference folder absent.
- **Fix**: Run `/setup-engine godot` or create `docs/engine-reference/godot/VERSION.md` (`4.3`).
- [ ] Engine reference present

## Step 3: Bootstrap Infrastructure
Not on the minimal path — the brief's build order is the plan. Next: `/create-stories` (or `/dev-story` once stories exist).

## Step 4: Medium-Priority Gaps
### 4a. Complete `project.yaml` engine/budget metadata
- Add `engine.language: gdscript`, `engine.rendering: mobile`, and `performance.target_fps: 60` in `project.yaml`.
- [ ] Metadata added

### 4b. Automated tests directory (`tests/`)
- Run `/test-setup` to establish persistent test suite in `tests/`.
- [x] `tests/` initialized

## Re-run
Run `/adopt` again after creating `design/game-brief.md` to verify compliance.
