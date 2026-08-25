# feature/unsupported-stack

Branch de teste: introduz uma stack de linguagens CONFIRMADAS como não
cobertas pelo motor SAST tradicional (F#, Solidity, R, Elixir), a partir
do mesmo baseline (commit_A) usado pelas outras branches deste repo.

Todos os ficheiros em `unsupported-langs/` têm vulnerabilidades
intencionais (SQLi, command injection, credenciais hardcoded,
deserialização insegura, reentrancy, XXE, path traversal, etc.) para
servirem de alvo real de deteção pelo motor LAST.

Objetivo: validar o edge case "drastically divergent branches (different
tech stacks)" (PRD secção 13 / Requirements Analysis edge case 6) e
confirmar o comportamento do cache quando:
- a branch produz findings via LAST (não SAST) - stack completamente
  diferente da main (que é Python, coberta pelo SAST);
- o motor tenta (ou não) reutilizar às cegas o cache/stack da main para
  uma branch que já não tem nenhum ficheiro Python.
