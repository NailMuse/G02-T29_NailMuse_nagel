# NailMuse - Data Glossary

## 1. Purpose

This document standardizes terminology, field names, data types, and accepted values used throughout the NailMuse application.

Developers should follow these conventions when implementing models, providers, UI components, validation, and future database integration.

**Naming convention:** Use `camelCase` for data fields and identifiers.

**Important:** The field definitions below reflect the current Dart models and application implementation. They do not imply that all data is already persisted in Firebase Firestore.

---

## 2. Core Data Entities

### 2.1 Appointment

Represents a customer's nail salon booking.

| Field | Data type | Description |
|---|---|---|
| `appointmentId` | String | Unique appointment identifier |
| `customerId` | String | Identifier of the customer |
| `customerName` | String | Customer's full name |
| `customerPhone` | String | Customer's contact number |
| `appointmentDateTime` | DateTime | Scheduled appointment date and time |
| `appointmentStatus` | String | Current appointment status |
| `serviceId` | String? | Selected service identifier |
| `serviceName` | String? | Name of the selected service |
| `servicePrice` | double? | Price of the selected service in MYR |
| `designStyle` | String? | Customer's preferred nail design style |
| `designColour` | String? | Customer's preferred nail colour |
| `designReferenceUrl` | String? | URL of the customer's design reference |
| `designNotes` | String? | Additional design instructions |
| `depositPaid` | bool | Indicates whether the deposit has been received |
| `reminderSent` | bool | Indicates whether an appointment reminder has been sent |
| `appointmentCreatedAt` | DateTime | Date and time the appointment was created |

**Accepted appointment statuses:**
- `pending`
- `confirmed`
- `completed`
- `cancelled`

### 2.2 Service

Represents a nail salon service offered to customers.

| Field | Data type | Description |
|---|---|---|
| `serviceId` | String | Unique service identifier |
| `serviceName` | String | Name of the service |
| `serviceDescription` | String | Description of the service |
| `servicePrice` | double | Service price in MYR |
| `serviceDurationMins` | int | Estimated service duration in minutes |
| `serviceCategory` | String | Category of the service |

**Accepted service categories:**
- `gel`
- `extensions`
- `addon`
- `removal`
- `henna`

### 2.3 Inventory Item

Represents a supply or material managed by the salon owner.

| Field | Data type | Description |
|---|---|---|
| `itemId` | String | Unique inventory item identifier |
| `itemName` | String | Name of the inventory item |
| `itemCategory` | String | Inventory item category |
| `itemQuantity` | int | Current stock quantity |
| `itemMinThreshold` | int | Minimum stock threshold for low-stock alerts |
| `itemUnitPrice` | double | Purchase cost per unit in MYR |
| `itemUpdatedAt` | DateTime | Date and time of the latest stock update |

**Accepted inventory categories:**
- `polish`
- `tips`
- `charms`
- `tools`

**Low-stock rule:** An item is considered low in stock when `itemQuantity` is less than or equal to `itemMinThreshold`.

**Note:** The inventory prices in `MockData` are demonstration values and should not be treated as actual purchase costs.

---

## 3. Design Preference Terminology

### 3.1 DesignRequest

Represents a customer's requested nail design.

| Field | Data type | Description |
|---|---|---|
| `colour` | String | Requested nail colour |
| `style` | String | Requested nail design style |
| `shape` | String | Requested nail shape |
| `referenceImageUrl` | String? | Optional reference image URL |

### 3.2 DesignRecommendation

Represents an AI-generated design suggestion.

| Field | Data type | Description |
|---|---|---|
| `title` | String | Recommendation title |
| `description` | String | Recommendation details |

**Naming distinction:** `DesignRequest` uses `referenceImageUrl`, whereas `AppointmentModel` uses `designReferenceUrl`. Preserve the exact field names defined in their respective models.

For appointment records, use `designColour`, `designStyle`, `designReferenceUrl`, and `designNotes`.

---

## 4. Standardized Enumerations and Values

The following string values are defined in `models/enums.dart`.

| Constant | Accepted value | Meaning |
|---|---|---|
| `AppointmentStatus.pending` | `pending` | Appointment awaiting confirmation |
| `AppointmentStatus.confirmed` | `confirmed` | Appointment confirmed by the owner |
| `AppointmentStatus.completed` | `completed` | Appointment completed |
| `AppointmentStatus.cancelled` | `cancelled` | Appointment cancelled |
| `UserRole.customer` | `customer` | Customer account |
| `UserRole.owner` | `owner` | Salon owner account |
| `ServiceCategory.gel` | `gel` | Gel service |
| `ServiceCategory.extensions` | `extensions` | Nail extension service |
| `ServiceCategory.addon` | `addon` | Additional service |
| `ServiceCategory.removal` | `removal` | Nail product removal service |
| `ServiceCategory.henna` | `henna` | Henna service |
| `InventoryCategory.polish` | `polish` | Nail polish and gel products |
| `InventoryCategory.tips` | `tips` | Nail tips |
| `InventoryCategory.charms` | `charms` | Nail decorations and charms |
| `InventoryCategory.tools` | `tools` | Salon tools and supplies |
| `DepositStatus.pending` | `pending` | Deposit awaiting verification |
| `DepositStatus.verified` | `verified` | Deposit verified |
| `DepositStatus.forfeited` | `forfeited` | Deposit forfeited |

**Standardization rule:** Always use the predefined constants from `models/enums.dart` instead of introducing new spellings or capitalization variants.

---

## 5. Booking and Availability Terminology

| Term | Definition |
|---|---|
| Booking | A customer's request for a salon appointment |
| Selected Service | The service currently selected by the customer |
| Selected Date | The date chosen for an appointment |
| Selected Time | The time slot chosen for an appointment |
| Available Time Slot | A time slot that can be selected for booking |
| Booked Slot | A time slot occupied by an existing appointment |
| Closed Day | A weekday marked unavailable by the owner |
| Closed Period | A date range during which the salon is unavailable |
| Rescheduling | Changing an existing appointment's date or time |

The current availability provider uses:
- Weekdays: 7:00 pm, 8:00 pm and 9:00 pm.
- Weekends: 10:00 am to 6:00 pm, with hourly slots.

These are current application defaults, not permanent database values.

---

## 6. Additional Application Terminology

| Term | Definition |
|---|---|
| Deposit | Advance payment associated with an appointment |
| Deposit Receipt | Receipt filename associated with an appointment |
| Owner Note | Private note recorded by the salon owner for an appointment |
| Low Stock Alert | Condition triggered when stock reaches its minimum threshold |
| AI Assistant | Application feature that provides AI-powered assistance |
| Price Estimate | Estimated service price presented by the AI assistant |
| Mock Data | Sample data used during development and UI demonstration |
| Provider | State-management component responsible for application data and actions |

---

## 7. Data and Coding Standards

1. Use `camelCase` for all data field names.
2. Preserve the exact field names defined in the corresponding Dart models.
3. Use the correct data types, especially `double` for monetary values and `int` for quantities and durations.
4. Use nullable fields only where the model defines them as optional.
5. Use ISO 8601 strings when serializing `DateTime` values through `AppointmentModel.toMap()`.
6. Use the predefined constants in `models