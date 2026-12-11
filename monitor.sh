#!/bin/bash
# chihugame.cn 海外拨测：只看域名可达性（GitHub Actions 海外节点视角）
# up=域名 200  down=其他（超时/5xx/403 都算挂）
#
# 2026-12-11 起：只写 state.txt + 日志，不推微信。
# 原因：海外节点到巴西源站的链路经常抖动，curl 偶发 000（连接超时）并非真宕机
#       （2026-12-11 09:21 一次 000 误报骚扰）。真正可用性以服务器本机
#       fx-alert.sh（二次探测 + 国内视角）为准。
# 若将来要恢复推送，把 PUSH=1 即可；提示词已按现状改好，不再提过时的 Cloudflare 橙云。
PUSH=0
KEY="${SERVERCHAN_KEY}"
UA="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/120 Safari/537.36"

check() { curl -s -o /dev/null -m 25 -w "%{http_code}" -A "$UA" "$1"; }
c_site=$(check "https://chihugame.cn/")

if [ "$c_site" = "200" ]; then now="up"; else now="down"; fi

prev=$(cat state.txt 2>/dev/null || echo "unknown")
echo "$now" > state.txt

echo "$(date -u '+%F %T') UTC prev=$prev now=$now site=$c_site"

# 首次运行 / 状态没变：不推送
[ "$prev" = "unknown" ] && exit 0
[ "$prev" = "$now" ] && exit 0

# 海外视角只记录，不骚扰微信（down 与恢复都不推，避免只收到孤立的「已恢复」）
if [ "$PUSH" != "1" ]; then
  echo "状态变化已记录（海外视角仅供参考），不推微信"
  exit 0
fi

if [ "$now" = "down" ]; then
  title="🔴 海外拨测：网站打不开（可能是链路抖动）"
  desp="状态码 $c_site

**说明**：这是 GitHub 海外节点的拨测结果，000 多为海外到源站的链路抖动，不代表国内真打不开。
**操作**：先自己打开 https://chihugame.cn/ 确认；国内正常就忽略这条。
本站已不使用 Cloudflare 代理，不要去点橙云。$(date -u '+%F %T') UTC"
else
  title="🟢 海外拨测：网站已恢复"
  desp="状态码 $c_site，域名可访问。$(date -u '+%F %T') UTC"
fi

curl -s -m 15 "https://sctapi.ftqq.com/${KEY}.send" \
  --data-urlencode "title=${title}" \
  --data-urlencode "desp=${desp}" >/dev/null
echo "pushed: $title"
