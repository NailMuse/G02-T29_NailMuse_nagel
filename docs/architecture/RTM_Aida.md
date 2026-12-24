# RTM rows for Aida's functions (copy into SDS Section 8 and the PR)

Rename the TC numbers to match Bruce's TC-001 to TC-068 list.

| SRS requirement | Component | Class / file | Screen | Test case | Status |
| --- | --- | --- | --- | --- | --- |
| FR-03 Appointment management (co-owner) | Appointments | `lib/providers/app_provider.dart`, `lib/screens/owner_schedule_screen.dart` | UI-08 Owner Schedule | [Victoria] | [ ] |
| FR-07 Inventory management | Inventory | `lib/providers/app_provider.dart`, `lib/features/inventory/screens/inventory_screen.dart` | UI-10 Inventory | TC-FR07-01 to 04 (`test/unit/inventory_test.dart`) | [Pass/Fail] |
| FR-09 AI price estimation | AiService, price estimate | `lib/services/ai_service.dart`, `lib/services/gemini_ai_service.dart`, `lib/services/gemini_price_logic.dart`, `lib/features/ai_assistant/screens/price_estimate_screen.dart` | My Design, Price estimate | TC-AIP-14 to 26 (`test/unit/gemini_price_test.dart`), TC-AIP-10 to 13 (`test/widget/price_estimate_screen_test.dart`); older OpenAiService tests TC-AIP-01 to 09 (`test/unit/openai_service_test.dart`) | [Pass/Fail] |
| FR-14 Low stock alert | Inventory | `lib/models/inventory_item_model.dart` (`isLowStock`), `lib/screens/owner_schedule_screen.dart` | UI-08, UI-10 | TC-FR14-01 to 02 (`test/unit/inventory_test.dart`) | [Pass/Fail] |
| Security NFR | Firestore rules | `src/firestore.rules` | none | TC-SEC-01, TC-SEC-02 (`docs/architecture/Security_Tests_Firestore.md`) | [Pass/Fail] |
