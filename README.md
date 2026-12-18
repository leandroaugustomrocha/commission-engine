# Sales Commission Engine

**English** | [Português](README.pt-BR.md)

Sales Commission Engine — a native Salesforce commission engine built with Apex Enterprise Patterns (fflib).

[![CI](https://github.com/leandroaugustomrocha/commission-engine/actions/workflows/ci.yml/badge.svg)](https://github.com/leandroaugustomrocha/commission-engine/actions/workflows/ci.yml)
![Apex](https://img.shields.io/badge/Apex-API%2068.0-00A1E0?logo=salesforce&logoColor=white)
![LWC](https://img.shields.io/badge/LWC-Jest-00A1E0?logo=salesforce&logoColor=white)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

## Screenshots

| Commission simulator                               | Payout batch                                  |
| -------------------------------------------------- | --------------------------------------------- |
| ![Commission simulator](docs/images/simulador.png) | ![Payout batch](docs/images/payout-batch.png) |

![Demo](docs/images/demo.gif)

## What it does

- **Automatic calculation by bands:** when an opportunity is won, the seller's active plan and the matching amount band set the commission.
- **Append-only reversals:** when a won opportunity is reopened, its commissions are reversed with negative entries; nothing is edited or deleted.
- **Simulator:** a seller enters an amount and close date and sees the commission, rate and band, without saving anything.
- **Period close and payout:** a payout batch gathers the period's entries and moves through Draft → Pending Approval → Approved → Paid.
- **ERP export:** a paid batch is sent to an external ERP over REST in the background, and every call is logged.

## Architecture

The code follows _Salesforce Platform Enterprise Architecture_ (Andrew Fawcett) on the vendored `fflib-apex-common` and `fflib-apex-mocks`. Triggers have one line and delegate to their Domain; types are registered in `Application.cls`.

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
    UOW --> DB[(Salesforce DB)]
    PS -- export --> Q[PayoutExportJob<br/>Queueable]
    Q --> EC[ErpPayoutClientImpl]
    EC --> NC[Named Credential<br/>ERP_API]
    NC --> ERP[(External ERP)]
    Q --> UOW
```

| Layer            | Responsibility                                                   | Classes                                                                                                                                                                |
| ---------------- | ---------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Selector**     | All SOQL                                                         | `OpportunitiesSelector`, `PlanAssignmentsSelector`, `CommissionRulesSelector`, `CommissionsSelector`, `PayoutBatchesSelector`                                          |
| **Domain**       | Validation and trigger logic over a list of records; no SOQL/DML | `Opportunities`, `CommissionRules`, `PlanAssignments`, `Commissions`, `PayoutBatches`; pure logic in `CommissionCalculator`, `CommissionLedger`, `PayoutExportPayload` |
| **Service**      | Use cases and the transaction boundary                           | `CommissionsService` / `CommissionsServiceImpl`, `PayoutService` / `PayoutServiceImpl`; ERP gateway `IErpPayoutClient` / `ErpPayoutClientImpl`                         |
| **Unit of Work** | All DML, one `commitWork()` per transaction                      | `fflib_SObjectUnitOfWork`, built by `Application.UnitOfWork`                                                                                                           |
| Entry points     | Thin: delegate to the Service                                    | Triggers, `CommissionSimulatorController`, `PayoutBatchController`, `PayoutExportJob`; LWCs `commissionSimulator` and `payoutBatchActions`                             |

## Data model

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

The six custom objects are `Commission_Plan__c`, `Commission_Rule__c`, `Plan_Assignment__c`, `Commission__c`, `Payout_Batch__c` and `Integration_Log__c`. Lookups out of financial records use Restrict, so nothing is deleted in cascade.

## Key decisions

- [ADR 0001 — Vendor fflib-apex-common and fflib-apex-mocks](docs/adr/0001-vendor-fflib.md): the libraries are copied into `libs/` with the source commit recorded, so clone and CI need no extra steps.
- [ADR 0003 — Commissions as an append-only ledger](docs/adr/0003-append-only-commission-ledger.md): commissions are never edited or deleted; undoing one is a negative reversal entry.

## Testing

Three levels of Apex tests, plus Jest:

1. **Service:** ApexMocks only. Selectors, Unit of Work and the ERP client are mocked; no SOQL, DML or callout.
2. **Domain:** no DML, through `fflib_SObjectDomain.Test.Database`, with 200 records per scenario.
3. **Integration:** the minimum with real DML: selectors, the end-to-end payout flow and the ERP export with `HttpCalloutMock`.
4. **LWC:** Jest with `@salesforce/sfdx-lwc-jest`, covering success, error and empty states.

Current numbers: <!-- atualizar --> Apex tests passing and 94% org-wide coverage in the last `RunLocalTests` (includes the vendored fflib tests); 21 Jest tests.

## Run it yourself

Requires the Salesforce CLI and a Dev Hub.

```bash
sf org login web --set-default-dev-hub --alias devhub
sf org create scratch --definition-file config/project-scratch-def.json --alias commission --set-default --duration-days 7
sf project deploy start
sf org assign permset --name Commission_Engine_Admin
sf apex run --file scripts/apex/seed-demo.apex
sf org open
```

`seed-demo.apex` creates an active plan with two bands, assigns it to you and creates an open opportunity for you to win from the UI.

## Project structure

```text
force-app/main/default/   Project metadata: objects, Apex, LWC, permission sets, app
libs/                     Vendored fflib-apex-common and fflib-apex-mocks (BSD licenses)
specs/                    One spec per feature branch
docs/adr/                 Architecture decision records
docs/images/              Screenshots
.claude/skills/           Claude Code skill with the project's fflib conventions
scripts/apex/             Demo seed and one-off scripts
```

## Development process

The project is built with spec-driven development using Claude Code:

- Each feature starts as a short spec in [`specs/`](specs/) (goal, files, checkpoint) and is implemented on its own branch and pull request.
- A Claude Code skill in `.claude/skills/` holds the architecture rules (fflib layers, metadata rules, test strategy), so every change follows the same conventions.
- Code audits are kept in `docs/reviews/`.

## Roadmap / backlog

- Adjust the commission when the amount of an already won opportunity changes.
- Prevent overlapping bands in a plan.
- Automatic retry of failed ERP exports.
- Batch Apex for large payout periods.

## License

The project code is under the [MIT License](LICENSE). The libraries in `libs/` keep their original fflib BSD licenses.

## Author

**Leandro Rocha** — [LinkedIn](LINKEDIN_URL) · [Trailhead](TRAILHEAD_URL)
