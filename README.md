# NexusFlow | Integration Studio

> An authenticated Oracle APEX lab for integration execution, transformation, and operational monitoring.

NexusFlow demonstrates application integration concepts with real Oracle Database tables, PL/SQL, native APEX pages, and an outbound HTTPS REST call. It is an independent learning project, not an Oracle Integration Cloud (OIC) deployment.

![Integration workflow architecture](architecture.svg)

## Features

- **Operations dashboard:** Live active-flow, execution, success, and failure counts; charts by workflow, outcome, and adapter.
- **Integration catalog:** Four workflows with adapter labels and descriptions.
- **Execute integration:** Select a workflow and submit a synthetic payload; the database trigger invokes the integration engine.
- **Execution monitor:** Searchable run history with response data, trace steps, and errors.
- **Authentication:** Oracle APEX Accounts; server-generated fields are query-only.

## Integration workflows

| Flow | Adapter | Behavior |
| --- | --- | --- |
| Order Discount | JSON / REST pattern | Validate sample amount, apply discount rules, return JSON |
| Bonus XML Transformation | SOAP XML pattern | Parse a known SOAP envelope and return calculated bonus as XML |
| XML to JSON Mapping | XML / JSON | Map a sample reimbursement claim into structured JSON |
| Live REST Feed | HTTPS REST | Request Chennai weather from the public Open-Meteo API |

The first three workflows execute locally in PL/SQL; the fourth calls a fixed public HTTPS endpoint. No paid OIC account is required.

## Repository structure

| File | Purpose |
| --- | --- |
| schema.sql | Tables, seeded workflow definitions, package, trigger, summary views |
| tests.sql | Synthetic integration test examples |
| dashboard-region.sql | PL/SQL function body used by the live KPI region |
| theme.css | Custom APEX Theme Roller CSS |
| home.html | Branded homepage content region |
| architecture.svg | Integration architecture illustration |

## Reproduce the application

1. Use a fresh authorized Oracle APEX learning workspace with an Oracle Database schema. In SQL Workshop > SQL Scripts, upload and run schema.sql once.
2. Inspect USER_OBJECTS and USER_ERRORS for NXF_ objects. Run tests.sql and inspect NXF_RUN_MONITOR. The tests produce three successful transformations and one deliberately rejected negative-amount request.
3. In App Builder, create an authenticated Universal Theme app with side navigation.
   - Home: static content region using home.html.
   - Dashboard: Dynamic Content (PL/SQL returning CLOB) using dashboard-region.sql; use NXF_FLOW_SUMMARY for execution/failure charts and NXF_RUN_MONITOR grouped by status/adapter for other charts.
   - Integration Catalog: Cards on NXF_FLOWS; title FLOW_NAME, body DESCRIPTION, badge ADAPTER_TYPE.
   - Execution Monitor: read-only interactive report on NXF_RUN_MONITOR; display status, trace, error and response.
   - Run Integration: form on NXF_RUNS; FLOW_CODE select list (FLOW_NAME display, FLOW_CODE return from NXF_FLOWS), REQUEST_PAYLOAD textarea. Hide generated columns, mark output fields query-only, process create-only, branch to monitor after submit. Keep authentication enabled.
4. Apply theme.css through the Runtime Developer Toolbar > Customize > Theme Roller > Custom CSS. Save as a new theme style and make it current.
5. Use example payloads in NXF_FLOWS. A fresh REST test uses {} and requires permitted outbound access. Failure is recorded if the endpoint is unavailable.

## Functional verification

- Database objects compiled successfully with no NXF_ compile errors.
- Three valid local transformations and an intentional invalid-input rejection behaved as expected.
- A UI-submitted order of 7500 produced a 10% discount (750) and net amount 6750.
- The fixed live REST feed returned valid JSON in APEX runtime.
- Dashboard values reflected the test runs; monitor displayed actual response payloads and traces.

All examples are synthetic. No real employee or order records are needed. Use the application only in an authorized learning workspace under its provider terms. The private workspace export and credentials are excluded from this public repository.

## Stack

Oracle APEX · Oracle Database · SQL · PL/SQL · JSON · XML · SOAP patterns · HTTPS REST · CSS

Weather data source: [Open-Meteo](https://open-meteo.com/).