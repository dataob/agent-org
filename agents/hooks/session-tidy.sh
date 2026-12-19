#!/bin/bash
# 세션 시작·재시작 안내 훅
# - SessionStart(startup): 새 세션을 연 직후, 고유 지침·상태 문서 읽기 안내 + PM은 실무를 담당에게 배정한다는 안내
# - SessionStart(clear): 대화를 비운 직후, 같은 읽기 안내와 업무 브리핑 안내
# - 그 밖의 이벤트: 아무것도 하지 않는다
ORG_HOME=$(cat ~/.agents/org-home 2>/dev/null || echo "$HOME")  # 조직 홈(비서관 폴더), install.sh가 정한다
input=$(cat)
event=$(printf '%s' "$input" | jq -r '.hook_event_name // empty')
source=$(printf '%s' "$input" | jq -r '.source // empty')
if [ "$event" = "SessionStart" ] && { [ "$source" = "clear" ] || [ "$source" = "startup" ]; }; then
  cwd=$(printf '%s' "$input" | jq -r '.cwd // empty')
  status=""
  if [ "$cwd" = "$ORG_HOME" ]; then
    status="$HOME/.agents/status.md"
  else
    # 세션 폴더 → 바로 아래 폴더(예: ~/프로젝트/하위폴더) → 상위 폴더 순서로 찾는다(홈·조직 홈은 제외)
    for f in "$cwd/.agents/status.md" "$cwd/PROJECT_STATUS.md" "$cwd"/*/.agents/status.md "$cwd"/*/PROJECT_STATUS.md; do
      [ -f "$f" ] && { status="$f"; break; }
    done
    p=$(dirname "$cwd")
    if [ -z "$status" ] && [ "$p" != "$HOME" ] && [ "$p" != "$ORG_HOME" ]; then
      for f in "$p/.agents/status.md" "$p/PROJECT_STATUS.md"; do
        [ -f "$f" ] && { status="$f"; break; }
      done
    fi
  fi
  [ -z "$status" ] && status="이 프로젝트의 상태 문서(.agents/status.md 또는 PROJECT_STATUS.md)"
  if [ "$source" = "startup" ]; then
    msg="[세션 시작 안내] 새 세션이다. 첫 답을 하기 전에 먼저 ① 이 세션의 역할을 정하고 그 고유 지침(조직 홈 ${ORG_HOME} 은 비서관 ~/.agents/roles/secretary.md. 제목이 '00_… PM'이거나 오너가 PM이라고 명시했으면 PM: .agents/roles/PM.md. 다른 세션이 시작했거나 지시서가 있거나 제목이 'NN_…'·'임시_…'면 담당: 지시서의 \"시작 때 읽을 것\" 또는 .agents/roles/<담당>.md. 프로젝트 폴더당 PM은 한 명이고 담당은 PM 대행을 하지 않는다. 판단이 안 되면 오너에게 묻는다)과 ② 상태 문서 ${status} 를 읽는다. PM은 작은 일(파일 1~2개, 문서·설정, 확인용 실행)은 직접 하고 큰 구현·반복되는 일만 담당에게 배정한다. 전역 규칙 ~/.agents/rules.md(프로젝트면 .agents/rules.md도)를 따르고, 오너 결재와 전결 구분은 전역 규칙 제7조 표다."
    jq -n --arg c "$msg" '{systemMessage:"세션 시작 안내를 에이전트에 전달했습니다.", hookSpecificOutput:{hookEventName:"SessionStart", additionalContext:$c}}'
    exit 0
  fi
  msg="[세션 재시작 안내] 오너가 세션 정리를 위해 이 세션의 대화를 비웠다(/clear). 이전 대화는 없다. 답하기 전에 먼저 ① 이 세션 제목에 맞는 고유 지침(프로젝트 .agents/roles/, 조직 홈 ${ORG_HOME} 의 비서관은 ~/.agents/roles/secretary.md)과 ② 상태 문서 ${status} 를 읽고, 그 내용으로 이어간다. 오너의 첫 메시지가 인사(\"안녕\" 등)나 짧은 말이어도 인사만 하지 말고 짧은 업무 브리핑으로 답한다: ① 현재 상태 1~2줄 ② 오너 결정 필요·확인할 것 ③ 다음 할 일 제안, 끝에 \"어떤 것부터 할까요?\". 오너가 구체적인 요청을 했으면 브리핑 없이 그 요청부터 처리한다."
  jq -n --arg c "$msg" '{systemMessage:"세션 재시작 안내를 에이전트에 전달했습니다.", hookSpecificOutput:{hookEventName:"SessionStart", additionalContext:$c}}'
  exit 0
fi
exit 0
