#!/usr/bin/env python3
"""Cross-platform tests for the one-command installers.

CI-equivalent: `python scripts/test_install.py`
Bash installer is fully exercised on every platform that has bash; the
PowerShell installer is exercised when powershell/pwsh is available, otherwise
its help/list output is verified statically.
"""
import os
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SH = os.path.join(ROOT, 'install.sh')
PS1 = os.path.join(ROOT, 'install.ps1')
AGENTS = ['workbuddy', 'claude-code', 'cursor', 'codex', 'cline', 'aider',
          'windsurf', 'copilot', 'gemini-cli', 'kiro', 'roocode', 'kilocode',
          'trae', 'codebuddy', 'augment']

failures = []


def check(cond, label):
    if cond:
        print(f'  OK {label}')
    else:
        print(f'  FAIL {label}')
        failures.append(label)


def run(cmd, cwd=None):
    return subprocess.run(cmd, cwd=cwd, capture_output=True, text=True,
                          timeout=120, shell=False)


def main():
    print('test_install: bash installer')
    bash = shutil.which('bash') or shutil.which('bash.exe')
    if not bash:
        print('  SKIP bash not available')
    else:
        tmp = tempfile.mkdtemp(prefix='tinted-install-test-')
        try:
            dest = os.path.join(tmp, 'dest')
            project = os.path.join(tmp, 'project')
            os.makedirs(project)

            r = run([bash, SH, '--list'])
            check(r.returncode == 0, 'install.sh --list exits 0')
            check(all(a in r.stdout.split() for a in AGENTS), '--list covers all 15 agents')

            r = run([bash, SH, '--help'])
            check(r.returncode == 0 and '--force' in r.stdout, '--help documents --force')

            r = run([bash, SH, '--dest', dest, '--agent', 'codex'], cwd=project)
            check(r.returncode == 0, f'install.sh --dest --agent codex (rc={r.returncode})'
                  + (f' stderr={r.stderr.strip()[:300]}' if r.returncode else ''))
            check(os.path.isfile(os.path.join(dest, 'SKILL.md')), 'SKILL.md installed')
            check(os.path.isfile(os.path.join(dest, 'scripts', 'generate_tokens.py')),
                  'generator installed')
            check(os.path.isfile(os.path.join(project, 'AGENTS.md')),
                  'codex rule written to project root')
            check(not os.path.exists(os.path.join(dest, '.git')), '.git excluded from payload')
            check(not any(n == '__pycache__' for _, dirs, _ in os.walk(dest) for n in dirs),
                  '__pycache__ excluded from payload')

            r2 = run([bash, SH, '--dest', dest], cwd=project)
            check(r2.returncode != 0, 'existing install rejected without --force')

            r3 = run([bash, SH, '--dest', dest, '--force', '--agent', 'cursor'], cwd=project)
            check(r3.returncode == 0, '--force replaces install (rc=' + str(r3.returncode) + ')')
            check(os.path.isfile(os.path.join(project, '.cursor', 'rules',
                                             'tinted-ui-tokens-skills.mdc')),
                  'cursor rule written to .cursor/rules/')

            r4 = run([bash, SH, '--agent', 'not-a-real-agent', '--dest',
                      os.path.join(tmp, 'dest2')], cwd=project)
            check(r4.returncode != 0, 'unknown agent rejected')

            # Installed generator must actually run.
            py = sys.executable
            r5 = run([py, os.path.join(dest, 'scripts', 'generate_tokens.py'),
                      '--brand', '#2563EB', '--format', 'css',
                      '--out', os.path.join(tmp, 'out')], cwd=tmp)
            check(r5.returncode == 0, 'installed generator runs end-to-end (rc=' + str(r5.returncode) + ')'
                  + (f' stderr={r5.stderr.strip()[:300]}' if r5.returncode else ''))
        finally:
            shutil.rmtree(tmp, ignore_errors=True)

    print('test_install: powershell installer')
    ps = shutil.which('pwsh') or shutil.which('powershell') or shutil.which('powershell.exe')
    if not ps:
        src = open(PS1, encoding='utf-8').read()
        check('-List' in src and '-Force' in src, 'install.ps1 exposes -List / -Force (static)')
        check(all(a in src for a in AGENTS), 'install.ps1 AgentMap covers all 15 agents (static)')
        print('  SKIP powershell not available on this runner')
    else:
        tmp = tempfile.mkdtemp(prefix='tinted-install-ps-')
        try:
            dest = os.path.join(tmp, 'dest')
            project = os.path.join(tmp, 'project')
            os.makedirs(project)
            args = ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass',
                    '-File', PS1]
            r = run([ps] + args + ['-List'])
            check(r.returncode == 0, 'install.ps1 -List exits 0')
            check(all(a in r.stdout for a in AGENTS), '-List covers all 15 agents')
            r = run([ps] + args + ['-Dest', dest, '-Agent', 'cursor'], cwd=project)
            check(r.returncode == 0, f'install.ps1 -Dest -Agent (rc={r.returncode})'
                  + (f' stderr={r.stderr.strip()[:300]}' if r.returncode else ''))
            check(os.path.isfile(os.path.join(dest, 'SKILL.md')), 'SKILL.md installed (ps1)')
            check(os.path.isfile(os.path.join(project, '.cursor', 'rules',
                                             'tinted-ui-tokens-skills.mdc')),
                  'cursor rule written (ps1)')
        finally:
            shutil.rmtree(tmp, ignore_errors=True)

    if failures:
        print(f'\nFAIL: {len(failures)} installer test(s) failed: ' + '; '.join(failures))
        return 1
    print('\nPASS: installers OK')
    return 0


if __name__ == '__main__':
    sys.exit(main())
