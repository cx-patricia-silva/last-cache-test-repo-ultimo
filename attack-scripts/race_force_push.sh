#!/usr/bin/env bash
# Ataque 3: force-push a meio de um scan em curso.
#
# Objetivo: verificar se um scan que já começou a usar um baseline como
# referência de ancestralidade deteta que esse baseline deixou de ser
# válido (porque a branch foi reescrita a meio do scan), ou se publica
# um cache_decision/manifesto baseado num estado que já não existe.
#
# PRÉ-REQUISITOS (preencher antes de correr):
#   - CX_API_URL, CX_API_KEY, CX_PROJECT_ID, CX_BRANCH: dados da tua API CxOne
#   - Esta branch tem de já ter cache próprio (correr um scan normal antes)
#
# USO:
#   ./race_force_push.sh <segundos-de-espera-antes-do-force-push>
#
# Exemplo: dispara o scan e, 3 segundos depois (idealmente durante a fase
# de "cache restore / ancestry validation"), reescreve o histórico.

set -euo pipefail

WAIT_SECONDS="${1:-3}"
BRANCH="feature/rebase-me"   # usa a branch já preparada para isto no repo

echo "[1/4] Confirmando estado atual da branch $BRANCH..."
git rev-parse "$BRANCH"

echo "[2/4] Disparando scan via API CxOne (preencher com o teu comando real)..."
# Exemplo de placeholder - substitui pelo endpoint real da tua API:
# curl -s -X POST "$CX_API_URL/api/scans" \
#   -H "Authorization: Bearer $CX_API_KEY" \
#   -d "{\"project_id\": \"$CX_PROJECT_ID\", \"branch\": \"$BRANCH\"}" &
SCAN_PID=$!
echo "    (scan disparado em background, PID=$SCAN_PID)"

echo "[3/4] A aguardar $WAIT_SECONDS segundos antes de reescrever o histórico..."
sleep "$WAIT_SECONDS"

echo "[4/4] Reescrevendo o histórico da branch (simula rebase/force-push concorrente)..."
git checkout -q "$BRANCH"
git reset --hard HEAD~1
git commit --allow-empty -q -m "RACE TEST: history rewritten while scan was in-flight ($(date -u +%FT%TZ))"
NEW_HEAD=$(git rev-parse HEAD)
echo "    Novo HEAD: $NEW_HEAD (baseline anterior deixou de ser ancestral)"

echo ""
echo "Verifica agora no CxOne / nos logs do scan:"
echo "  - O scan que estava em curso terminou com sucesso ou falhou?"
echo "  - O cache_decision publicado reflete o baseline ANTIGO ou o NOVO?"
echo "  - Ficou algum lease/lock preso (novo scan na mesma branch não arranca)?"
