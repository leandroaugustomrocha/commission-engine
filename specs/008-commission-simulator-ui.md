# Spec 008 — Simulador de comissão (LWC + Jest) e app Lightning

Branch: `feat/008-commission-simulator-ui` (criar a partir da `main` atualizada)

Usando a skill fflib-enterprise-salesforce, implemente o simulador de comissão para o vendedor e o app Lightning do projeto.

## 1. Service: simulação (sem gravar nada)

- DTO `CommissionSimulation` (classe pública, propriedades `@AuraEnabled`):
  `Boolean hasCommission`, `Decimal amount`, `Decimal rate`, `Decimal minAmount`, `Decimal maxAmount`, `String message`.
- `ICommissionsService`: novo método `CommissionSimulation simulate(Id sellerId, Decimal amount, Date closeDate)`.
- `CommissionsServiceImpl.simulate`:
  - `amount` null ou <= 0, ou `closeDate` null: lançar `CommissionsService.CommissionsServiceException` com mensagem clara (criar a exception na facade).
  - Montar uma `Opportunity` EM MEMÓRIA (`OwnerId = sellerId`, `Amount`, `CloseDate`), sem DML.
  - Buscar atribuições e regras pelos Selectors existentes e calcular com o `CommissionCalculator` existente (reutilizar, não duplicar lógica).
  - Com comissão: preencher `amount`, `rate` e a faixa (`minAmount`, `maxAmount`) da regra usada. Sem comissão: `hasCommission = false` e `message` explicando (sem plano vigente ou valor fora das faixas).
  - NÃO usar Unit of Work: simulação não grava.
- Facade `CommissionsService.simulate(...)`.
- `CommissionsServiceImplTest` (SOMENTE ApexMocks): valor dentro da faixa; sem atribuição; valor abaixo da primeira faixa; amount inválido lança exceção; verify que nenhum método do UoW foi chamado (UoW mockado e `mocks.verify(uowMock, mocks.never()).commitWork()`).

## 2. Controller fino

- `CommissionSimulatorController` (with sharing):
  `@AuraEnabled public static CommissionSimulation simulate(Decimal amount, Date closeDate)` → `CommissionsService.simulate(UserInfo.getUserId(), amount, closeDate)`.
- Não cacheable (resultado depende de planos que podem mudar).
- Captura `Exception` e relança `AuraHandledException` com a mensagem (usar `setMessage` para o texto aparecer no teste).
- `CommissionSimulatorControllerTest`: mock de `ICommissionsService` via `Application.Service.setMock`; verifica que delega com `UserInfo.getUserId()`; verifica que exceção do Service vira `AuraHandledException`.

## 3. LWC `commissionSimulator`

- `lightning-card` com título "Simulador de comissão".
- Campos: valor (`lightning-input` type number, formatter currency, step 0.01, `data-id="amount"`) e data de fechamento (`lightning-input` type date, padrão hoje, `data-id="closeDate"`).
- Botão "Simular" (`data-id="simulate"`), desabilitado enquanto o valor for vazio ou <= 0.
- Spinner (`data-id="spinner"`) durante a chamada.
- Resultado (`data-id="result"`): comissão formatada com `lightning-formatted-number` (format-style currency, currency-code de `@salesforce/i18n/currency`), taxa e faixa usada.
- Sem comissão: mensagem do Service (`data-id="no-commission"`).
- Erro: mensagem amigável (`data-id="error"`), extraída de `error.body.message`.
- Chamada imperativa de `simulate` (não `@wire`).
- Targets: `lightning__AppPage`, `lightning__HomePage`.

## 4. Testes Jest (`__tests__/commissionSimulator.test.js`)

- Mock do Apex com `jest.mock(..., { virtual: true })`; limpar DOM e mocks no `afterEach`.
- Cenários:
  - renderiza o card com o botão desabilitado;
  - habilita o botão com valor válido;
  - chama `simulate` com `{ amount, closeDate }` corretos ao clicar;
  - mostra o resultado formatado quando `hasCommission = true`;
  - mostra `no-commission` com a mensagem quando `hasCommission = false`;
  - mostra `error` quando a promise é rejeitada;
  - mostra o spinner durante a chamada e o esconde depois.
- Selecionar elementos sempre por `data-id`.

## 5. App Lightning e permissões

- Custom tabs: `Commission_Plan__c`, `Commission__c`, `Payout_Batch__c`.
- Layout de `Commission_Plan__c` com related lists de Commission Rules e Plan Assignments.
- App Lightning `Commission_Engine` com as tabs acima e Opportunities.
- Permission Sets:
  - `classAccesses` de `CommissionSimulatorController` nos dois (fecha o achado 4 da auditoria);
  - `tabSettings` visíveis das três tabs nos dois;
  - `applicationVisibilities` do app nos dois.
- A App Page do simulador será criada manualmente no Lightning App Builder (fora desta spec).

Mostre a lista de arquivos antes de criar.

## Checkpoint

```powershell
npm install
npm run lint
npm run test:unit -- --coverage
sf project deploy start
sf apex run test --test-level RunLocalTests --code-coverage --result-format human --wait 10
```
