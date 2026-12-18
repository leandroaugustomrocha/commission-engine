# Spec 010 — Exportar o lote pago para o ERP

Branch: `feat/010-erp-export` (criar a partir da `main` atualizada)

Usando a skill fflib-enterprise-salesforce, implemente o envio do lote pago para um ERP externo via REST.

## Fluxo

1. Lote em `Paid` → botão "Enviar ao ERP" (nova ação `export`).
2. O clique coloca um job na fila (Queueable). A tela não espera o ERP responder.
3. O job envia um JSON para o ERP.
4. Sucesso: lote → `Exported` e guarda o código devolvido pelo ERP.
5. Erro: lote continua `Paid`, o erro fica registrado num log, e o usuário pode clicar de novo.
6. Toda chamada (sucesso ou erro) gera um registro de log.

## 1. Metadata

- `Payout_Batch__c.ERP_Reference__c` (Text 50, somente leitura nos Permission Sets).
- Novo objeto `Integration_Log__c` (Name auto number `LOG-{00000}`, OWD Private):
  - `Payout_Batch__c` (lookup, Restrict), `Endpoint__c` (Text 255), `Request_Body__c` (Long Text 32768), `Response_Body__c` (Long Text 32768), `Status_Code__c` (Number), `Success__c` (Checkbox).
  - Todos com description e inlineHelpText.
  - Admin: read em tudo (logs não são editados por pessoas). Sales: sem acesso.
- Adicionar `Integration_Log__c` ao final da ordem do UoW no `Application`.
- External Credential `ERP_API` (sem autenticação) + Named Credential `ERP_API` apontando para `https://httpbin.org` (servidor de teste que devolve o que recebe).
- Acesso ao principal da External Credential no `Commission_Engine_Admin`.

## 2. Próxima ação

- `PayoutBatches.nextAction`: `Paid` → `export`. Atualizar o teste.
- LWC `payoutBatchActions`: texto do botão para `export` = "Enviar ao ERP". Atualizar o teste Jest.

## 3. Montagem do JSON (classe pura)

- `PayoutExportPayload` (SEM SOQL, SEM DML, SEM callout):
  `static String build(Payout_Batch__c batch, List<Commission__c> commissions)`
- Formato:
  ```json
  {
    "batch": "PAY-0004",
    "periodStart": "2026-12-01",
    "periodEnd": "2026-12-31",
    "total": 275.0,
    "lines": [{ "sellerId": "005...", "amount": 175.0 }]
  }
  ```
  - Uma linha por vendedor, com a soma dos lançamentos dele (estornos descontam).
- Teste unitário: soma por vendedor, estorno descontando, lote sem comissões (lines vazio).

## 4. Cliente do ERP (gateway)

- `IErpPayoutClient` com `ErpResponse send(String jsonBody)`.
- `ErpResponse` (DTO): `Integer statusCode`, `String body`, `Boolean success` (2xx), `String reference`.
- `ErpPayoutClientImpl`: POST em `callout:ERP_API/post`, header `Content-Type: application/json`, timeout 20 s. `reference` = valor de `json.id` se existir; senão, `'HTTPBIN-' + System.now().getTime()`.
- Registrar `IErpPayoutClient.class => ErpPayoutClientImpl.class` no `Application.Service`.
- Teste com `HttpCalloutMock`: resposta 200 (success true) e 500 (success false).

## 5. Job e Service

- `PayoutExportJob implements Queueable, Database.AllowsCallouts`, recebe o `batchId`:
  1. busca lote e comissões pelos Selectors;
  2. monta o JSON com `PayoutExportPayload`;
  3. chama `IErpPayoutClient` (via `Application.Service`);
  4. registra `Integration_Log__c` no UoW (sempre);
  5. sucesso: lote → `Exported` + `ERP_Reference__c`;
  6. `commitWork()` uma vez, DEPOIS do callout.
- `IPayoutService.export(Id batchId)`: lote precisa estar `Paid` (senão exceção); enfileira o job (`System.enqueueJob`).
- `runAction` aceita `export`.
- Testes:
  - `PayoutExportJobTest` com ApexMocks: mock do client (sucesso e erro), dos Selectors e do UoW; verify do log e do status. Sem DML, sem callout real.
  - `PayoutServiceImplTest`: export com lote fora de `Paid` lança exceção.
  - Teste de integração: lote `Paid` + `HttpCalloutMock` 200 → após `Test.stopTest()`, lote `Exported` e 1 log com `Success__c = true`.

## 6. Tela

- Guia `Integration_Log__c` no app `Commission_Engine` (visível só para o Admin).
- Layout do `Payout_Batch__c`: mostrar `ERP_Reference__c` (somente leitura) e a related list de Integration Logs.

## Fora do escopo

- Retentativa automática.
- Autenticação real (OAuth) com um ERP de verdade.

Mostre a lista de arquivos antes de criar.

## Checkpoint

```powershell
npm run test:unit
sf project deploy start --source-dir force-app
sf apex run test --test-level RunLocalTests --result-format human --wait 10
```
