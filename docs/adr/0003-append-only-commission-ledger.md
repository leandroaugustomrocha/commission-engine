# ADR 0003 — Comissões como razão append-only

## Status
Aceito — 2026-12-17

## Contexto
A demo revelou pagamento em dobro: reabrir e ganhar de novo uma oportunidade
gerava uma segunda comissão sem desfazer a primeira. Comissões podem já ter
sido pagas, e períodos fechados não podem mudar.

## Decisão
Comissões nunca são excluídas nem alteradas. Desfazer = lançamento de estorno
(Type__c = Reversal, valor negativo, Reversal_Of__c = original). O saldo de uma
oportunidade é a soma dos lançamentos. O cálculo é idempotente: não gera nova
comissão se já existir uma ativa.

## Consequências
- (+) Histórico auditável; estornos de comissões pagas descontam no próximo pagamento.
- (+) Períodos fechados permanecem estáveis.
- (−) Relatórios precisam somar lançamentos em vez de ler um único registro.
- (−) Ajuste de valor com a oportunidade ainda ganha fica para uma etapa futura.