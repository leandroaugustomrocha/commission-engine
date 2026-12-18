# Spec 011 — Vitrine: README e CI

Branch: `docs/011-showcase` (criar a partir da `main` atualizada)

Usando a skill fflib-enterprise-salesforce, prepare o repositório para recrutadores e revisores técnicos.

## 1. README.md (em inglês) + README.pt-BR.md (em português)

Mesmo conteúdo nos dois, com link de um para o outro no topo. Seções, nesta ordem:

1. **Título e uma frase:** "Sales Commission Engine — a native Salesforce commission engine built with Apex Enterprise Patterns (fflib)".
2. **Badges:** status do workflow de CI (GitHub Actions), Apex, LWC, licença.
3. **Screenshots:** `docs/images/simulador.png`, `docs/images/payout-batch.png` e o GIF `docs/images/demo.gif` (os arquivos serão adicionados manualmente; usar estes caminhos).
4. **What it does:** 5 bullets curtos (cálculo automático por faixas, estorno append-only, simulador, fechamento e pagamento por período, exportação para ERP).
5. **Architecture:**
   - diagrama Mermaid (`flowchart`) do fluxo: Trigger → Domain → Service → Selectors / Calculator → Unit of Work, e o caminho de exportação (Service → Queueable → ERP client → Named Credential);
   - tabela das camadas (Selector, Domain, Service, Unit of Work) com as classes reais do projeto.
6. **Data model:** diagrama Mermaid (`erDiagram`) dos 6 objetos e seus relacionamentos (master-detail × lookup).
7. **Key decisions:** lista com link para cada ADR em `docs/adr/` (resumo de uma linha cada).
8. **Testing:** estratégia em 3 níveis (ApexMocks para Service, Domain sem DML, integração mínima com DML) + Jest; números atuais de testes e cobertura (deixar placeholder `<!-- atualizar -->` para o total de testes).
9. **Run it yourself:** comandos para criar scratch org, deploy, atribuir permission set e rodar `scripts/apex/seed-demo.apex`.
10. **Project structure:** árvore curta das pastas principais (`force-app`, `libs`, `specs`, `docs`, `.claude/skills`).
11. **Development process:** spec-driven development com Claude Code (pasta `specs/`, skill em `.claude/skills/`, auditorias em `docs/reviews/`).
12. **Roadmap / backlog:** ajuste de valor com oportunidade ganha, faixas sem sobreposição, retentativa automática no ERP, Batch Apex para volumes grandes.
13. **Author:** Leandro Rocha, links para LinkedIn e Trailhead (deixar placeholders `<LINKEDIN_URL>`).

Não inventar números nem funcionalidades que não existem no código.

## 2. GitHub Actions: `.github/workflows/ci.yml`

- Dispara em `pull_request` para `main` e em `push` na `main`.
- **Job `lwc`:** checkout, Node LTS, `npm ci`, `npm run lint`, `npm run test:unit -- --coverage`.
- **Job `apex`** (depende de `lwc`):
  - instala o Salesforce CLI (`npm install --global @salesforce/cli`);
  - autentica no Dev Hub com o secret `SFDX_AUTH_URL_DEVHUB` (`sf org login sfdx-url --sfdx-url-stdin --set-default-dev-hub`);
  - cria scratch org de 1 dia, `sf project deploy start --source-dir libs/apex-mocks --source-dir libs/apex-common --source-dir force-app`;
  - `sf apex run test --test-level RunLocalTests --code-coverage --result-format human --wait 20`;
  - apaga a scratch org no final (`if: always()`).
- Nenhuma credencial escrita no arquivo.

## 3. LICENSE

- MIT para o código do projeto. Mencionar no README que `libs/` mantém as licenças BSD originais do fflib.

Mostre a lista de arquivos antes de criar.
