#!/usr/bin/env python3
"""把戰場檢查分成幾份，每份花的時間差不多：python3 split_cases.py 清單 時間表 第幾份/共幾份（1 起算）
時間表是 case_times.txt（名稱 秒數），沒記到的算 30 秒；每一場一定剛好落在其中一份。久的排前面，最後才不會只剩一場在跑。"""
import sys
cases = sorted(set(l.rstrip('\n') for l in open(sys.argv[1], encoding='utf-8') if l.strip()))
try: cost = {k: int(v) for k, v in (l.split() for l in open(sys.argv[2], encoding='utf-8') if l.strip())}
except FileNotFoundError: cost = {}
k, n = map(int, sys.argv[3].split('/')); load = [0] * n; part = [[] for _ in range(n)]
for c in sorted(cases, key=lambda c: (-cost.get(c.split()[0], 30), c)):
    i = load.index(min(load)); load[i] += cost.get(c.split()[0], 30); part[i].append(c)
print('\n'.join(part[k - 1]))
