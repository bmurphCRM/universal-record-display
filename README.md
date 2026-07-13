# Universal Record Display - Technical Documentation

## Overview

The **Universal Record Display** is a configurable Lightning Web Component (LWC) suite that provides a dynamic, themeable interface for viewing, searching, sorting, creating, and deleting Salesforce records for any SObject. It is designed for placement on Lightning App Pages, Record Pages, Home Pages, and Experience Cloud pages via App Builder with zero code changes required by administrators. - Vibe Coded by Brian Murphy with Agentforce Vibes

<img width="1663" height="650" alt="image" src="https://github.com/user-attachments/assets/a62c45ec-b98f-4b2b-ae24-2068bb36d129" /><br><br>
<img width="1606" height="630" alt="image" src="https://github.com/user-attachments/assets/493fa879-b8cf-4648-829f-733e1deef1da" />



---

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                  universalRecordDisplay (Parent)              │
│  ┌─────────────┐ ┌──────────────┐ ┌────────────────────┐    │
│  │  List View   │ │  Card View   │ │   Carousel View    │    │
│  │(universalRec │ │(universalRec │ │  (universalRecord  │    │
│  │  ordList)    │ │  ordCards)   │ │    Carousel)       │    │
│  └─────────────┘ └──────────────┘ └────────────────────┘    │
│                                                              │
│  ┌─────────────────────┐   ┌──────────────────────────┐     │
│  │ universalRecord      │   │       urdThemes           │     │
│  │ CreateModal          │   │   (Shared Service)        │     │
│  └─────────────────────┘   └──────────────────────────┘     │
└─────────────────────────────────────────────────────────────┘
                          │
                          ▼
