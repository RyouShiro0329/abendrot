#!/usr/bin/env python3
"""合併到 main 之前要不要跑整套測試，照實際改到的檔案決定（主人 2027-01-02：只改文件不用跑，要看情況分）。
用法：python3 tools/release/need_tests.py 基準 [要合併的提交]      最後一行印 full=true（要跑）或 full=false（不用跑）
規則只有一條：改到的檔案「全部」都在 FREE 裡才不用跑；沒列到的一律跑。要加新的免跑項目就改 FREE。
TESTED 環境變數：已經整套測過而且全部通過的提交（空白分開）。之後只多改了 FREE 裡的檔案，而且測的時候已經包含最新的 main，就沿用那次結果。"""
import os, subprocess, sys

FREE = ('docs/', 'workbench/', '.claude/skills/', '更新說明.txt')      # 開頭符合就算；另外所有 .md 都算文件


def git(*a): return subprocess.run(('git',) + a, capture_output=True, text=True)


def free(path): return path.endswith('.md') or path.startswith(FREE)


def changed(a, b):
    r = git('diff', '--name-only', '--no-renames', '-z', a, b)
    if r.returncode: sys.exit('比對不出改了哪些檔案：' + r.stderr)
    return [p for p in r.stdout.split('\0') if p]


def decide(base, head, tested=()):
    start = git('merge-base', base, head).stdout.strip()
    if not start: return True, '找不到共同的起點，保險起見跑整套'
    files = changed(start, head); hard = [p for p in files if not free(p)]
    if not files: return True, '沒有改到檔案？保險起見跑整套'
    if not hard: return False, f'{len(files)} 個檔案都是文件或工作台，不用跑'
    for sha in tested:
        if git('merge-base', '--is-ancestor', base, sha).returncode or git('merge-base', '--is-ancestor', sha, head).returncode: continue
        if all(free(p) for p in changed(sha, head)): return False, f'{sha[:7]} 已經整套通過，之後只改了文件，沿用那次結果'
    return True, f'改到 {len(hard)} 個要測的檔案，例如 {hard[0]}'


if __name__ == '__main__':
    full, why = decide(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'HEAD', os.environ.get('TESTED', '').split())
    print(why); print('full=' + str(full).lower())
