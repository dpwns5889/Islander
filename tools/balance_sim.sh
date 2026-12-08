#!/bin/sh
## 밸런스 시뮬레이션을 시드 1~N으로 하나씩 돌리고 합격 여부를 낸다 (기획서 9.2)
## 사용: sh tools/balance_sim.sh "<Godot 경로>" <출력 폴더> [시드 수=10]
## 원본은 docs/balance_runs/round_<회차>에 남긴다(엔진 로그는 빼고 봇 출력만 저장)
GODOT="$1"; OUT="$2"; N="${3:-10}"
mkdir -p "$OUT"
pass=0
for s in $(seq 1 "$N"); do
	timeout 1200 "$GODOT" --headless --path . --remote-debug tcp://127.0.0.1:1 --script tests/balance_sim.gd -- "$s" 2>&1 		| grep -vE "^ERROR|^WARNING|^SCRIPT ERROR|^ +at:|^ +\[|GDScript backtrace|Godot Engine|^\s*$" > "$OUT/seed_$s.txt"
	grep "^결과" "$OUT/seed_$s.txt"
	grep -q "^결과.*통과" "$OUT/seed_$s.txt" && pass=$((pass + 1))
done
need=$(( (N * 8 + 9) / 10 ))
echo "통과 $pass/$N (합격 기준 $need판)"
[ "$pass" -ge "$need" ] && echo "합격" || echo "불합격"
