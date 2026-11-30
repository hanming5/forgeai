# Contributing to ForgeAI

Thank you for your interest in contributing! ForgeAI grows with its community.

## Ways to Contribute

- 🐛 **Bug reports** — Open a GitHub Issue with reproduction steps
- 💡 **Feature requests** — Describe the use case and expected API
- 🔧 **Code** — See the workflow below
- 📖 **Documentation** — Improvements to README, inline comments, examples
- 💰 **Donations** — Help fund development time (see README)

## Code Contribution Workflow

```bash
1. Fork the repository on GitHub
2. git clone https://github.com/<you>/ForgeAI
3. git checkout -b feat/your-feature
4. Implement + add tests in tests/
5. git commit -m "feat: add MyNewLayer"
6. git push origin feat/your-feature
7. Open a Pull Request against main
```

## Coding Standards

- MQL5 class names: `CMyClass` (C prefix, PascalCase)
- Methods: `camelCase()`
- Constants: `UPPER_SNAKE_CASE`
- All public methods must have a `//--- brief description` comment
- All new layers must implement the `CBaseLayer` interface

## Commit Message Convention

```
feat: short description        # new feature
fix: short description         # bug fix
docs: short description        # documentation only
refactor: short description    # code refactor
test: short description        # tests
```
