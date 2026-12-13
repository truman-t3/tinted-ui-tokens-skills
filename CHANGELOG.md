# Changelog

All notable changes to this project are documented here. The format is based on
[Keep a Changelog](https://keepachangelog.com/), and this project adheres to
[Semantic Versioning](https://semver.org/).

## [1.7.0] - 2026-12-13

### Added · 新增
- **One-command installers — the last open Roadmap item is now done.**
  `install.sh` (macOS / Linux / Git Bash) and `install.ps1` (Windows PowerShell 5.1+)
  install the skill to `~/.workbuddy/skills/tinted-ui-tokens-skills` and can wire an
  agent's native rule file into the current project in the same step
  (`--agent cursor` / `-Agent cursor`). Supports `--dest`, `--force`, `--list`.
  Runs offline from inside the repo; clones automatically if the script is downloaded
  standalone. Covers all 15 agents.
- **`scripts/test_install.py`** — cross-platform installer test suite (19 assertions):
  list/help, agent rule wiring, overwrite guard, `--force`, payload exclusions
  (`.git` / `__pycache__`), unknown-agent rejection, and an end-to-end run of the
  **installed** generator. Wired into CI.
- **`.gitattributes`** — pins LF for shell/Python files so a Windows checkout can't
  turn `install.sh` into CRLF and break bash; CRLF for the PowerShell installer.
- **`skill.json`**: added `skillhub` link; `install` now leads with the one-line
  SkillHub command + installers, with manual clone as fallback.

### Fixed · 修复
- **`skill.json` version drift**: still `1.5.0` while the skill was at `1.6.0`.
  All four version sources now agree (SKILL.md / CHANGELOG / skill.json / tag).
- **CI version guard extended** to include `skill.json`, so a forgotten manifest
  bump can never ship again.
- **CI `paths` filter** now includes `skill.json`, `CHANGELOG.md`, `README.md`,
  `examples/**`, `install.sh`, `install.ps1` — previously editing those alone
  didn't trigger validation at all.
- **CI actions modernized**: `actions/checkout@v4` / `actions/setup-python@v5` →
  `@v7`, clearing the Node.js 20 deprecation warnings on current runners.

### Docs · 文档
- README (EN + ZH): Quick Install now leads with the one-command installer;
  Roadmap's installer item checked off.
- Changelog entries for the two commits that landed after the v1.6.0 tag and were
  never released (`adf2c5c`, `20c031e`): clickable `assets/gallery.png` preview
  CTA in both language sections, arrow-style top gallery links, and the
  **"Get it on SkillHub" badge + Install-via-SkillHub section** that closed the
  GitHub ↔ SkillHub loop.

## [1.6.0] - 2026-08-05

### Added · 新增
- **Examples 扩到 10 个色系（覆盖完整色轮）**：red / orange / amber / green / teal / blue / indigo / violet / pink / warm，每个 `--format all` 出全 5 种格式（css / html / json / tailwind / scss）。`examples/index.html` 画廊重写为 10 色系网格，每张卡用**真实生成**的 token 值渲染明暗双主题 UI 样例（含 on-brand 按钮与 error/warning/success 语义色点），线上预览同步刷新。
- **README 借鉴成熟跨 agent skill 的「低门槛」写法**（参考 `nextlevelbuilder/ui-ux-pro-max-skill`）：痛点开场钩子（"Why does your UI look cheap?"）、目录导航(TOC)、10 色系示例表、FAQ / 自助排查小节；中英文同步。

### Docs · 文档
- `examples/README.md` 更新为 10 色系表。

## [1.5.0] - 2026-08-05

### Added
- **Standard `skill.json` manifest** at the repo root — a portable, marketplace-friendly
  description of the skill (name, displayName, version, keywords, `platforms`, `install`).
  Mirrors the convention used by mature cross-agent skill repos.
- **6 more agent integrations — coverage grows 8 → 15.** Native rule files now ship for
  **Kiro** (`.kiro/steering/`), **RooCode** (`.roo/rules/`), **Kilo Code** (`.roo/rules/`),
  **Trae** (`.trae/rules/`), **CodeBuddy** (`.codebuddy/rules/`), and **Augment**
  (`.augment/rules/`), each with the correct frontmatter for that agent. See the
  compatibility table in `README.md` and the wiring docs in `agents/`.
- **Pre-delivery checklist + anti-patterns** in `references/principles.md`: an 8-point
  accessibility acceptance list and a "common mistakes" section, so consumers can verify a
  generated system before shipping. Surfaced from `SKILL.md` and `INSTRUCTIONS.md`.
- **Community health files**: `CODE_OF_CONDUCT.md` (Contributor Covenant) and `SECURITY.md`.
- **Richer README badges** (version, stars, 15-agent platform count, WCAG AA) in both
  English and 中文, plus bilingual "Pre-delivery Checklist" sections and an updated
  Roadmap (the CI validation item is now done).

### Changed
- **CI now enforces version consistency** (`SKILL.md` version == `CHANGELOG` top version;
  and == the git tag when a release tag triggers the run). A forgotten version bump fails
  CI instead of shipping silently.

## [1.4.1] - 2026-07-20

### Fixed
- **`--color-on-brand` is now WCAG AA-guaranteed on every brand hue.** It used to
  pick the better of a near-white / near-black tint but never compensated to the
  4.5:1 floor, so warm mid hues like orange (`#C4502A`) dropped to **4.40:1**.
  It now runs through the same `ensure_contrast` nudge as body text, so the
  on-brand contrast is >= 4.5:1 for blue / green / red / orange / purple alike.
  (Caught by the new multi-hue contrast check below.)

### Added
- **CI now tests every output format, not just CSS.** `scripts/smoke_test.py`
  gained `check_formats()`: it generates `--format json/tailwind/scss/all`,
  asserts each returns exit 0, parses the DTCG JSON (and re-locks the bg golden),
  and validates `tailwind.config.js` / `_tokens.scss` structure. It also asserts
  on-brand contrast >= 4.5 across five hues, broadening the old single-blue golden.

### Docs
- All 7 non-Claude agent rule files (Cursor, Codex, Cline, WindSurf, Copilot,
  Gemini CLI, Aider) now document the v1.4.0 flags: `--format`, `--tint-strength`,
  and the auto `--color-on-brand` token.

## [1.4.0] - 2026-07-18

### Added
- **WCAG 2.1 contrast auto-check + compensation.** Every text-on-surface pair
  is measured with the relative-luminance formula; if it falls below AA
  (4.5:1 normal / 3:1 muted) the text is nudged along its HSL lightness axis
  until it passes — so readability always wins and the brand hue-lean is kept
  wherever lightness does not hit an extreme. The CLI prints the final three
  contrast ratios (light / dark / on-brand).
- **`--color-on-brand` token.** A readable text/icon color to place ON
  `--color-brand` (tinted near-white or near-black, never pure `#FFF`/`#000`),
  auto-chosen by contrast. Used by the new primary button in `preview.html`.
- **Adjustable tint strength.** `--tint-strength subtle|normal|strong` scales
  every blend factor uniformly (0.6 / 1.0 / 1.6) — stronger brand presence
  without editing code. WCAG compensation still runs afterwards.
- **Industry export formats.** `--format` now also emits W3C DTCG
  `tokens.json`, `tailwind.config.js`, and `_tokens.scss`; `all` = css + html +
  json + tailwind + scss. `css` / `html` / `both` stay backward compatible.
- **Numeric golden-value regression test.** `scripts/smoke_test.py` now locks 9
  key tokens for `#2563EB` (normal) to exact hex values and asserts the three
  critical WCAG AA contrast pairs (>= 4.5:1), catching silent numeric drift
  like the old HSL→RGB channel-mapping bug.

## [1.3.1] - 2026-07-18

### Fixed
- Dark-mode topbar title text in `preview.html` was invisible because
  `.brand-meta b` only inherited `color` from `body`; the inherited value
  resolved against the light theme and stayed dark on the dark card surface.
  Added explicit `color: var(--color-text);` so the title re-resolves in dark
  mode and remains readable.
- Regenerated `assets/preview.png` from the fixed `preview.html` so the README
  preview now shows a legible title in both light and dark halves.
- Updated the English and Chinese README preview captions to note the title
  legibility in both themes, keeping the two sections synchronized.

## [1.2.0] - 2026-07-18

### Added
- `scripts/smoke_test.py` — a shared generator smoke + robustness test run by
  both CI and contributors, so "passes locally" == "passes CI". Covers
  cool/warm/balanced brands, valid-hex assertions, semantic sanity, invalid-input
  rejection, and **extreme/degenerate brands** (pure black/white/gray, short and
  lowercase hex) which must not crash.
- Ready-to-use native rule files for every remaining agent — copy in, no
  hand-assembly: `agents/codex/AGENTS.md`, `agents/aider/CONVENTIONS.md`,
  `agents/windsurf/.windsurfrules`, `agents/cline/.clinerules`,
  `agents/copilot/copilot-instructions.md`, `agents/gemini-cli/GEMINI.md`
  (Cursor already shipped `tinted-ui-tokens-skills.mdc`).
- `assets/preview.svg` — a faithful light + dark preview (built from the real
  `#2563EB` token values), embedded in both README language sections.

### Changed
- CI (`validate.yml`) now delegates to `scripts/smoke_test.py` instead of inline
  bash, adding extreme-color robustness coverage.
- Per-agent READMEs and the `agents/` index now point at the ready-made rule
  files.
- `CONTRIBUTING.md` local-check instructions corrected to reference both
  `validate_skill.py` and `smoke_test.py`.

## [1.1.0] - 2026-07-18

### Added
- `LICENSE` (MIT) — the repository now ships an explicit license file (README
  already declared MIT; the file was missing).
- `CHANGELOG.md` — release history.
- `CONTRIBUTING.md` — contribution guidelines.

### Changed
- `SKILL.md` `name:` synced from `tinted-ui-tokens` to `tinted-ui-tokens-skills`
  so it matches the repository slug.
- Cursor rule file renamed `tinted-ui-tokens.mdc` → `tinted-ui-tokens-skills.mdc`
  to match the slug; the Cursor README references were updated accordingly.

## [1.0.0] - 2026-07-11

### Added
- Initial release: brand-agnostic tinted design-token generator
  (`scripts/generate_tokens.py`).
- `SKILL.md` (WorkBuddy / Claude Code) plus `INSTRUCTIONS.md` (agent-neutral
  core instructions).
- Cross-agent wiring docs under `agents/` for Claude Code, Cursor,
  OpenAI Codex, Cline, Aider, WindSurf, GitHub Copilot, and Gemini CLI.
- `references/principles.md` distilling the essay 《你的UI廉价，错在颜色》.
- GitHub Actions CI (`validate.yml`) running frontmatter + smoke + semantic
  sanity checks.
- Bilingual README with a cross-agent compatibility table.
