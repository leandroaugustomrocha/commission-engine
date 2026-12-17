# Spec 006b — CommissionsService com ApexMocks

Branch: `feat/006b-commissions-service` (criar a partir da `main` atualizada)

Usando a skill fflib-enterprise-salesforce, implemente o Service de comissão e ligue-o à trigger de Opportunity.

## 1. Domain Commissions (fecha o achado 1 da auditoria)
- Interface `ICommissions extends fflib_ISObjectDomain`.
- Classe `Commissions extends fflib_SObjectDomain` (inherited sharing), inner class `Constructor`, `newInstance(List<Commission__c>)` via `Application.Domain`, registro no `Application.Domain`.
- `onValidate()` e `onValidate(Map<Id, SObject>)` exigindo `Seller__c` via `error(mensagem, registro, campo)`.
- Trigger `CommissionsTrigger` (after insert, after update) com UMA linha.
- `CommissionsTest` SEM DML, 200 registros, com `fflib_SObjectDomain.Test.Database` e `Errors.getAll()`; teste do `newInstance()`.

## 2. Service
- `ICommissionsService` com `void calculateForOpportunities(Set<Id> opportunityIds);`
- `CommissionsService` (with sharing): facade estática que delega para `Application.Service.newInstance(ICommissionsService.class)`.
- `CommissionsServiceImpl` (inherited sharing) implements `ICommissionsService`:
  1. `opportunityIds` null ou vazio: retorna sem fazer nada (sem SOQL).
  2. `uow = Application.UnitOfWork.newInstance()`
  3. `opps = OpportunitiesSelector.newInstance().selectWonById(opportunityIds)`
  4. `sellerIds` = OwnerIds das opps; `assignments = PlanAssignmentsSelector.newInstance().selectBySellerIds(sellerIds)`
  5. `planIds` = planos das atribuições; `rules = CommissionRulesSelector.newInstance().selectByPlanIds(planIds)`
  6. `commissions = new CommissionCalculator(assignments, rules).calculate(opps)`
  7. `uow.registerNew(c)` para CADA comissão (registro a registro) e `uow.commitWork()` UMA vez.
- Registrar `ICommissionsService.class => CommissionsServiceImpl.class` no `Application.Service`.

## 3. CommissionsServiceImplTest — SOMENTE ApexMocks (zero SOQL, zero DML)
- Mocks: `fflib_ISObjectUnitOfWork`, `IOpportunitiesSelector`, `IPlanAssignmentsSelector`, `ICommissionRulesSelector`.
- Stubbar `sObjectType()` de cada Selector; registrar com `Application.UnitOfWork.setMock` e `Application.Selector.setMock`.
- O `CommissionCalculator` NÃO é mockado (lógica pura, roda de verdade).
- Ids com `fflib_IDGenerator`.
- Cenários:
  - oportunidade ganha dentro da faixa: verify `registerNew(fflib_Match.sObjectWith(...))` com `Opportunity__c`, `Seller__c`, `Amount__c` e `Status__c = 'Calculated'`; verify `commitWork()` 1 vez.
  - vendedor sem atribuição: verify `registerNew` nunca chamado (`mocks.never()`); `commitWork()` 1 vez.
  - Set vazio: verify que `selectWonById` nunca foi chamado.
  - bulk: 200 oportunidades na faixa → verify `registerNew(fflib_Match.anySObject())` 200 vezes.
- Métodos no padrão `metodo_cenario_resultadoEsperado`, com comentários Arrange / Act / Assert.

## 4. Ligar a trigger ao Service (fecha o achado 5 da auditoria)
- Em `Opportunities.onAfterInsert` e `onAfterUpdate`: se `getNewlyWonIds(...)` não for vazio, chamar `CommissionsService.calculateForOpportunities(ids)`. Remover o comentário "// Etapa 6".
- Em `OpportunitiesTest`, novos testes SEM DML:
  - mock de `ICommissionsService` via `Application.Service.setMock(ICommissionsService.class, mock)`;
  - simular update com `fflib_SObjectDomain.Test.Database.onUpdate` + `fflib_SObjectDomain.triggerHandler(Opportunities.class)`;
  - verify `calculateForOpportunities` chamado 1 vez com exatamente os Ids recém-ganhos;
  - verify nunca chamado quando nenhuma oportunidade virou ganha;
  - mesmo par de testes para insert (`onInsert`).

## 5. Teste de integração ponta a ponta (o único com DML desta spec)
- `CommissionFlowIntegrationTest`: inserir plano ativo, regra (0 a vazio, 5%), atribuição para o usuário corrente, e uma oportunidade Closed Won com Amount 1000.
- Assert: existe 1 `Commission__c` com `Amount__c = 50`, `Seller__c` e `OwnerId` = usuário corrente, `Status__c = 'Calculated'`.
- Poucos registros: este teste prova a ligação real entre trigger, Domain, Service, Selectors e UoW.

Não crie controller nem LWC. Mostre a lista de arquivos antes de criar.

## Checkpoint

```powershell
sf project deploy start
sf apex run test --test-level RunLocalTests --code-coverage --result-format human --wait 10
```