┌─────────────────────────────────────────────────────────────┐
│         UniversalRecordDisplayController (Apex)              │
│  • getRecords()     • getFieldMetadata()                     │
│  • getCreateableFields()  • createRecord()  • deleteRecord() │
└─────────────────────────────────────────────────────────────┘
```

---

## Component Inventory

### 1. Apex Controller

| File | Purpose |
|------|---------|
| `UniversalRecordDisplayController.cls` | Server-side controller with dynamic SOQL, field metadata describe, record creation, and deletion |
| `UniversalRecordDisplayController.cls-meta.xml` | Apex class metadata (API v62.0) |
| `UniversalRecordDisplayControllerTest.cls` | Test class with 16 test methods and 251-record bulk coverage |
| `UniversalRecordDisplayControllerTest.cls-meta.xml` | Test class metadata (API v62.0) |

### 2. LWC Components

| Component | Type | Purpose |
|-----------|------|---------|
| `universalRecordDisplay` | Parent (Exposed) | Orchestrates toolbar, view switching, search, sort, pagination, delete confirmation |
| `universalRecordList` | Child | Table/list view with sortable columns, pill badges, inline edit/delete actions |
| `universalRecordCards` | Child | CSS Grid card layout with configurable columns and hover animations |
| `universalRecordCarousel` | Child | Single-record slide viewer with arrow navigation and dot indicators |
| `universalRecordCreateModal` | Child | Dynamic form modal for record creation based on field metadata |
| `urdThemes` | Service Module | Shared constants: 15 color themes and pill color palette |

---

## Design Properties (App Builder Configuration)

The parent component exposes the following properties for admin configuration:

| Property | Type | Required | Default | Description |
|----------|------|----------|---------|-------------|
| `objectApiName` | String | Yes | — | API name of the SObject (e.g., Account, Case, Custom__c) |
| `fields` | String | Yes | — | Comma-separated field API names to display |
| `defaultViewMode` | String | No | Card | Initial view: List, Card, or Carousel |
| `recordsPerPage` | Integer | No | 10 | Records per page (1-200) |
| `sortField` | String | No | — | Default sort field API name |
| `sortDirection` | String | No | ASC | ASC or DESC |
| `theme` | String | No | Ocean Blue | One of 15 predefined color themes |
| `primaryColorOverride` | String | No | — | Hex color override (e.g., #1565C0) |
| `secondaryColorOverride` | String | No | — | Hex color override |
| `accentColorOverride` | String | No | — | Hex color override |
| `textColorOverride` | String | No | — | Hex color override |
| `backgroundColorOverride` | String | No | — | Hex color override |
| `pillFields` | String | No | — | Comma-separated fields to render as colored pills |
| `showSearch` | Boolean | No | true | Toggle search bar visibility |
| `searchFields` | String | No | — | Comma-separated field API names to search on (e.g., Name,Email,Phone). Defaults to Name if blank. Only text-compatible fields are supported (String, TextArea, Email, Phone, URL, Picklist). |
| `cardsPerRow` | Integer | No | 5 | Number of cards per row in Card view (1-10) |
| `allowCreate` | Boolean | No | true | Show/hide the "New Record" button |
| `otherComments` | String | No | — | Admin-only metadata (not displayed in UI) |

---

## Color Themes

The component ships with 15 predefined color themes:

| Theme | Primary | Secondary | Accent |
|-------|---------|-----------|--------|
| Ocean Blue | #1565C0 | #E3F2FD | #0D47A1 |
| Sunset Orange | #E65100 | #FFF3E0 | #BF360C |
| Forest Green | #2E7D32 | #E8F5E9 | #1B5E20 |
| Royal Purple | #6A1B9A | #F3E5F5 | #4A148C |
| Cherry Red | #C62828 | #FFEBEE | #B71C1C |
| Midnight Dark | #263238 | #ECEFF1 | #37474F |
| Golden Amber | #FF8F00 | #FFF8E1 | #FF6F00 |
| Teal Breeze | #00695C | #E0F2F1 | #004D40 |
| Coral Pink | #AD1457 | #FCE4EC | #880E4F |
| Slate Gray | #455A64 | #ECEFF1 | #546E7A |
| Indigo Night | #283593 | #E8EAF6 | #1A237E |
| Lime Fresh | #558B2F | #F1F8E9 | #33691E |
| Espresso Brown | #4E342E | #EFEBE9 | #3E2723 |
| Cyan Wave | #0097A7 | #E0F7FA | #006064 |
| Rose Garden | #C2185B | #FCE4EC | #880E4F |

All themes can be further customized using the individual color override properties.

---

## Apex Controller Methods

### `getRecords()`

```apex
@AuraEnabled
public static RecordResult getRecords(
    String objectApiName,
    List<String> fields,
    String sortField,
    String sortDirection,
    String searchTerm,
    List<String> searchFields,
    Integer recordLimit,
    Integer offset
)
```

**Purpose:** Retrieves paginated records from any SObject with dynamic SOQL.

**Security:**
- `with sharing` enforcement
- `AccessLevel.USER_MODE` for all queries
- Field-level security validation via `isAccessible()` check
- Object name validated against `Schema.getGlobalDescribe()`
- Search fields validated for type safety (only text-compatible types allowed)
- SOQL injection prevention via `String.escapeSingleQuotes()` and bind variables

**Features:**
- Pagination via LIMIT/OFFSET
- Multi-field search filtering using LIKE with OR conditions across configured `searchFields`
- Falls back to Name field search when `searchFields` is empty/null
- Only searches text-compatible field types (String, TextArea, Email, Phone, URL, Picklist)
- Silently skips invalid or non-text fields in the search fields list
- Dynamic sort field and direction
- Auto-includes Id field
- Falls back to default sort if invalid field provided
- Caps recordLimit at 200

---

### `getFieldMetadata()`

```apex
@AuraEnabled(cacheable=true)
public static List<FieldDescriptor> getFieldMetadata(String objectApiName)
```

**Purpose:** Returns field metadata for dynamic UI rendering (labels, types, picklist values, reference targets).

**Returns:** List of `FieldDescriptor` objects with: `apiName`, `label`, `type`, `isCreateable`, `isUpdateable`, `isRequired`, `picklistValues`, `referenceTo`.

---

### `getCreateableFields()`

```apex
@AuraEnabled(cacheable=true)
public static List<FieldDescriptor> getCreateableFields(String objectApiName)
```

**Purpose:** Returns only fields where `isCreateable == true` for the create record form.

---

### `createRecord()`

```apex
@AuraEnabled
public static ActionResult createRecord(String objectApiName, Map<String, Object> fieldValues)
```

**Purpose:** Creates a new record with type-safe field value conversion.

**Type Handling:** Automatically converts string values to `Date`, `Datetime`, `Decimal`, `Integer`, or `Boolean` based on field type metadata.

---

### `deleteRecord()`

```apex
@AuraEnabled
public static ActionResult deleteRecord(Id recordId)
```

**Purpose:** Deletes a record by Id with USER_MODE access control.

---

## Data Types (Inner Classes)

| Class | Fields | Purpose |
|-------|--------|---------|
| `RecordResult` | `records`, `totalCount` | Paginated query response |
| `ActionResult` | `isSuccess`, `recordId`, `errorMessage` | DML operation response |
| `FieldDescriptor` | `apiName`, `label`, `type`, `isCreateable`, `isUpdateable`, `isRequired`, `picklistValues`, `referenceTo` | Field metadata for UI |
| `PicklistOption` | `label`, `value` | Picklist entry for comboboxes |

---

## View Modes

### List View

- Responsive HTML table with sortable column headers
- Click column header to sort (toggles ASC/DESC)
- Per-row Edit and Delete action buttons
- Pill badges for configured fields
- Mobile-responsive: collapses to card-style on small screens
- ARIA grid roles for accessibility

### Card View

- CSS Grid layout with configurable `cardsPerRow`
- Gradient header with record title (first field value)
- Field label/value pairs in card body
- Hover: lift animation + shadow + border highlight
- Responsive breakpoints: 3 cols at 1024px, 2 at 768px, 1 at 480px
- Focus outline for keyboard navigation

### Carousel View

- Single-record slide with full field display
- Previous/Next arrow buttons (disabled at bounds)
- Dot indicator navigation (max 20 dots)
- Two-column grid layout for fields in the slide body
- Click slide to navigate to record detail page

---

## Features

### Search

- Debounced text input (300ms delay)
- Configurable search fields via the `searchFields` property (comma-separated API names)
- Searches across multiple fields using OR conditions (e.g., `Name LIKE '%term%' OR Email LIKE '%term%'`)
- Falls back to Name field search when no search fields are configured
- Only text-compatible field types are searchable: String, TextArea, Email, Phone, URL, Picklist
- Invalid or non-text fields in the search list are silently ignored
- Resets pagination on new search

### Sorting

- Combobox for field selection
- Toggle button for ASC/DESC direction
- List view column headers are also sortable

### Pagination

- "Load More" button appends next page of results
- Configurable page size (1-200 records)
- Displays total record count in toolbar

### Record Creation

- Modal dialog with dynamic form fields
- Supports: text, number, date, datetime, checkbox, picklist, textarea, email, phone, URL
- Field validation with `reportValidity()`
- Required field enforcement
- Success toast and automatic list refresh

### Record Deletion

- Confirmation modal before delete
- Success/error toast notifications
- Automatic list refresh after deletion

### Theming

- 15 predefined color themes via CSS custom properties
- 5 individual color overrides for full customization
- CSS variables: `--urd-primary`, `--urd-secondary`, `--urd-accent`, `--urd-text`, `--urd-background`
- All child components inherit theme from parent

### Pill Badges

- Fields configured as "pill fields" render values as colored badges
- Consistent color assignment per unique value
- 15-color rotating palette

---

## Security Considerations

| Layer | Protection |
|-------|-----------|
| Apex sharing | `with sharing` keyword enforces record-level security |
| Query mode | `AccessLevel.USER_MODE` respects FLS and CRUD |
| Object validation | Checked against `Schema.getGlobalDescribe()` |
| Field validation | Only accessible fields included via `isAccessible()` |
| Create validation | Only createable fields accepted via `isCreateable()` |
| SOQL injection | `String.escapeSingleQuotes()` + bind variables |
| XSS | LWC framework auto-escapes template expressions |

---

## Test Coverage

The test class `UniversalRecordDisplayControllerTest` provides 20 test methods:

| Test Method | Scenario |
|-------------|----------|
| `shouldReturnRecords_WhenValidObjectAndFields` | Happy path with pagination |
| `shouldReturnRecords_WhenSearchTermProvided` | Name field LIKE search (default fallback) |
| `shouldReturnRecords_WhenDescSortDirection` | DESC sort ordering |
| `shouldHandlePagination_WhenOffsetProvided` | Multi-page verification |
| `shouldThrowException_WhenInvalidObjectName` | Invalid SObject handling |
| `shouldThrowException_WhenBlankObjectName` | Blank input validation |
| `shouldReturnEmptyList_WhenNoValidFields` | No accessible fields |
| `shouldReturnFieldMetadata_WhenValidObject` | Metadata describe |
| `shouldReturnPicklistValues_WhenPicklistField` | Picklist options |
| `shouldReturnOnlyCreateableFields_WhenCalled` | Createable filter |
| `shouldCreateRecord_WhenValidFieldValues` | DML insert |
| `shouldSkipNonCreateableFields_WhenCreatingRecord` | Non-createable skip |
| `shouldSkipInvalidFields_WhenCreatingRecord` | Invalid field skip |
| `shouldDeleteRecord_WhenValidId` | DML delete |
| `shouldThrowException_WhenDeletingInvalidId` | Invalid Id handling |
| `shouldHandleLargeLimit_WhenExceedsMax` | Limit cap enforcement |
| `shouldDefaultSort_WhenInvalidSortFieldProvided` | Sort fallback |
| `shouldReturnFieldMetadata_WhenInvalidObjectThrows` | Invalid object for metadata |
| `shouldSearchMultipleFields_WhenSearchFieldsProvided` | Multi-field search (Name + Phone) |
| `shouldDefaultToName_WhenSearchFieldsEmpty` | Empty searchFields falls back to Name |
| `shouldIgnoreInvalidSearchFields` | Invalid fields silently skipped |
| `shouldSearchPicklistField_WhenInSearchFields` | Picklist field search (Industry) |
| `shouldBulkProcessRecords_When251Records` | Bulk (251 records) processing |

**Test Data:** Uses `@TestSetup` with 251 Account records to cross the trigger batch boundary.

---

## Supported Targets

```xml
<targets>
    <target>lightning__AppPage</target>
    <target>lightning__RecordPage</target>
    <target>lightning__HomePage</target>
    <target>lightningCommunity__Page</target>
