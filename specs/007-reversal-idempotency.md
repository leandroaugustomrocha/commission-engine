# Spec 007 — Estorno (clawback) e idempotência

Branch: `feat/007-reversal-idempotency` (criar a partir da `main` atualizada)

Usando a skill fflib-enterprise-salesforce, implemente o estorno de comissões e impeça comissões duplicadas.

## Princípio: razão contábil (append-only)
Comissões nunca são excluídas nem alteradas para "desfazer" algo. Desfazer = criar um lançamento de estorno, com valor negativo, ligado ao original. O saldo de uma oportunidade é a soma de todos os lançamentos dela.

## 1. Metadata
- Novo campo `Commission__c.Type__c` (picklist, obrigatório no layout via Domain, valor padrão `Commission`): valores `Commission` e `Reversal`. Com description e inlineHelpText.
- Remover o valor `Reversed` do picklist `Commission__c.Status__c` (nenhum dado o usa). Status passa a ser só o ciclo de pagamento: Calculated → Approved → Paid, para comissões e estornos.
- Auto number de `Commission__c.Name`: starting number 1.
- FLS do `Type__c` nos dois Permission Sets (Admin read/edit, Sales read).

## 2. Domain Commissions: novas validações
- `Type__c = 'Reversal'` exige `Reversal_Of__c` preenchido e `Amount__c < 0`.
- `Type__c = 'Commission'` exige `Reversal_Of__c` vazio e `Amount__c > 0`.
- Testes sem DML, como os existentes.

## 3. Opportunities: detectar "deixou de ser ganha"
- `IOpportunities`: novo método `Set<Id> getNoLongerWonIds(Map<Id, SObject> existingRecords)` — era IsWon e agora não é (reaberta ou Closed Lost).
- `onAfterUpdate`: se houver Ids, chamar `CommissionsService.reverseForOpportunities(ids)`. Manter a chamada de cálculo existente.
- Testes sem DML com mock de `ICommissionsService` (chamado com os Ids certos; nunca chamado quando nada mudou).

## 4. CommissionsSelector
- `ICommissionsSelector` com `List<Commission__c> selectByOpportunityIds(Set<Id> opportunityIds)`.
- Campos: Id, Opportunity__c, Seller__c, OwnerId, Commission_Rule__c, Base_Amount__c, Rate__c, Amount__c, Status__c, Type__c, Reversal_Of__c.
- `newInstance()` via `Application.Selector`; registrar no `Application`. Teste de integração.

## 5. CommissionLedger (lógica de domínio pura: SEM SOQL, SEM DML)
- Construtor: `CommissionLedger(List<Commission__c> existingCommissions)`
- `Set<Id> opportunitiesWithActiveCommission()` — oportunidades que têm pelo menos uma comissão `Commission` ainda não estornada (nenhum `Reversal` aponta para ela).
- `List<Commission__c> buildReversals(Set<Id> opportunityIds)` — para cada comissão `Commission` não estornada dessas oportunidades, um estorno: mesmos Opportunity__c, Seller__c, OwnerId, Commission_Rule__c e Rate__c; `Base_Amount__c` e `Amount__c` negativos; `Type__c = 'Reversal'`; `Status__c = 'Calculated'`; `Reversal_Of__c` = original.
- `CommissionLedgerTest` SEM DML, 200 registros: comissão ativa; comissão já estornada (não gera outro estorno); oportunidade sem comissão; várias oportunidades misturadas.

## 6. Service
- `ICommissionsService`: novo método `void reverseForOpportunities(Set<Id> opportunityIds)`.
  - Vazio/null: retorna sem SOQL.
  - Busca via `CommissionsSelector`, monta estornos com `CommissionLedger.buildReversals`, `registerNew` registro a registro, `commitWork()` uma vez.
- `calculateForOpportunities` passa a ser **idempotente**: antes de calcular, busca as comissões existentes via `CommissionsSelector` e remove as oportunidades de `CommissionLedger.opportunitiesWithActiveCommission()`.
- Facade `CommissionsService` com o novo método.
- `CommissionsServiceImplTest` (SOMENTE ApexMocks), novos cenários:
  - reverse: comissão ativa → `registerNew` de um estorno com `Amount__c` negativo, `Type__c = 'Reversal'` e `Reversal_Of__c` correto;
  - reverse: comissão já estornada → `registerNew` nunca;
  - calculate: oportunidade com comissão ativa → `registerNew` nunca (idempotência);
  - calculate: oportunidade cuja comissão foi estornada → gera comissão nova (re-ganho);
  - reverse com Set vazio → `selectByOpportunityIds` nunca chamado.

## 7. Teste de integração ponta a ponta
- Em `CommissionFlowIntegrationTest`, novo cenário: ganhar (1000) → reabrir → ganhar de novo com Amount 2000.
- Assert: 3 lançamentos (50, -50, 100); soma = 100; exatamente uma comissão `Commission` não estornada.

## Fora do escopo (backlog)
- Alteração de `Amount` numa oportunidade que continua ganha (ajuste de comissão).
- Faixas sobrepostas (validação no `CommissionRules`).

Mostre a lista de arquivos antes de criar.

## Checkpoint

```powershell
sf project deploy start
sf apex run test --test-level RunLocalTests --code-coverage --result-format human --wait 10
```
