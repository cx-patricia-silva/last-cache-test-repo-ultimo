# feature/unsupported-stack

Branch de teste: introduz uma stack de linguagens tipicamente NÃO suportadas
pelo motor LAST/SAST (COBOL, Fortran, Assembly x86), a partir do mesmo
baseline (commit_A) usado pelas outras branches.

Objetivo: validar o edge case "drastically divergent branches (different
tech stacks)" (PRD secção 13 / Requirements Analysis edge case 6) e
confirmar o comportamento do cache quando:
- a branch não produz findings (linguagens não suportadas => 0 resultados);
- o motor tenta (ou não) reutilizar às cegas o cache/stack da main, que é
  Python, para uma branch que já não tem nenhum ficheiro Python.