</targets>
```

---

## Deployment

### Deploy to Org

```bash
sf project deploy start --source-dir force-app --target-org <alias>
```

### Run Tests

```bash
sf apex run test --class-names UniversalRecordDisplayControllerTest \
  --result-format human --code-coverage --target-org <alias>
```

### Preview Locally

```bash
sf lightning dev app --target-org <alias>
```

---

## File Structure

```
force-app/main/default/
├── classes/
│   ├── UniversalRecordDisplayController.cls
│   ├── UniversalRecordDisplayController.cls-meta.xml
│   ├── UniversalRecordDisplayControllerTest.cls
│   └── UniversalRecordDisplayControllerTest.cls-meta.xml
└── lwc/
    ├── universalRecordDisplay/
    │   ├── universalRecordDisplay.js
    │   ├── universalRecordDisplay.html
    │   ├── universalRecordDisplay.css
    │   └── universalRecordDisplay.js-meta.xml
    ├── universalRecordList/
    │   ├── universalRecordList.js
    │   ├── universalRecordList.html
    │   ├── universalRecordList.css
    │   └── universalRecordList.js-meta.xml
    ├── universalRecordCards/
    │   ├── universalRecordCards.js
    │   ├── universalRecordCards.html
    │   ├── universalRecordCards.css
    │   └── universalRecordCards.js-meta.xml
    ├── universalRecordCarousel/
    │   ├── universalRecordCarousel.js
    │   ├── universalRecordCarousel.html
    │   ├── universalRecordCarousel.css
    │   └── universalRecordCarousel.js-meta.xml
    ├── universalRecordCreateModal/
    │   ├── universalRecordCreateModal.js
    │   ├── universalRecordCreateModal.html
    │   ├── universalRecordCreateModal.css
    │   └── universalRecordCreateModal.js-meta.xml
    └── urdThemes/
        ├── urdThemes.js
        └── urdThemes.js-meta.xml
