---
paths:
  - "**/*.py"
  - "**/pyproject.toml"
---

### Python
- Always use type hints on function/method signatures, even when
  writing tests.
- Prefer pathlib over os.path, f-strings over format/%.
- Prefer Pydantic over dataclasses if Pydantic is a project
  dependency.
- Use the project's existing tooling (check pyproject.toml first): its
  formatter, linter, and test runner — don't introduce new ones.
- Run Python commands through the project's package manager, never
  bare `python`, `pytest`, `ruff`, etc. (they may resolve outside the
  project venv):
  - If `uv.lock` exists: `uv run pytest`, `uv run python script.py`
  - If `poetry.lock` exists: `poetry run pytest`, `poetry run python
    script.py`
- No new dependencies without asking.
- No defensive checks for situations that can't occur (hasattr,
  isinstance, None checks on typed params).
- New projects: `uv` for dependencies, `pyright` for type checking,
  `ruff` for linting and formatting, `taskipy` for task commands,
  `pytest` for tests.
