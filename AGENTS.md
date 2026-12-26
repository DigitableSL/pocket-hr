# AI Coding Agent Instructions (`DT-PocketHR`)

Read [`GEMINI.md`](GEMINI.md) first before exploring or editing this repository. It is the single source of truth for:
- Project architecture, flavors (`domex`, `malkey`, `digitable`), and token-saving file-reading rules
- Critical Linux CI case-sensitivity (`lib/screens/...`, never `lib/Screens/...`), Dart compile guardrails, and Apple/Google Play store compliance rules (Guideline 5.1.5 JIT location, `AD_ID` removal, `DEV_TELEMETRY` flag)
- Design system tokens (`lib/ui/theme/app_tokens.dart`) and UI standards

For backend endpoints, headers, and payload contracts, read [`docs/API_REFERENCE.md`](docs/API_REFERENCE.md) and [`docs/MOBILE_SUMMARY_SPEC.md`](docs/MOBILE_SUMMARY_SPEC.md) before inspecting `lib/api/api_service.dart`.