```

---

## Usage Examples

### Example 1: Account Overview on Home Page

| Property | Value |
|----------|-------|
| Object API Name | `Account` |
| Fields | `Name,Industry,Type,Phone,AnnualRevenue` |
| Default View Mode | Card |
| Theme | Ocean Blue |
| Pill Fields | `Industry,Type` |
| Search Fields | `Name,Phone,Industry` |
| Cards Per Row | 4 |
| Records Per Page | 20 |

### Example 2: Case Queue in List View

| Property | Value |
|----------|-------|
| Object API Name | `Case` |
| Fields | `CaseNumber,Subject,Status,Priority,CreatedDate` |
| Default View Mode | List |
| Theme | Cherry Red |
| Pill Fields | `Status,Priority` |
| Search Fields | `Subject,CaseNumber,Status` |
| Sort Field | `CreatedDate` |
| Sort Direction | DESC |

### Example 3: Custom Object Carousel

| Property | Value |
|----------|-------|
| Object API Name | `Project__c` |
| Fields | `Name,Status__c,Due_Date__c,Owner__c` |
| Default View Mode | Carousel |
| Theme | Forest Green |
| Pill Fields | `Status__c` |
| Allow Create | true |

---

*Document generated: July 2026*
*API Version: 62.0*
*Platform: Salesforce Lightning Experience*
