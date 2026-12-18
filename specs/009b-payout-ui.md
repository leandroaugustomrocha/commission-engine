# Spec 009b — Tela do lote de pagamento (LWC + Jest)

Branch: `feat/009b-payout-ui` (criar a partir da `main` atualizada)

Usando a skill fflib-enterprise-salesforce, implemente os botões do lote de pagamento na página do `Payout_Batch__c`.

## 1. Próxima ação (regra no Domain)

- Em `PayoutBatches`, método estático `String nextAction(String status)`:
  - `Draft` → `prepare`
  - `Pending Approval` → `approve`
  - `Approved` → `markPaid`
  - qualquer outro → `null`
- Teste unitário sem DML cobrindo todos os status.

## 2. Service

- DTO `PayoutBatchSummary` (propriedades `@AuraEnabled`): `String status`, `Decimal totalAmount`, `Integer commissionCount`, `String nextAction`.
- `IPayoutService`: novo método `PayoutBatchSummary getSummary(Id batchId)` (usa `PayoutBatchesSelector` e `CommissionsSelector.selectByPayoutBatchIds`; não grava).
- `IPayoutService`: novo método `void runAction(Id batchId, String action)` que chama `prepare`, `approve` ou `markPaid`; ação desconhecida → `PayoutServiceException`.
- Testes SOMENTE ApexMocks.

## 3. Controller fino

- `PayoutBatchController` (with sharing):
  - `@AuraEnabled(cacheable=true) getSummary(Id batchId)`
  - `@AuraEnabled runAction(Id batchId, String action)`
  - Ambos delegam ao `PayoutService`; exceções viram `AuraHandledException` (com `setMessage`).
- Teste com mock de `IPayoutService` via `Application.Service.setMock`.
- Permission Sets: `classAccesses` do `PayoutBatchController` SOMENTE no `Commission_Engine_Admin` (vendedor não fecha pagamento).

## 4. LWC `payoutBatchActions`

- Target `lightning__RecordPage` para `Payout_Batch__c`; recebe `@api recordId`.
- `@wire(getSummary, { batchId: '$recordId' })`.
- Mostra: status, quantidade de comissões e total (moeda de `@salesforce/i18n/currency`).
- Um botão só, conforme `nextAction`:
  - `prepare` → "Preparar lote"
  - `approve` → "Aprovar"
  - `markPaid` → "Marcar como pago"
  - `null` → sem botão; texto "Nenhuma ação disponível".
- Ao clicar: spinner, chama `runAction`, depois `refreshApex` do wire e `notifyRecordUpdateAvailable([{ recordId }])`; toast de sucesso (`ShowToastEvent`).
- Erro: toast de erro com `error.body.message`.
- Elementos com `data-id`: `status`, `count`, `total`, `action`, `spinner`, `no-action`.

## 5. Testes Jest

- Wire mockado com `createApexTestWireAdapter`; `runAction` mockado.
- Cenários:
  - mostra status, quantidade e total vindos do wire;
  - texto do botão correto para `prepare`, `approve` e `markPaid`;
  - sem botão quando `nextAction` é null;
  - clicar chama `runAction` com `{ batchId, action }`;
  - sucesso dispara toast de sucesso;
  - erro dispara toast de erro com a mensagem.

## 6. Página

- A página de registro do `Payout_Batch__c` será montada no Lightning App Builder (manual) e trazida com `sf project retrieve start`.

Mostre a lista de arquivos antes de criar.

## Checkpoint

```powershell
npm run lint
npm run test:unit
sf project deploy start
sf apex run test --test-level RunLocalTests --result-format human --wait 10
```
