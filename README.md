# Salesforce DX Project

Salesforce DX is a development approach that brings source-driven development, team collaboration, and continuous integration to the Salesforce Platform. Instead of working directly in an org through a web browser, you work with metadata as source files in a local DX project, track changes in version control, and deploy through automated processes.

This project template gets you started with the tools and structure you need to build Salesforce applications using source control, scratch orgs, and the Salesforce CLI.

## Architecture

Sales Commission Engine follows the enterprise patterns from _Salesforce Platform Enterprise Architecture_ (Andrew Fawcett), built on the vendored `fflib-apex-common` and `fflib-apex-mocks` libraries. Four layers:

- **Selector**: all SOQL.
- **Domain**: validation, defaults and trigger logic over a list of records; no SOQL or DML.
- **Service**: orchestrates use cases and owns the transaction boundary.
- **Unit of Work**: all DML, committed once per transaction.

Triggers and controllers are thin entry points: a trigger has one line, `fflib_SObjectDomain.triggerHandler(<Domain>.class);`. Types are registered in `Application.cls`.

| Class                                                                                                                    | Layer        | Responsibility                                                                                                                                                                                                    |
| ------------------------------------------------------------------------------------------------------------------------ | ------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `Application`                                                                                                            | Factory      | Registers selectors, domains, services and the Unit of Work object order                                                                                                                                          |
| `OpportunitiesSelector`                                                                                                  | Selector     | Queries opportunities by Id and won opportunities by Id                                                                                                                                                           |
| `PlanAssignmentsSelector`                                                                                                | Selector     | Queries assignments of active plans by seller                                                                                                                                                                     |
| `CommissionRulesSelector`                                                                                                | Selector     | Queries rules by plan                                                                                                                                                                                             |
| `CommissionsSelector`                                                                                                    | Selector     | Queries commission ledger entries by opportunity, by payout batch, and unbatched Calculated entries of a period                                                                                                   |
| `PayoutBatchesSelector`                                                                                                  | Selector     | Queries payout batches by Id                                                                                                                                                                                      |
| `CommissionCalculator`                                                                                                   | Domain logic | Picks the assignment and rule band and builds the commission records                                                                                                                                              |
| `Opportunities`                                                                                                          | Domain       | Finds newly won opportunities on insert and update                                                                                                                                                                |
| `CommissionRules`                                                                                                        | Domain       | Validates Min Amount <= Max Amount and Rate between 0 and 100                                                                                                                                                     |
| `PlanAssignments`                                                                                                        | Domain       | Requires a Seller on every plan assignment                                                                                                                                                                        |
| `Commissions`                                                                                                            | Domain       | Requires Seller and Type; a commission is positive with no Reversal Of, a reversal is negative and points to the original                                                                                         |
| `CommissionLedger`                                                                                                       | Domain logic | Finds active (not reversed) commissions and builds reversal entries                                                                                                                                               |
| `CommissionsService` / `CommissionsServiceImpl`                                                                          | Service      | Calculates commissions for newly won opportunities (idempotent), reverses them when an opportunity is no longer won, and simulates a commission without saving                                                    |
| `PayoutBatches`                                                                                                          | Domain       | Requires the period (start <= end), starts as Draft, allows only Draft → Pending Approval → Approved → Paid → Exported, locks the period outside Draft, and names the next action for each status (Paid → export) |
| `PayoutService` / `PayoutServiceImpl`                                                                                    | Service      | Prepares a batch (binds and totals the period entries), approves it and marks it paid, moving its entries along; queues the ERP export of a Paid batch; returns the batch summary and runs an action by name      |
| `PayoutExportPayload`                                                                                                    | Domain logic | Builds the ERP JSON: batch, period, total and one net line per seller (no SOQL, DML or callout)                                                                                                                   |
| `IErpPayoutClient` / `ErpPayoutClientImpl`                                                                               | Gateway      | POSTs the JSON to `callout:ERP_API/post` (20 s timeout) and returns an `ErpResponse`                                                                                                                              |
| `PayoutExportJob`                                                                                                        | Queueable    | Sends a still-Paid batch to the ERP, always logs the call in `Integration_Log__c`, and on success moves the batch to Exported with the ERP reference; commits once after the callout                              |
| `OpportunitiesTrigger`, `CommissionRulesTrigger`, `PlanAssignmentsTrigger`, `CommissionsTrigger`, `PayoutBatchesTrigger` | Entry point  | Delegate to their Domain                                                                                                                                                                                          |
| `CommissionSimulatorController`                                                                                          | Entry point  | `@AuraEnabled` simulate for the current user; turns errors into `AuraHandledException`                                                                                                                            |
| `CommissionSimulation`                                                                                                   | DTO          | Simulation result returned to the LWC                                                                                                                                                                             |
| `PayoutBatchController`                                                                                                  | Entry point  | `@AuraEnabled` summary (cacheable) and action for a payout batch; Admin permission set only                                                                                                                       |
| `PayoutBatchSummary`                                                                                                     | DTO          | Batch status, total, commission count and next action returned to the LWC                                                                                                                                         |
| `ErpResponse`                                                                                                            | DTO          | Status code, body, success (2xx) and ERP reference of one ERP call                                                                                                                                                |
| `commissionSimulator` (LWC)                                                                                              | UI           | Seller enters an amount and close date and sees the commission, rate and band (nothing is saved)                                                                                                                  |
| `payoutBatchActions` (LWC)                                                                                               | UI           | On the payout batch page, shows status, count and total and offers the next action button                                                                                                                         |

