# Spec 009a — Fechamento do período (backend)

Branch: `feat/009a-payout-backend` (criar a partir da `main` atualizada)

Usando a skill fflib-enterprise-salesforce, implemente o fechamento de comissões por período.

## Fluxo de negócio

1. O admin cria um `Payout_Batch__c` com `Period_Start__c` e `Period_End__c` (status `Draft`).
2. **Preparar:** o lote recebe todas as comissões `Calculated`, sem lote, com `Entry_Date__c` dentro do período (comissões e estornos). `Total_Amount__c` = soma dos valores (estornos negativos descontam). Status do lote → `Pending Approval`.
3. **Aprovar:** lote → `Approved`; comissões do lote → `Approved`.
4. **Marcar como pago:** lote → `Paid`; comissões do lote → `Paid`.

## 1. Metadata

- Novo campo `Commission__c.Entry_Date__c` (Date): data contábil do lançamento. Description e inlineHelpText. FLS nos dois Permission Sets (Admin read/edit, Sales read).
- Novo valor `Paid` no picklist `Payout_Batch__c.Status__c` (valores finais: Draft, Pending Approval, Approved, Paid, Exported).

## 2. Data contábil nas comissões

- `CommissionCalculator`: `Entry_Date__c = Opportunity.CloseDate`.
- `CommissionLedger.buildReversals`: receber a data como parâmetro, `buildReversals(Set<Id> opportunityIds, Date entryDate)`, e usar em `Entry_Date__c`. O Service passa `Date.today()`. (Parâmetro em vez de `Date.today()` dentro da classe pura = teste controla a data.)
- Ajustar os testes existentes.
- Script `scripts/apex/backfill-entry-date.apex`: preenche `Entry_Date__c` das comissões antigas com `CreatedDate.date()`.

## 3. Domain PayoutBatches (máquina de estados)

- Interface `IPayoutBatches`, classe `PayoutBatches extends fflib_SObjectDomain`, Constructor, newInstance, registro no Application, trigger de uma linha (after insert, after update).
- `onValidate()`: `Period_Start__c` e `Period_End__c` obrigatórios e `Period_Start__c <= Period_End__c`; status inicial `Draft`.
- `onValidate(Map<Id, SObject>)`: só permite estas transições de status:
  - Draft → Pending Approval
  - Pending Approval → Approved
  - Approved → Paid
  - Paid → Exported
  - qualquer outra mudança de status → `error(...)`.
  - período não pode mudar fora de `Draft`.
- Testes sem DML, 200 registros, com `fflib_SObjectDomain.Test.Database` e `Errors.getAll()`: cada transição válida e pelo menos 3 inválidas (ex.: Draft → Paid, Paid → Draft, Approved → Draft).

## 4. Selectors

- `CommissionsSelector`: novos métodos
  - `List<Commission__c> selectUnbatchedCalculatedByPeriod(Date startDate, Date endDate)` (Status `Calculated`, `Payout_Batch__c` null, `Entry_Date__c` entre as datas, inclusive)
  - `List<Commission__c> selectByPayoutBatchIds(Set<Id> batchIds)`
- `PayoutBatchesSelector` (novo): `selectById(Set<Id> ids)` com Id, Name, Period_Start__c, Period_End__c, Status__c, Total_Amount__c. newInstance, registro no Application.
- Testes de integração.

## 5. PayoutService

- `IPayoutService` com `prepare(Id batchId)`, `approve(Id batchId)`, `markPaid(Id batchId)`.
- Facade `PayoutService` (with sharing) com exceção `PayoutServiceException`; `PayoutServiceImpl` registrado no `Application.Service`.
- `prepare`: lote precisa estar `Draft` (senão exceção com mensagem clara); vincula as comissões do período (`registerDirty`), calcula `Total_Amount__c`, status → `Pending Approval`; `commitWork()` uma vez. Lote sem comissões: pode preparar, com total 0.
- `approve`: lote precisa estar `Pending Approval`; lote e comissões → `Approved`.
- `markPaid`: lote precisa estar `Approved`; lote e comissões → `Paid`.
- Ordem de status validada no Service (mensagem amigável) E no Domain (proteção final).
- `PayoutServiceImplTest` SOMENTE ApexMocks: prepare soma comissões e estornos (ex.: 100 + 50 − 50 = 100); prepare com lote fora de Draft lança exceção e nunca chama `commitWork`; approve e markPaid atualizam lote e comissões (`registerDirty` com `fflib_Match.sObjectWith`).

## 6. Teste de integração

- `PayoutFlowIntegrationTest`: comissões no período e fora dele → prepare → approve → markPaid. Assert: só as do período entram; total correto; todos `Paid`.

## Fora do escopo

- Tela (botões) para preparar, aprovar e pagar: Spec 009b.
- Processamento em lote (Batch Apex) para volumes muito grandes: backlog.

Mostre a lista de arquivos antes de criar.

## Checkpoint

```powershell
sf project deploy start
sf apex run --file scripts/apex/backfill-entry-date.apex
sf apex run test --test-level RunLocalTests --code-coverage --result-format human --wait 10
```
