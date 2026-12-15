# ADR 0001 — Vendorizar fflib-apex-common e fflib-apex-mocks

## Status
Aceito — 2026-12-15

## Contexto
O projeto depende do fflib-apex-common e do fflib-apex-mocks. As opções eram
git submodule ou copiar o código-fonte para o repositório (vendoring).

## Decisão
Copiar apenas `sfdx-source/` de cada biblioteca para `libs/`, registrando o
commit de origem em `libs/VERSIONS.md` e preservando as licenças BSD.

## Consequências
- (+) Clone e CI funcionam sem passos extras.
- (+) Versão exata rastreável pelo VERSIONS.md.
- (−) Atualizar as bibliotecas é manual: substituir a pasta e atualizar o hash.