Architecture decisions are recorded in [docs/adr/](docs/adr/).

## Prerequisites

Before you start, make sure you have:

- **Salesforce CLI** - Download from [developer.salesforce.com/tools/salesforcecli](https://developer.salesforce.com/tools/salesforcecli). See [Install Salesforce CLI](https://developer.salesforce.com/docs/atlas.en-us.sfdx_setup.meta/sfdx_setup/sfdx_setup_install_cli.htm) for details.
- **VS Code with Salesforce Extension Pack** - See [Installation Instructions](https://developer.salesforce.com/docs/platform/sfvscode-extensions/guide/install.html) for details. Includes the Agentforce Vibes extension.
- **A development org** - Sign up for a free Developer Edition org [here](https://developer.salesforce.com/signup).
- **Dev Hub enabled** (optional, required to create scratch orgs) - You can enable Dev Hub in your development org under Setup > Dev Hub. See [Provide Developers Access to Salesforce DX Tools](https://developer.salesforce.com/docs/atlas.en-us.sfdx_dev.meta/sfdx_dev/sfdx_setup_dx_tools.htm).

## Project Structure

Your DX project follows this structure:

- **`force-app/main/default/`** - Your metadata source files live in this default package directory. You can configure additional package directories in the `sfdx-project.json` file.
- **`config/`** - Scratch org definitions and project settings
- **`scripts/`** - Automation scripts for common tasks
- **`sfdx-project.json`** - Project manifest that defines package directories, namespace, API version, and other project-level settings

See [Salesforce DX Project Configuration](https://developer.salesforce.com/docs/atlas.en-us.sfdx_dev.meta/sfdx_dev/sfdx_dev_ws_config.htm).

## Get Started

Ready to start developing? The [Get Started with Salesforce DX](https://developer.salesforce.com/docs/atlas.en-us.sfdx_dev.meta/sfdx_dev/sfdx_dev_get_started_dx.htm) guide walks you through your first project, from creating a scratch org to creating a simple Apex class or LWC to deploying your code to a sandbox.

## Common Salesforce CLI Commands

Here are common CLI commands that you'll use the most:

- `sf org login web`: Authorize an org
- `sf org open`: Open your org in a browser
- `sf org create scratch`: Create a scratch org
- `sf project deploy start`: Deploy metadata to your org
- `sf project retrieve start`: Retrieve metadata from your org
- `sf template generate <artifact>`: Scaffold new components, such as Apex classes and triggers, LWC components, Lightning apps, and more
- `sf apex <command>`: Run Apex tests, run anonymous Apex blocks, and view logs
- `sf data <command>`: Work with test data
- `sf alias <command>`: Manage org aliases
- `sf config <command>`: Configure CLI settings

## Use Agentforce Vibes to Build Lightning Apps

Transform your ideas into custom Lightning apps that extend CRM workflows directly in Lightning Experience. Through natural conversations with Agentforce Vibes, implement custom objects and fields, complex business logic, and dynamic UI components. See [Build a Lightning App Using Agentforce Vibes](https://developer.salesforce.com/docs/platform/einstein-for-devs/guide/lexapp-overview.html).

## Additional Resources

- [Agentforce Vibes Developer Guide](https://developer.salesforce.com/docs/platform/einstein-for-devs/guide/einstein-overview.html)
- [Salesforce CLI Installation Guide](https://developer.salesforce.com/docs/atlas.en-us.sfdx_setup.meta/sfdx_setup/sfdx_setup_intro.htm)
- [Salesforce DX Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.sfdx_dev.meta/sfdx_dev/)
- [Salesforce CLI Command Reference](https://developer.salesforce.com/docs/atlas.en-us.sfdx_cli_reference.meta/sfdx_cli_reference/)
- [Salesforce CLI Plugin Development Guide](https://developer.salesforce.com/docs/platform/salesforce-cli-plugin/guide/conceptual-overview.html)
- [Salesforce VS Code Extensions Documentation](https://developer.salesforce.com/tools/vscode/)
