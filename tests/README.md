# Test Infrastructure

**Engine**: Godot 4.3 (Mobile, GDScript)
**Test Runner**: Native Godot headless runner (`res://tests/run_tests.gd`)
**CI**: `.github/workflows/tests.yml`
**Setup date**: 2026-12-14

## Directory Layout
```
tests/
  run_tests.gd          # Headless integration & system assertions
  smoke/                # Critical path checklist for /smoke-check
production/qa/
  evidence/             # Screenshots and manual sign-off records
```

## Running Tests
```powershell
Godot_v4.3-stable_win64_console.exe --path . --headless --script res://tests/run_tests.gd
```
