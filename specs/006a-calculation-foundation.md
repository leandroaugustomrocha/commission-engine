# Spec 006a — Fundação do cálculo de comissão

Branch: `feat/006a-calculation-foundation` (criar a partir da `main` depois do merge da 005)

Usando a skill fflib-enterprise-salesforce, implemente a fundação do cálculo.

## 1. PlanAssignmentsSelector
- `IPlanAssignmentsSelector extends fflib_ISObjectSelector` com
  `List<Plan_Assignment__c> selectBySellerIds(Set<Id> sellerIds)`
  — apenas atribuições de planos ativos (`Commission_Plan__r.Active__c = true`).
- Campos: Id, Seller__c, Commission_Plan__c, Start_Date__c, End_Date__c.
- `newInstance()` via `Application.Selector`; registrar no `Application`.
- Teste de integração com 200 atribuições (metade em plano inativo).

## 2. CommissionRulesSelector
- `ICommissionRulesSelector extends fflib_ISObjectSelector` com
  `List<Commission_Rule__c> selectByPlanIds(Set<Id> planIds)`.
- Campos: Id, Commission_Plan__c, Calculation_Base__c, Min_Amount__c, Max_Amount__c, Rate__c.
- Ordenação padrão por Min_Amount__c (sobrescrever `getOrderBy`).
- `newInstance()` via `Application.Selector`; registrar no `Application`.
- Teste de integração.

## 3. CommissionCalculator (lógica de domínio pura: SEM SOQL, SEM DML)
- Construtor: `CommissionCalculator(List<Plan_Assignment__c> assignments, List<Commission_Rule__c> rules)`
- `List<Commission__c> calculate(List<Opportunity> opportunities)`
- Regras:
  - vendedor = `Opportunity.OwnerId`
  - atribuição vigente: `Start_Date__c <= CloseDate` e (`End_Date__c` null ou `CloseDate <= End_Date__c`); se houver mais de uma vigente, usar a de `Start_Date__c` mais recente
  - faixas semiabertas: `Min_Amount__c <= Amount` e (`Max_Amount__c` null ou `Amount < Max_Amount__c`)
  - `Amount` null ou 0, sem atribuição ou sem regra: não gera comissão
  - Commission__c: `Opportunity__c`, `Seller__c = OwnerId`, `OwnerId = OwnerId`, `Commission_Rule__c`, `Base_Amount__c = Amount`, `Rate__c`, `Amount__c = (Amount * Rate / 100).setScale(2, RoundingMode.HALF_UP)`, `Status__c = 'Calculated'`
  - usar Maps (vendedor → atribuições, plano → regras), sem laços aninhados varrendo listas inteiras
- `CommissionCalculatorTest` SEM DML (`fflib_IDGenerator`), 200 oportunidades, cenários:
  dentro da faixa; exatamente no Min (inclui); exatamente no Max (cai na próxima faixa);
  Max vazio (faixa aberta); sem atribuição; atribuição vencida; duas atribuições vigentes
  (usa a mais recente); Amount null; Amount 0; arredondamento (ex.: 333.33 × 7,5%).

Não crie o CommissionsService ainda. Mostre os arquivos antes de criar.

## Checkpoint

```powershell
sf project deploy start
sf apex run test --class-names CommissionCalculatorTest --class-names PlanAssignmentsSelectorTest --class-names CommissionRulesSelectorTest --code-coverage --result-format human --wait 10
```
