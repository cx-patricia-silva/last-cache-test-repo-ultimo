# Testes Adversariais — Tentativas de Quebrar o Cache do LAST

Três cenários priorizados, prontos para reproduzir. Cada um foi validado
localmente (as SHAs/trees abaixo foram confirmadas neste repositório).

---

## 1. Fingerprint de repositório partilhado entre tenants (crítico — API-018)

**Hipótese a testar:** se dois projetos/tenants diferentes ligarem ao
**mesmo histórico git** (ex.: fork do repositório, ou o mesmo repo ligado
duas vezes com credenciais diferentes), o cache de um pode "vazar" para o
outro, porque os commit SHAs são idênticos.

**Como reproduzir:**
1. Usa a pasta `tenant-b-fork/` incluída neste pacote — nasceu como uma
   cópia byte-a-byte do histórico git de `last-cache-test-repo/`.
   **Nota (atualização):** desde que adicionámos código vulnerável
   dedicado (app Flask) a cada um separadamente, as pontas (`HEAD`) das
   duas `main` já não são idênticas — cada uma recebeu um commit próprio
   a seguir ao ancestral comum `7346bc1`. Para um teste de fingerprint
   **estrito** (histórico 100% idêntico), faz checkout do commit
   `7346bc1` em ambos os repositórios antes de ligares ao CxOne:
   `git checkout 7346bc1 -- .` ou cria uma branch nova a partir dele em
   cada repo. Para um teste mais realista de "dois projetos com histórico
   *parcialmente* partilhado" (cenário também válido e talvez mais comum
   na prática), podes simplesmente usar as `main` atuais tal como estão.
2. Liga `last-cache-test-repo/` como **Projeto A / Tenant A** no CxOne e
   corre um scan na `main`.
3. Liga `tenant-b-fork/` como **Projeto B / Tenant B** (tenant/organização
   diferente, se possível) e corre um scan na `main`.
4. **O que verificar:**
   - O scan do Projeto B faz full scan (correto, cache isolado) ou
     aparenta reutilizar/adotar o cache do Projeto A (bug de isolamento)?
   - O `repository_fingerprint` no manifest v2 é calculado a partir de quê?
     Se for só a partir do commit SHA/histórico (e não incluir tenant_id/
     project_id/remote URL), este é o vetor de vazamento.
5. **Variante mais agressiva:** liga os dois como projetos diferentes
   **dentro do mesmo tenant**, mas com nomes de repositório diferentes no
   Git provider — testa se o fingerprint usa o nome do repo ou o conteúdo.

**Porque interessa:** isto é exatamente o gap que identificámos como
caso de teste API-018 no plano de testes — cache entre tenants que
partilham o mesmo URL/histórico de repositório.

---

## 2. Cherry-pick com mesmo conteúdo, commit SHA diferente

**Hipótese a testar:** a validação de ancestralidade/compatibilidade
compara commit SHAs (correto) — mas se em algum ponto do pipeline houver
comparação por conteúdo/tree hash em vez de commit SHA, isto pode ser
explorado para forçar adoção de cache indevida (ou o oposto: rejeitar
cache que devia ser válido).

**Já preparado no repo:** branch `attack/cherry-pick-same-content`.

**Nota:** os SHAs abaixo foram recalculados depois de reescrevermos o
histórico para remover padrões de secret detetáveis pelo GitHub push
protection — os commits e a relação entre eles mantêm-se, só os hashes
mudaram. Se quiseres confirmar tu mesmo, usa:
`git log --all --format='%H %s' | grep "advance past fork point"`

- Commit `commit_C` na `main`: `395f58be0859a7e02e364e473fa3a7975e72c9a7`
  → tree: `f489205d7c639cc3edeab8b737dfa5dd03874f38`
- Commit cherry-picked na branch de ataque: `1b8bee5b3344a15d17a326ef88017c0e22f37db4`
  → tree: `f489205d7c639cc3edeab8b737dfa5dd03874f38` (**tree idêntica**)

Ou seja: o mesmo código exato existe sob dois commit SHAs diferentes, em
duas branches diferentes, sem relação de ancestralidade direta entre elas
(um é cherry-pick do outro, não descende dele no grafo).

**Como reproduzir:**
1. Escaneia `main` (contém o commit original).
2. Escaneia `attack/cherry-pick-same-content` (contém a cópia cherry-picked).
3. **O que verificar:**
   - A branch de ataque devia fazer **full scan** (não é ancestral real da
     main, apesar do conteúdo ser byte-a-byte igual) — confirma que o
     `cache_decision` é `full` com reason `primary_not_ancestor`, e não
     uma adoção indevida só porque o conteúdo "bate certo".
   - Se, pelo contrário, o sistema decidir adotar o cache da main (porque
     encontrou o mesmo tree hash nalgum índice de conteúdo), isso é um bug:
     a decisão está a ignorar a árvore de commits real do Git.

---

## 3. Force-push / rebase a meio de um scan em curso (race condition)

**Hipótese a testar:** o plano de testes já cobre rebase/force-push
*antes* de um novo scan (API-012), mas não cobre o caso em que a
reescrita de histórico acontece **durante** um scan já em execução — a
janela exata onde a serialização (lease/single-flight) e a invalidação de
cache podem entrar em conflito.

**Já preparado no repo:** `attack-scripts/race_force_push.sh`, usando a
branch `feature/rebase-me`.

**Como reproduzir:**
1. Corre primeiro um scan normal em `feature/rebase-me` para ela ganhar
   cache próprio.
2. Edita o script `attack-scripts/race_force_push.sh` e preenche o bloco
   de disparo de scan com o teu comando/endpoint real da API CxOne
   (está marcado com um comentário `# Exemplo de placeholder`).
3. Corre: `./attack-scripts/race_force_push.sh 3` (ajusta os segundos
   consoante a duração típica da fase de "ancestry validation" do teu
   ambiente — podes precisar de tentar vários valores para acertar na
   janela certa).
4. **O que verificar:**
   - O scan que estava em curso termina com sucesso, falha de forma
     controlada, ou fica pendurado (timeout/lock preso)?
   - O `cache_decision` publicado reflete o baseline **antigo** (o que o
     scan estava a validar quando arrancou) ou o **novo** (pós-rewrite)?
     Nenhum dos dois é necessariamente "errado", mas tem de ser
     **consistente e não corromper o snapshot seguinte**.
   - Depois deste teste, um scan normal a seguir na mesma branch consegue
     arrancar sem problemas, ou fica preso à espera de um lease que nunca
     foi libertado?

---

## Resumo rápido

| # | Cenário | Branch/pasta pronta | Liga a caso de teste existente |
| - | --- | --- | --- |
| 1 | Fingerprint partilhado entre tenants | `tenant-b-fork/` | API-018 (gap de segurança já identificado) |
| 2 | Cherry-pick, mesmo conteúdo, SHA diferente | `attack/cherry-pick-same-content` | API-002 / API-005 (ancestralidade) |
| 3 | Force-push a meio de scan | `attack-scripts/race_force_push.sh` + `feature/rebase-me` | API-006 (concorrência) + API-012 (rebase) |
