# Archived — 2026-09-12

This project has been merged into **MRRC Modern**, which is a strict superset: it drives the
FT-710 *and* the IC-7300 / IC-7300MK2 through a pluggable `RadioBackend`.

- Successor: <https://github.com/cheenle/mrrc_modern>
- Live site: <https://www.vlsc.net/mrrc_modern/>
  (`https://www.vlsc.net/mrrc_ft710/` 301-redirects here)

## Why

Both repositories share the same root commit (`9403e2e`, 2026-07-06). At archive time this
repository had **zero unique source modules** — every one of its 39 Python module names, its
40 Swift files, its Android client, its 15-chapter SDD and its Windows/macOS packaging all
exist in `mrrc_modern` (the packaging specs simply carry the `mrrc_modern_*` name there).

The only commits unique to this repository were **13 website/documentation commits** on the
`scope-redesign` branch — site styling, mobile-layout fixes, and the `fde.html → agentic.html`
rename — none of which touched product code. `mrrc_modern`'s website is a superset of this one.

## What remains valid here

Everything in this repository stays readable as a historical record. In particular:

- `.agents/skills/sdd-guardian/` holds **17 machine-readable constraints** and is one of the
  three gated repositories cited by the VLSC evidence ledger (ft710 17 / modern 21 / ft8 14 =
  52). It is **frozen, not withdrawn** — the constraint counts and the `cat-no-dn` / AD-014
  incident chain documented against this repository remain accurate history.
- `docs/OPERATION_GUIDE.md` records the `radio.vlsc.net:3388` deployment instance, which is
  no longer running.

Deployment is disabled: `website/deploy.sh` exits immediately. See its header comment to
re-enable it if an emergency hotfix is ever required.
