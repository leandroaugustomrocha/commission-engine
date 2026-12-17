# Spec 005 — Correções da auditoria dos Domains

Branch: `fix/005-audit-findings`

Usando a skill fflib-enterprise-salesforce, corrija SOMENTE estes achados da auditoria:

1. **Domain PlanAssignments**
   - Interface `IPlanAssignments extends fflib_ISObjectDomain`.
   - Classe `PlanAssignments extends fflib_SObjectDomain` (inherited sharing), com inner class `Constructor`, `newInstance(List<Plan_Assignment__c>)` via `Application.Domain` e registro no `Application.Domain`.
   - `onValidate()` e `onValidate(Map<Id, SObject>)` exigindo `Seller__c` via `error(mensagem, registro, campo)`.
   - Trigger `PlanAssignmentsTrigger` (after insert, after update) com UMA linha: `fflib_SObjectDomain.triggerHandler(PlanAssignments.class);`
   - `PlanAssignmentsTest` SEM DML, 200 registros, usando `fflib_SObjectDomain.Test.Database.onInsert/onUpdate` + `fflib_SObjectDomain.triggerHandler(PlanAssignments.class)` e `fflib_SObjectDomain.Errors.getAll()`. Incluir teste do `newInstance()` com `Assert.isInstanceOfType`.
   - Teste de integração mínimo da trigger (poucos registros, com DML).

2. **Permission Sets:** adicionar `Plan_Assignment__c.Seller__c` (read/edit) ao `Commission_Engine_Admin` e (read) ao `Commission_Engine_Sales`.

3. **CommissionRules:** teste do `CommissionRules.newInstance()` com `Assert.isInstanceOfType`, sem DML.

4. **Restrict:** `deleteConstraint` = `Restrict` em `Commission__c.Commission_Rule__c`, `Commission__c.Payout_Batch__c` e `Commission__c.Reversal_Of__c`.

5. **README:** seção "Arquitetura" curta com as 4 camadas, a tabela das classes existentes (camada, responsabilidade) e link para `docs/adr/`.

Não corrija os achados 1, 4, 5 e 7 da auditoria (adiados de propósito).
Mostre a lista de arquivos antes de alterar.

## Checkpoint

```powershell
sf project deploy start
sf apex run test --test-level RunLocalTests --code-coverage --result-format human --wait 10
```
