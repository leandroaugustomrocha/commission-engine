# Sales Commission Engine

[English](README.md) | **Português**

Sales Commission Engine — um motor de comissões nativo do Salesforce, construído com Apex Enterprise Patterns (fflib).

[![CI](https://github.com/leandroaugustomrocha/commission-engine/actions/workflows/ci.yml/badge.svg)](https://github.com/leandroaugustomrocha/commission-engine/actions/workflows/ci.yml)
![Apex](https://img.shields.io/badge/Apex-API%2068.0-00A1E0?logo=salesforce&logoColor=white)
![LWC](https://img.shields.io/badge/LWC-Jest-00A1E0?logo=salesforce&logoColor=white)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

## Telas

| Simulador de comissão                               | Lote de pagamento                                  |
| --------------------------------------------------- | -------------------------------------------------- |
| ![Simulador de comissão](docs/images/simulador.png) | ![Lote de pagamento](docs/images/payout-batch.png) |

![Demonstração](docs/images/demo.gif)

## O que faz

- **Cálculo automático por faixas:** quando uma oportunidade é ganha, o plano ativo do vendedor e a faixa de valor correspondente definem a comissão.
- **Estorno append-only:** quando uma oportunidade ganha é reaberta, as comissões dela são estornadas com lançamentos negativos; nada é editado nem excluído.
- **Simulador:** o vendedor informa valor e data de fechamento e vê comissão, taxa e faixa, sem gravar nada.
- **Fechamento e pagamento por período:** um lote de pagamento reúne os lançamentos do período e passa por Draft → Pending Approval → Approved → Paid.
- **Exportação para ERP:** o lote pago é enviado a um ERP externo via REST em segundo plano, e toda chamada fica registrada.

## Arquitetura

O código segue o _Salesforce Platform Enterprise Architecture_ (Andrew Fawcett), sobre o `fflib-apex-common` e o `fflib-apex-mocks` copiados para o repositório. Triggers têm uma linha e delegam ao Domain; os tipos são registrados no `Application.cls`.

```mermaid
flowchart LR
    T[OpportunitiesTrigger] --> D[Opportunities<br/>Domain]
    D --> S[CommissionsService]
    LWC[commissionSimulator /<br/>payoutBatchActions] --> C[Controllers]
    C --> S
    C --> PS[PayoutService]
    S --> SEL[Selectors]
    S --> CALC[CommissionCalculator /<br/>CommissionLedger]
    PS --> SEL
    S --> UOW[Unit of Work]
    PS --> UOW
    UOW --> DB[(Banco do Salesforce)]
    PS -- export --> Q[PayoutExportJob<br/>Queueable]
    Q --> EC[ErpPayoutClientImpl]
    EC --> NC[Named Credential<br/>ERP_API]
    NC --> ERP[(ERP externo)]
    Q --> UOW
```

| Camada            | Responsabilidade                                                         | Classes                                                                                                                                                                 |
| ----------------- | ------------------------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Selector**      | Toda SOQL                                                                | `OpportunitiesSelector`, `PlanAssignmentsSelector`, `CommissionRulesSelector`, `CommissionsSelector`, `PayoutBatchesSelector`                                           |
| **Domain**        | Validação e lógica de trigger sobre uma lista de registros; sem SOQL/DML | `Opportunities`, `CommissionRules`, `PlanAssignments`, `Commissions`, `PayoutBatches`; lógica pura em `CommissionCalculator`, `CommissionLedger`, `PayoutExportPayload` |
| **Service**       | Casos de uso e fronteira da transação                                    | `CommissionsService` / `CommissionsServiceImpl`, `PayoutService` / `PayoutServiceImpl`; gateway do ERP `IErpPayoutClient` / `ErpPayoutClientImpl`                       |
| **Unit of Work**  | Todo DML, um `commitWork()` por transação                                | `fflib_SObjectUnitOfWork`, criado por `Application.UnitOfWork`                                                                                                          |
| Pontos de entrada | Finos: delegam ao Service                                                | Triggers, `CommissionSimulatorController`, `PayoutBatchController`, `PayoutExportJob`; LWCs `commissionSimulator` e `payoutBatchActions`                                |

## Modelo de dados

```mermaid
erDiagram
    Commission_Plan__c ||--o{ Commission_Rule__c : "master-detail"
    Commission_Plan__c ||--o{ Plan_Assignment__c : "master-detail"
    User ||--o{ Plan_Assignment__c : "Seller (lookup)"
    Opportunity ||--o{ Commission__c : "lookup (Restrict)"
    User ||--o{ Commission__c : "Seller (lookup)"
    Commission_Rule__c ||--o{ Commission__c : "lookup (Restrict)"
    Payout_Batch__c ||--o{ Commission__c : "lookup (Restrict)"
    Commission__c ||--o{ Commission__c : "Reversal Of (lookup)"
    Payout_Batch__c ||--o{ Integration_Log__c : "lookup (Restrict)"
```

Os seis objetos customizados são `Commission_Plan__c`, `Commission_Rule__c`, `Plan_Assignment__c`, `Commission__c`, `Payout_Batch__c` e `Integration_Log__c`. Os lookups que saem de registros financeiros usam Restrict, para nada ser excluído em cascata.

## Decisões principais

- [ADR 0001 — Vendorizar fflib-apex-common e fflib-apex-mocks](docs/adr/0001-vendor-fflib.md): as bibliotecas ficam copiadas em `libs/` com o commit de origem registrado, então clone e CI funcionam sem passos extras.
- [ADR 0003 — Comissões como razão append-only](docs/adr/0003-append-only-commission-ledger.md): comissões nunca são editadas nem excluídas; desfazer uma é um lançamento de estorno negativo.

## Testes

Três níveis de testes Apex, mais Jest:

1. **Service:** só ApexMocks. Selectors, Unit of Work e o cliente do ERP são mockados; sem SOQL, DML nem callout.
2. **Domain:** sem DML, via `fflib_SObjectDomain.Test.Database`, com 200 registros por cenário.
3. **Integração:** o mínimo com DML de verdade: selectors, o fluxo de pagamento de ponta a ponta e a exportação para o ERP com `HttpCalloutMock`.
4. **LWC:** Jest com `@salesforce/sfdx-lwc-jest`, cobrindo sucesso, erro e estado vazio.

Números atuais: <!-- atualizar --> testes Apex passando e 94% de cobertura no org no último `RunLocalTests` (inclui os testes do fflib); 21 testes Jest.

## Como rodar

Precisa do Salesforce CLI e de um Dev Hub.

```bash
sf org login web --set-default-dev-hub --alias devhub
sf org create scratch --definition-file config/project-scratch-def.json --alias commission --set-default --duration-days 7
sf project deploy start
sf org assign permset --name Commission_Engine_Admin
sf apex run --file scripts/apex/seed-demo.apex
sf org open
```

O `seed-demo.apex` cria um plano ativo com duas faixas, atribui o plano a você e cria uma oportunidade aberta para você ganhar pela tela.

## Estrutura do projeto

```text
force-app/main/default/   Metadata do projeto: objetos, Apex, LWC, permission sets, app
libs/                     fflib-apex-common e fflib-apex-mocks copiados (licenças BSD)
specs/                    Uma spec por branch de feature
docs/adr/                 Registros de decisões de arquitetura
docs/images/              Telas
.claude/skills/           Skill do Claude Code com as convenções fflib do projeto
scripts/apex/             Seed da demo e scripts avulsos
```

## Processo de desenvolvimento

O projeto é construído com spec-driven development usando o Claude Code:

- Cada feature começa como uma spec curta em [`specs/`](specs/) (objetivo, arquivos, checkpoint) e é implementada na própria branch e pull request.
- Uma skill do Claude Code em `.claude/skills/` guarda as regras de arquitetura (camadas fflib, regras de metadata, estratégia de testes), para toda mudança seguir as mesmas convenções.
- As auditorias do código ficam em `docs/reviews/`.

## Roadmap / backlog

- Ajustar a comissão quando o valor de uma oportunidade já ganha mudar.
- Impedir faixas sobrepostas num plano.
- Retentativa automática de exportações para o ERP que falharam.
- Batch Apex para períodos de pagamento grandes.

## Licença

O código do projeto está sob a [licença MIT](LICENSE). As bibliotecas em `libs/` mantêm as licenças BSD originais do fflib.

## Autor

**Leandro Rocha** — [LinkedIn](LINKEDIN_URL) · [Trailhead](TRAILHEAD_URL)
