#!/usr/bin/env bash
# health-check.sh — 一页看清机器状态：负载 / CPU / 内存 / 磁盘 / 监听端口
# 用法: ./health-check.sh
set -euo pipefail

echo "== 负载 =="
uptime

echo
echo "== CPU 占用最高的 5 个进程 =="
ps aux --sort=-%cpu | head -n 6

echo
echo "== 内存 =="
free -h

echo
echo "== 磁盘 =="
df -hP | awk 'NR==1 || $2 ~ /^[0-9]/'

echo
echo "== 监听端口 =="
if command -v ss >/dev/null 2>&1; then
  ss -tlnp 2>/dev/null | head -n 20 || ss -tln | head -n 20
else
  netstat -tlnp 2>/dev/null | head -n 20 || echo "ss/netstat 都不可用"
fi
