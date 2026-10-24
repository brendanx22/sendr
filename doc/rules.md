# SendR — Project Rules

## Documentation rules (avoid repetitive corrections)

1. **All project markdown documents live in `doc/`.** Never create new `.md` files at the repo root. The only root exception is `README.md`.
2. `doc/SendR_PRD-merged.md` is the **single source of truth** for product scope. `doc/SendR_PRD.md` is the earlier draft, kept only for reference — when the two conflict, the merged PRD wins.
3. `doc/features.md` is the build feature list derived from that PRD. Update it whenever scope changes in the PRD.
4. Planned future docs (`design.md`, etc.) belong in `doc/`.
