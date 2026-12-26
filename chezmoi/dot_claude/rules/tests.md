---
paths:
  - "**/test_*.py"
  - "**/*_test.*"
  - "**/*.test.*"
  - "**/*.spec.*"
  - "**/tests/**"
  - "**/conftest.py"
---

### Tests
- One behavior per test; name tests test_<behavior>, not test_1.
- Use fixtures and parametrize instead of repeating setup or
  copy-pasted test variants.
- Test observable behavior, not implementation details. Never test
  private methods/functions (leading underscore); test them through
  the public API.
- Use mock assertion helpers (assert_called_once_with,
  assert_called_with, assert_has_calls, assert_not_called) instead of
  inspecting call_args_list or mock.call_args by index.
- Assert on whole objects, not fields: compare full dataclass/pydantic
  instances against an expected instance (assert result ==
  Expected(...)), not field-by-field (x.name == "a") or by index
  (model.names[0] == "aa"). Build the complete expected object and
  compare once.
- Never weaken or delete a failing test to make it pass — fix the code
  or tell me.
- When test data needs people's names, use Berry, Muffin, Alice and
  Natara where possible.
