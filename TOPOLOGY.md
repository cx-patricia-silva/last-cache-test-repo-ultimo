# Mapeamento de Topologia — Mecanismo de Cache LAST

Este repositório foi construído para reproduzir as topologias git descritas
no Test Plan (secção "5. Data Set"). Todas as branches e commits são
editáveis — usa isto como ponto de partida e força os cenários que quiseres.

## Grafo de commits

```
* cc0b69d (staging)              staging: branched from dev, main ainda nunca escaneada
* 5f02d5b (dev)                  dev: primeira branch escaneada (antes da main) - API-013
| * 50bf0bd (feature/rebase-me)  cache-owning commit (faz rebase/force-push nesta branch) - API-012
|/
* 2349e86 (main)                 commit_C: main avança para além do fork point - API-005
| * 94cd0a0 (feature/clean-fork) commit_B: pequeno delta sobre o baseline commit_A - API-002/003/004
|/
* 10f8da2                        commit_A: baseline / seed do cache (1º scan da main)
* 261ea24                        commit inicial do projeto
```

## Cobertura de linguagens não suportadas pelo SAST (F#, Solidity, R, Elixir)

Todas as branches deste repositório (`main`, `feature/clean-fork`, `dev`,
`staging`, `feature/rebase-me`, `attack/cherry-pick-same-content`) têm
agora, além do seu conteúdo original, uma pasta `unsupported-langs/` com
vulnerabilidades reais em F#, Solidity, R e Elixir — linguagens
confirmadas como não cobertas pelo SAST tradicional e, por isso, alvo do
motor **LAST**. Cada uma foi adicionada como um **commit novo em cima da
ponta** de cada branch, sem alterar nenhum commit já existente — por
isso, todas as propriedades e relações de ancestralidade descritas nas
secções abaixo (fork points, ancestralidade válida/inválida, mesma
tree/SHA diferente no cherry-pick, `dev` ancestral de `staging`, etc.)
continuam válidas e foram revalidadas depois desta alteração.

A única exceção deliberada é a `feature/unsupported-stack`: mantém-se
**sem nenhum ficheiro Python**, porque o objetivo dela é simular
divergência total de stack (main = Python/SAST vs. branch = só
LAST-only), e não teria sentido "diluir" isso com código comum.

## Como usar cada branch

| Branch | Caso(s) de teste | O que fazer |
| --- | --- | --- |
| `main` | API-001, API-008 | Escaneia primeiro para criar o cache "primary" (baseline = commit_A ou avançado até commit_C). |
| `feature/clean-fork` | **API-002** (adoção válida), **API-003** (consistência), **API-004** (ownership) | Faz checkout desta branch **antes** de avançares a `main` para `commit_C` — o baseline (`commit_A`) é ancestral do HEAD desta branch, logo a ancestralidade é válida e deve haver adoção do cache da main. Depois de escanear esta branch uma vez, escaneia novamente para validar que reutiliza o **próprio** cache e não volta a adotar o da main. |
| `main` (após avançar para `commit_C`) + `feature/clean-fork` | **API-005** (fallback para full scan) | Com a main já em `commit_C`, escaneia `feature/clean-fork` — `commit_C` NÃO é ancestral do HEAD da feature, logo deve cair em full scan com reason `primary_not_ancestor`. Confirmado localmente: `git merge-base --is-ancestor commit_C feature/clean-fork` falha, como esperado. |
| `feature/rebase-me` | **API-012** | Escaneia esta branch normalmente primeiro (cache próprio criado). Depois corre: <br>`git checkout feature/rebase-me`<br>`git reset --hard HEAD~1 && git commit --allow-empty -m "rewritten history"`<br>`git push --force` (se tiveres remoto)<br>Isto invalida o baseline anterior — a próxima scan deve detetar que o baseline deixou de ser ancestral do HEAD e cair em full scan. |
| `dev` → `staging` | **API-013** | **Não escaneies a `main` primeiro.** Escaneia `dev`, depois `staging` (que deriva de `dev`). Deve adotar o cache da `dev` (branch mais recentemente escaneada), já que a `main` ainda não tem cache. |
| Repo separado: `single-branch-project/` | **API-017** | Repositório à parte com uma única branch (`main`) e dois commits. Usa para confirmar que projetos de branch única continuam a comportar-se como antes. |
| `feature/unsupported-stack` | Edge case "tech stack divergence" (PRD §13 / Requirements Analysis edge case 6) | Ramifica do mesmo baseline (`commit_A`) mas troca toda a stack Python por **F#, Solidity, R e Elixir** — linguagens confirmadas como não cobertas pelo SAST tradicional (e por isso alvo do motor **LAST**). Todos os ficheiros em `unsupported-langs/` têm vulnerabilidades reais (SQLi, command injection, credenciais hardcoded, deserialização insegura, reentrancy em Solidity, XXE, path traversal). Serve para validar: (a) deteção real pelo LAST nestas linguagens; (b) se o motor tenta "herdar às cegas" o cache/stack Python da main (coberta por SAST) para uma branch sem nenhum ficheiro Python; (c) que o `cache_decision` e o `manifest v2` continuam corretos entre motores diferentes (SAST vs LAST) dentro do mesmo projeto. **Nota:** COBOL, Fortran e Assembly foram removidos desta branch — o COBOL confirmou-se coberto pelo SAST, e não há confirmação sobre Fortran/ASM, por isso ficamos apenas com a lista confirmada. |

## Cenários que tens de simular manualmente (não são só git)

Estes não dependem da topologia do repositório em si, mas da forma como
configuras o projeto/scan no CxOne — usa este repo como base:

- **API-006 (scans concorrentes):** dispara duas scans em simultâneo na
  mesma branch nova (ex.: `feature/clean-fork` antes de ter cache próprio).
- **API-007 / API-008 (feature flag):** corre o mesmo conjunto de branches
  com `LAST_ENGINE_NEW_CACHE=off` e depois `=on`.
- **API-009 / API-016 (incompatibilidade):** aponta o mesmo projeto para um
  repositório diferente (ou muda o "engine version"/namespace) depois de já
  ter cache, para forçar `repository_mismatch` / `namespace_mismatch`.
- **API-010 (histórico incompleto):** faz um clone raso da feature branch,
  por exemplo:
  `git clone --depth=1 --branch feature/clean-fork <repo> shallow-checkout`
  Isto trunca o histórico e o Repostore deve devolver `indeterminate`.
- **API-011 (sentinel "unknown"):** dispara um scan sem branch associada
  (upload direto de código, sem contexto git).
- **API-015 (manifest v1):** simula/injeta um snapshot antigo (v1) na S3
  para a `main` antes de escanear uma branch nova.
- **API-018 (isolamento tenant/projeto):** liga este mesmo repositório a
  dois tenants ou dois projetos diferentes e confirma que não há
  reaproveitamento de cache entre eles.

## Notas

- Todos os commits/branches podem ser livremente alterados — este é só o
  ponto de partida. Podes adicionar mais linguagens, ficheiros maiores, etc.,
  para cobrir o "language and size spread" mencionado no plano de testes
  (API-003).
- Os ficheiros `.py` incluídos têm padrões propositadamente "encontráveis"
  (SQL injection, secret hardcoded, command injection) só para que haja
  findings reais a comparar entre scans — não é código de produção.
