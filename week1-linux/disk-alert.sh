#!/usr/bin/env bash
# disk-alert.sh — 检查各挂载点使用率，超过阈值就告警
# 用法: ./disk-alert.sh [阈值百分比，默认80]
set -euo pipefail

THRESHOLD="${1:-80}"
alert=0

while read -r filesystem size used avail capacity mount; do
  [ -d "$mount" ] || continue  # 跳过 /etc/hosts 这类单文件挂载，避免误报
  pct="${capacity%\%}"
  if [ "$pct" -ge "$THRESHOLD" ]; then
    echo "[ALERT] $mount ($filesystem) 使用率 ${pct}% >= ${THRESHOLD}%  已用 $used / 共 $size"
    alert=1
  else
    echo "[ OK  ] $mount ($filesystem) 使用率 ${pct}%"
  fi
done < <(df -hP | awk 'NR>1 && $2 ~ /^[0-9]/')

# 容易漏掉的第二处：inode 用满也会"写不进文件"
while read -r filesystem inodes iused ifree capacity mount; do
  pct="${capacity%\%}"
  case "$pct" in ''|*[!0-9]*) continue;; esac
  if [ "$pct" -ge "$THRESHOLD" ]; then
    echo "[ALERT] $mount inode 使用率 ${pct}% >= ${THRESHOLD}%"
    alert=1
  fi
done < <(df -iP | awk 'NR>1')

exit "$alert"
