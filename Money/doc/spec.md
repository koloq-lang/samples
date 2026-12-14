# Money Specification

An application for personal finance management built with **Koloq** and its standard **TUI** (`std/tui` & `std/term`) framework.

---

## 1. Executive Summary & Features

Money is a retro-styled, keyboard-driven, CUA-compliant Terminal User Interface (TUI) application for comprehensive personal financial tracking.

### Core Features
* **Multi-Account Management:** Checking, savings, credit cards, cash, and investments.
* **Multi-Currency Support:** Definable currencies with symbols, precision, and account-specific currency assignment.
* **In-Account Transaction Reconciliation:** Direct operation clearing/reconciliation from the standard account view with dual balance display (Total balance vs. Reconciled balance) and spacebar toggling.
* **Scheduled & Recurring Transactions:** Support for scheduled future transactions with customizable frequencies (Monthly, Quarterly, Annual, or custom intervals of $X$ months), specific day-of-month scheduling, and automated or manual posting upon due date.
* **Internationalization (i18n):** Complete localized string catalog based on hierarchical `text-id` identifiers, with catalogs for English (`en`), French (`fr`), Spanish (`es`), Italian (`it`) and German (`de`).
* **MDI Desktop Environment:** A text-mode desktop with movable, resizable, overlapping, minimizable, maximizable, and tileable/cascadable windows with drop shadows.
* **Single-File Storage:** All accounts, transactions, scheduled operations, budgets, categories, and settings are stored in an atomic single-file format (`.money` / JSON).
* **Budgeting & Envelopes:** Monthly and yearly category budgets with progress tracking.
* **Customizable Categories:** User-defined categories with icons, colors, and hierarchical grouping.
* **Reports & Financial Analytics:** Visual breakdowns, charts, and summary reports.
* **Zero-Flicker Differential Blitting:** High-efficiency ANSI terminal rendering powered by `tui.Terminal` and in-memory double buffering.

---

## 2. Technical Architecture & Design

### 2.1 Technology Stack
* **Language:** Koloq (`.kq`)
* **Core Libraries:**
  * `tui`: Buffer manipulation, constraint layouts, widgets, windows, desktop management.
  * `term`: Raw keyboard input, ANSI escape sequences, color palettes, terminal dimensions.
  * `encoding.json`: Serialization and deserialization of the document model and localization files.
  * `datetime`: Timestamps, calendar math, transaction date calculation, recurrence propagation.
  * `decimal` / `math`: Financial calculations avoiding floating-point precision issues.
  * `fs` / `path`: File system interactions, atomic file saving, and configuration storage.

### 2.2 Storage Model (Single File Format)
All user data is stored in a structured JSON file with the default extension `.money` (e.g. `personal.money`):

```json
{
  "format": "money",
  "version": 1,
  "metadata": {
    "title": "My Personal Finances",
    "created_at": "2026-10-08T08:00:00Z",
    "updated_at": "2026-10-08T09:30:00Z",
    "base_currency": "EUR",
    "language": "fr"
  },
  "currencies": [
    { "code": "EUR", "name": "Euro", "symbol": "€", "decimals": 2 },
    { "code": "USD", "name": "US Dollar", "symbol": "$", "decimals": 2 },
    { "code": "CHF", "name": "Swiss Franc", "symbol": "CHF", "decimals": 2 }
  ],
  "categories": [
    { "id": "cat_salary", "name": "Salary", "kind": "INCOME", "icon": "💼", "color": "green", "description": "Primary wages" },
    { "id": "cat_groceries", "name": "Groceries", "kind": "EXPENSE", "icon": "🛒", "color": "yellow", "description": "Supermarket food" },
    { "id": "cat_rent", "name": "Rent & Housing", "kind": "EXPENSE", "icon": "🏠", "color": "blue", "description": "Monthly rent and utilities" },
    { "id": "cat_insurance", "name": "Insurance", "kind": "EXPENSE", "icon": "🛡️", "color": "cyan", "description": "Annual insurance policies" },
    { "id": "cat_transfer", "name": "Transfer", "kind": "TRANSFER", "icon": "🔁", "color": "cyan", "description": "Inter-account transfers" }
  ],
  "accounts": [
    {
      "id": "acc_chk_01",
      "name": "Main Checking",
      "type": "CHECKING",
      "currency": "EUR",
      "icon": "💳",
      "color": "cyan",
      "description": "Daily expenses account",
      "initial_balance": 1500.00,
      "opening_date": "2026-01-01"
    },
    {
      "id": "acc_sav_01",
      "name": "Emergency Savings",
      "type": "SAVINGS",
      "currency": "EUR",
      "icon": "🏦",
      "color": "green",
      "description": "High-yield savings",
      "initial_balance": 10000.00,
      "opening_date": "2025-06-15"
    }
  ],
  "transactions": [
    {
      "id": "tx_001",
      "account_id": "acc_chk_01",
      "date": "2026-10-01",
      "payee": "Employer Inc",
      "description": "Monthly salary",
      "category_id": "cat_salary",
      "amount": 3200.00,
      "kind": "INCOME",
      "reconciled": true,
      "transfer_account_id": ""
    },
    {
      "id": "tx_002",
      "account_id": "acc_chk_01",
      "date": "2026-10-03",
      "payee": "Supermarket Bio",
      "description": "Weekly food grocery",
      "category_id": "cat_groceries",
      "amount": -142.50,
      "kind": "EXPENSE",
      "reconciled": false,
      "transfer_account_id": ""
    }
  ],
  "scheduled_transactions": [
    {
      "id": "sch_001",
      "account_id": "acc_chk_01",
      "payee": "Landlord Corp",
      "description": "Monthly rent",
      "category_id": "cat_rent",
      "amount": -950.00,
      "kind": "EXPENSE",
      "start_date": "2026-01-05",
      "recurrence_type": "MONTHLY",
      "recurrence_interval": 1,
      "day_of_month": 5,
      "next_due_date": "2026-11-05",
      "end_date": "",
      "auto_post": false
    },
    {
      "id": "sch_002",
      "account_id": "acc_chk_01",
      "payee": "Assurances Mutuelle",
      "description": "Quarterly car insurance",
      "category_id": "cat_insurance",
      "amount": -180.00,
      "kind": "EXPENSE",
      "start_date": "2026-01-10",
      "recurrence_type": "QUARTERLY",
      "recurrence_interval": 3,
      "day_of_month": 10,
      "next_due_date": "2026-10-10",
      "end_date": "",
      "auto_post": false
    }
  ],
  "budgets": [
    {
      "id": "bgt_001",
      "category_id": "cat_groceries",
      "period": "MONTHLY",
      "amount_limit": 600.00,
      "alert_threshold_percent": 80
    }
  ],
  "reports": [
    {
      "id": "rep_001",
      "name": "Monthly Expenses Breakdown",
      "type": "EXPENSE_BY_CATEGORY",
      "period": "CURRENT_MONTH"
    }
  ]
}
```

---

## 3. Internationalization (i18n) Model

The application uses external catalogs of translations, one per language, shipped as resources of the package (`resources/locale/<lang>.json`: en, fr, es, it, de). They are read with the standard `resources` module and loaded with `i18n.load_resource(loc, "money", "locale/<lang>.json")`, wherever `koloq` or a deployment put them — never through a path guessed from the current directory.

### 3.1 Text-ID Hierarchy
Every UI label, menu item, dialog title, error, and button maps to a normalized string ID:
* `menu.<menu>.<action>` (e.g. `menu.file.open`, `menu.tools.accounts`, `menu.tools.scheduled`)
* `status.<field>` (e.g. `status.account`, `status.currency`, `status.language`)
* `window.<window_name>.title` (e.g. `window.accounts.title`, `window.scheduled.title`)
* `table.<column_name>` (e.g. `table.date`, `table.amount`, `table.balance`, `table.reconciled`)
* `form.<field_name>` (e.g. `form.account.name`, `form.transaction.amount`, `form.scheduled.recurrence`)
* `btn.<action>` (e.g. `btn.save`, `btn.cancel`, `btn.delete`, `btn.reconcile`, `btn.post_now`)
* `dialog.<name>.*` (e.g. `dialog.confirm_delete.title`, `dialog.confirm_delete.message`)

### 3.2 Translation Format Example
```json
{
  "app.title": { "en": "Money - Personal Finance", "fr": "Money - Gestion de Comptes" },
  "menu.file": { "en": "File", "fr": "Fichier" },
  "menu.file.new": { "en": "New File", "fr": "Nouveau fichier" },
  "menu.file.open": { "en": "Open File...", "fr": "Ouvrir un fichier..." },
  "menu.file.save": { "en": "Save File", "fr": "Enregistrer" },
  "menu.file.close": { "en": "Close File", "fr": "Fermer le fichier" },
  "menu.file.exit": { "en": "Exit", "fr": "Quitter" },
  "menu.edit": { "en": "Edit", "fr": "Édition" },
  "menu.view": { "en": "View", "fr": "Affichage" },
  "menu.view.cascade": { "en": "Cascade", "fr": "Cascade" },
  "menu.view.tile": { "en": "Tile", "fr": "Mosaïque" },
  "menu.tools": { "en": "Tools", "fr": "Outils" },
  "menu.tools.accounts": { "en": "Bank Accounts", "fr": "Comptes bancaires" },
  "menu.tools.categories": { "en": "Categories", "fr": "Catégories" },
  "menu.tools.scheduled": { "en": "Scheduled Transactions", "fr": "Opérations planifiées" },
  "menu.tools.reports": { "en": "Reports", "fr": "Rapports" },
  "menu.tools.budgets": { "en": "Budgets", "fr": "Budgets" },
  "menu.tools.languages": { "en": "Languages", "fr": "Langues" },
  "menu.tools.currencies": { "en": "Currencies", "fr": "Devises" },
  "menu.help": { "en": "Help", "fr": "Aide" },
  "menu.help.about": { "en": "About", "fr": "À propos" },
  "status.account": { "en": "Account", "fr": "Compte" },
  "status.currency": { "en": "Currency", "fr": "Devise" },
  "status.language": { "en": "Language", "fr": "Langue" },
  "account.balance.total": { "en": "Total Balance", "fr": "Solde réel" },
  "account.balance.reconciled": { "en": "Reconciled Balance", "fr": "Solde pointé" },
  "account.balance.pending": { "en": "Pending", "fr": "En cours" },
  "reconcile.toggle": { "en": "Toggle Cleared [Space]", "fr": "Pointer/Dépointer [Espace]" },
  "btn.save": { "en": "Save", "fr": "Enregistrer" },
  "btn.cancel": { "en": "Cancel", "fr": "Annuler" },
  "btn.delete": { "en": "Delete", "fr": "Supprimer" },
  "btn.new": { "en": "New", "fr": "Nouveau" },
  "btn.edit": { "en": "Edit", "fr": "Modifier" },
  "btn.post_now": { "en": "Post to Account", "fr": "Insérer dans le compte" }
}
```

---

## 4. MDI Desktop Specification

The interface follows the CUA standard:
```
+--[ MenuBar: File  Edit  View  Tools  Help ]--------------------------------+
|                                                                            |
|  +--[ Account: Main Checking ]------------------------------------------+  |
|  | Total Balance: 4,557.50 € | Cleared: 4,700.00 € | Pending: -142.50 € |  |
|  +----------------------------------------------------------------------+  |
|  | [C]  | Date       | Payee / Label      | Category    | Amount        |  |
|  | [✓]  | 2026-10-01 | Employer Inc       | Salary      | +3,200.00 €   |░░|
|  | [ ]  | 2026-10-03 | Supermarket Bio    | Groceries   |   -142.50 €   |░░|
|  +----------------------------------------------------------------------+░░|
|    ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░|
|                                                                            |
+--[ Status: Main Checking | EUR (€) | EN | F1 Help | F10 Menu | Space Clear]+
```

### 4.1 Menu Bar Hierarchy
* **`[F]ile`**:
  * `[N]ew file`: Creates a blank financial document.
  * `[O]pen file`: Opens an existing `.money` file.
  * `[C]lose file`: Closes the current document (prompts to save if dirty).
  * `[S]ave file`: Writes the document atomically to disk.
  * `[E]xit`: Restores terminal mode and terminates Money.
* **`[E]dit`**:
  * `[C]ut`: Cut text in focused input widget.
  * `c[O]py`: Copy text in focused input widget.
  * `[P]aste`: Paste text from clipboard.
* **`[V]iew`**:
  * `[C]ascade`: Arrange open windows in a stepped overlapping cascade.
  * `[T]ile`: Tile open windows horizontally / vertically without overlap.
* **`[T]ools`**:
  * `[B]ank accounts`: Opens the Account Management window.
  * `[C]ategories`: Opens the Category Management window.
  * `[P]lanned / Scheduled transactions`: Opens the Scheduled Transactions window.
  * `[R]eports`: Opens the Financial Reports window.
  * `B[u]dgets`: Opens the Budget Tracking window.
  * `[L]anguages`: Opens the Language Selection window.
  * `C[u]rrencies`: Opens the Currency Management window.
* **`[H]elp`**:
  * `[A]bout`: Displays version, author, and Koloq runtime information.

### 4.2 Status Bar
Always visible at the bottom row of the screen:
* **Active Account:** e.g. `Acc: Main Checking`
* **Active Currency:** e.g. `Cur: EUR (€)`
* **Active Language:** e.g. `Lang: EN`
* **Due Alerts:** e.g. `[2 due!]` when scheduled transactions require posting.
* **Quick Key Indicators:** `F1 Help | F10 Menu | Tab Window | Space Reconcile | Alt+X Quit`

---

## 5. Domain Models & Data Structures

### 5.1 Currency
| Field | Type | Description |
|---|---|---|
| `code` | `string` | ISO 4217 code (e.g. `"EUR"`, `"USD"`, `"GBP"`) |
| `name` | `string` | Full currency name (e.g. `"Euro"`) |
| `symbol` | `string` | Display symbol (e.g. `"€"`, `"$"`, `"£"`) |
| `decimals` | `int32` | Number of decimal places (default: 2) |
| `description` | `string` | Optional notes |

### 5.2 Category
| Field | Type | Description |
|---|---|---|
| `id` | `string` | Unique identifier (e.g. `"cat_01"`) |
| `name` | `string` | Display name (e.g. `"Groceries"`) |
| `kind` | `string` | `"INCOME"`, `"EXPENSE"`, or `"TRANSFER"` |
| `icon` | `string` | Unicode icon or symbol (e.g. `"🛒"`, `"💼"`) |
| `color` | `string` | ANSI / RGB color name for UI highlights |
| `description` | `string` | Detailed category scope |

### 5.3 Bank Account
| Field | Type | Description |
|---|---|---|
| `id` | `string` | Unique identifier (e.g. `"acc_01"`) |
| `name` | `string` | Account label (e.g. `"Main Checking"`) |
| `type` | `string` | `"CHECKING"`, `"SAVINGS"`, `"CREDIT_CARD"`, `"CASH"`, `"INVESTMENT"` |
| `icon` | `string` | Visual glyph (e.g. `"💳"`, `"🏦"`, `"💰"`) |
| `color` | `string` | Color style identifier |
| `currency` | `string` | Currency code referencing an existing Currency |
| `initial_balance` | `float64` | Starting balance at account opening |
| `opening_date` | `string` | Date formatted as `"YYYY-MM-DD"` |
| `description` | `string` | Account notes or IBAN reference |

### 5.4 Transaction
| Field | Type | Description |
|---|---|---|
| `id` | `string` | Unique identifier (e.g. `"tx_001"`) |
| `account_id` | `string` | Foreign key referencing Bank Account |
| `date` | `string` | Transaction date `"YYYY-MM-DD"` |
| `payee` | `string` | Payee / third party / vendor |
| `description` | `string` | Memo or note |
| `category_id` | `string` | Foreign key referencing Category |
| `amount` | `float64` | Signed amount (- for expense, + for income) |
| `kind` | `string` | `"EXPENSE"`, `"INCOME"`, or `"TRANSFER"` |
| `reconciled` | `bool` | **Reconciliation flag:** `true` = cleared, `false` = pending |
| `transfer_account_id`| `string` | Optional counterpart account ID for transfers |

### 5.5 Scheduled Transaction (Planned / Recurring Operation)
| Field | Type | Description |
|---|---|---|
| `id` | `string` | Unique identifier (e.g. `"sch_001"`) |
| `account_id` | `string` | Target bank account |
| `payee` | `string` | Payee / vendor |
| `description` | `string` | Memo / note |
| `category_id` | `string` | Associated category |
| `amount` | `float64` | Signed amount |
| `kind` | `string` | `"EXPENSE"`, `"INCOME"`, or `"TRANSFER"` |
| `start_date` | `string` | Initial scheduling date `"YYYY-MM-DD"` |
| `recurrence_type` | `string` | `"MONTHLY"`, `"QUARTERLY"`, `"ANNUAL"`, or `"CUSTOM_MONTHS"` |
| `recurrence_interval`| `int32`| Number of months between occurrences (e.g. 1, 3, 12, or $X$) |
| `day_of_month` | `int32` | Day of recurrence execution (1 to 31, or 0 for same day as start date) |
| `next_due_date`| `string` | Calculated next occurrence date `"YYYY-MM-DD"` |
| `end_date` | `string` | Optional termination date |
| `auto_post` | `bool` | Automatically generate transaction upon reaching due date |

### 5.6 Budget
| Field | Type | Description |
|---|---|---|
| `id` | `string` | Unique identifier |
| `category_id` | `string` | Category associated with the budget limit |
| `period` | `string` | `"MONTHLY"` or `"YEARLY"` |
| `amount_limit` | `float64` | Maximum spending target |
| `alert_threshold_percent`| `int32`| Percentage at which warning is highlighted (e.g. 80%) |

### 5.7 Report
| Field | Type | Description |
|---|---|---|
| `id` | `string` | Unique identifier |
| `name` | `string` | Report name |
| `type` | `string` | `"EXPENSE_BY_CATEGORY"`, `"INCOME_VS_EXPENSE"`, `"ACCOUNT_BALANCE_TREND"` |
| `period` | `string` | `"CURRENT_MONTH"`, `"LAST_MONTH"`, `"CURRENT_YEAR"`, `"CUSTOM"` |

---

## 6. Window Catalog & UI Interactions

### 6.1 Window 1: Bank Accounts Manager
* **View:** Multi-column `tui.Table` with headers: `Icon | Name | Type | Currency | Current Balance | Reconciled Balance | Opening Date`.
* **Controls:**
  * `[ New ]`: Opens Account Creation Form dialog.
  * `[ Edit ]`: Opens Account Edit Form dialog for highlighted row.
  * `[ Delete ]`: Opens confirmation dialog (rejects if transactions exist or offers cascade delete).
  * `[ Open Account (Enter) ]`: Opens Window 2 focused on this account.

### 6.2 Window 2: Account Details, Ledger & Reconciliation
*Integrated view combining transaction management and bank reconciliation directly in the account window.*
* **Top Metric Bar (financial summary header):**
  * **Total Balance:** Initial balance + all transactions to date.
  * **Reconciled Balance:** Initial balance + reconciled transactions only (matching bank statement).
  * **Pending Difference:** Difference between Total and Reconciled balance.
* **Ledger Table:**
  * Columns: `[Cleared] | Date | Payee / Label | Category | Debit (-) | Credit (+) | Running Balance`.
  * Visual reconciliation indicator: `[✓]` (bold green) if reconciled, `[ ]` (dim gray) if unreconciled.
* **Reconciliation Controls:**
  * **`[Space]`:** Instant toggle of the `reconciled` status on the active transaction row. Immediately updates the *Reconciled Balance* and *Pending* metrics in the header without flicker.
  * **`[P]`:** Reconcile all transactions up to the selected date.
  * **`[F]`:** Filter toggle: Show All transactions vs. Show Unreconciled only.
* **Standard Transaction Controls:**
  * `[ New Transaction (Ins/N) ]`: Opens Transaction Dialog.
  * `[ Edit (E) ]`: Edits selected transaction.
  * `[ Delete (Del/D) ]`: Deletes selected transaction with confirmation.

### 6.3 Window 3: Scheduled Transactions Manager
* **View:** `tui.Table` with columns: `Next Due | Payee / Label | Account | Amount | Frequency (Interval) | Auto-Post`.
* **Recurrence Badges:** `Monthly (1 m)`, `Quarterly (3 m)`, `Annual (12 m)`, `Every X months`.
* **Controls:**
  * `[ New Schedule ]`: Modal form:
    * Label, Payee, Target account, Category, Amount.
    * Start date.
    * Recurrence type (`Monthly`, `Quarterly`, `Annual`, `Custom`).
    * Interval in months ($X$).
    * Day of the month (e.g. the 5th of each month).
    * Optional end date.
  * `[ Post to Account (Enter / Space) ]`: Converts the due occurrence into an actual account transaction and advances `next_due_date` by the recurrence interval.
  * `[ Edit ]` / `[ Delete ]`: Edit recurrence rules.

### 6.4 Window 4: Category Manager
* **View:** `tui.Table` with columns: `Icon | Name | Type (Expense/Income/Transfer) | Color | Description`.
* **Controls:**
  * `[ New Category ]`: Modal form (`Name`, `Type`, `Icon`, `Color`, `Description`).
  * `[ Edit ]` / `[ Delete ]`: Update or remove with integrity check.

### 6.5 Window 5: Currency Manager
* **View:** `tui.Table` with columns: `ISO Code | Symbol | Name | Decimals | Description`.
* **Controls:**
  * `[ Add ]`: Modal form to define a new currency.
  * `[ Edit ]` / `[ Delete ]`: Update or delete non-referenced currencies.

### 6.6 Window 6: Language Selection
* **View:** `tui.Table` or `tui.ListWidget` listing available languages:
  * `[EN] English`
  * `[FR] Français (French)`
  * `[ES] Español (Spanish)`
  * `[IT] Italiano (Italian)`
  * `[DE] Deutsch (German)`
* **Controls:**
  * `[ Select ]`: Instantly re-renders all active windows, menus, and status line in the selected language.

### 6.7 Window 7: Budgeting & Envelopes
* **View:** `tui.Table` + Visual Progress Bars (`tui.ProgressBar`):
  * Columns: `Category | Budgeted | Spent | Remaining | Progress (%)`.
  * Highlight color: Green (<75%), Yellow (75-99%), Red (>=100%).
* **Controls:**
  * `[ New Budget ]`: Select category, period, and amount limit.
  * `[ Edit ]` / `[ Delete ]`: Adjust thresholds.

### 6.8 Window 8: Financial Reports & Analytics
* **View:**
  * Split pane with Report list on the left and visual chart (`tui.BarChart` or tabular summary) on the right.
  * Summary cards: Total Assets, Total Monthly Income, Total Monthly Expenses, Net Savings Rate.
* **Controls:**
  * `[ Period ]`: Select Month / Year.
  * `[ Export ]`: Export report to plain text or CSV.

---

## 7. Modal Dialogs & Forms Design

All forms (Account, Transaction, Scheduled Operation, Category, Currency, Budget) use consistent modal dialog patterns:
* Centered on screen over a darkened backdrop.
* Framed with `term.BorderStyle.ROUNDED`.
* Built using `tui.FocusManager` ensuring fluid cycling with `Tab` / `Shift-Tab`:
  * `TextInput`: Single-line fields (Name, Amount, Date, Payee, Interval).
  * `RadioGroup` / `Checkbox`: Type selection, recurrence intervals, and flags.
  * Buttons: `[ Save ]` (Enter) and `[ Cancel ]` (Escape).
* Field validation: Red error label beneath invalid inputs (e.g. malformed date, non-numeric amount).

---

## 8. Global Keyboard & Mouse Map

| Key | Context | Action |
|---|---|---|
| `F10` or `Alt+F/E/V/T/H` | Global | Focus / activate Menu Bar |
| `Tab` / `F6` | Global | Cycle to next window |
| `Shift-Tab` | Global | Cycle to previous window |
| `F4` / `C` | Global | Cascade all open windows |
| `F5` / `M` | Global | Tile all open windows |
| `Alt+F3` / `Ctrl+W` | Active Window | Close window |
| `Alt+X` / `Q` | Global | Exit application |
| `↑` / `↓` | Table / List | Navigate rows |
| `Enter` / `E` | Table | Open account / Edit highlighted row |
| `Ins` / `N` | Table | Add new entry |
| `Del` / `D` | Table | Delete highlighted entry |
| **`Space`** | **Account Ledger** | **Toggle reconciled (cleared) status immediately** |
| `F` | Account Ledger | Toggle filter (All vs Unreconciled only) |
| `Mouse Left Click` | Global | Focus window, select menu item, click button |
| `Mouse Drag` | Window Header | Move window |

---

## 9. Project Directory & Source Tree Layout

```
Money/
├── doc/
│   └── spec.md                  # This complete specification
├── resources/                   # Read-only resources of the package (koloq [resources])
│   ├── locale/<lang>.json       # Translation catalogs (en, fr, es, it, de)
│   └── default_wallet.money       # Seed data template for new users
├── src/
│   └── money/
│       ├── main.kq              # Program entry point & app lifecycle loop
│       ├── types.kq             # Enums & fundamental value types
│       ├── model.kq             # Domain entities (Account, Tx, Scheduled, Category, etc.)
│       ├── store.kq             # Document repository, JSON serialization & queries
│       ├── i18n.kq              # Translation manager & string resolver
│       ├── ui_desktop.kq        # MenuBar, StatusLine, MDI Desktop coordinator
│       ├── dialogs.kq           # Generic Modal Dialog & Form controls
│       ├── win_accounts.kq      # Bank Accounts Window & Form
│       ├── win_transactions.kq  # Account Details, Ledger & Reconciliation Window
│       ├── win_scheduled.kq     # Scheduled & Recurring Transactions Window & Form
│       ├── win_categories.kq    # Category Window
│       ├── win_currencies.kq    # Currency Window
│       ├── win_languages.kq     # Language Switcher Window
│       ├── win_budgets.kq       # Budget Tracker Window
│       └── win_reports.kq       # Financial Reports Window
└── bin/
    └── money.kqx              # Compiled standalone executable
```

---

## 10. Verification Checklist

1. **Compilation Validation:** Compile using `koloq compile src/money/ --kqx bin/money.kqx` without warnings or syntax errors.
2. **Reconciliation Check:** Toggle transactions in the account view using Spacebar; verify that `Reconciled Balance` and `Pending` update immediately in the header metrics.
3. **Scheduled Transactions Recurrence Check:** Verify that planned operations calculate correct next due dates (monthly, quarterly, annual, custom $X$ months) and can be posted to the account ledger seamlessly.
4. **Single-File Round-Trip Testing:** Save document to disk, reload, verify byte/JSON integrity of all accounts, transactions, scheduled transactions, and balances.
5. **i18n Switching Verification:** Dynamically change active language from FR to EN; verify that all menus, status lines, headers, and dialogs update immediately without restart.
6. **Window Management Conformance:** Verify that windows can be cascaded, tiled, dragged, focused, and closed cleanly without memory leaks or buffer artifacts.
7. **Double-Buffering & Zero Flicker:** Verify smooth rendering on fast key repeats and technical resizes.

---

## 11. Components

### UI Foundations & i18n Engine
* Raw terminal event loop and interactive retro desktop shell with zero-flicker double-buffered rendering.
* `i18n.kq`: dynamic string resolver and language state holder, over the catalogs in `resources/locale/`.
* `ui_desktop.kq`: MenuBar (`File`, `Edit`, `View`, `Tools`, `Help`) with hotkeys, and bottom StatusLine (`Account`, `Currency`, `Language`, `Keyhints`).
* `main.kq`: main event loop using `term.enable_raw_mode()` and `tui.Terminal` with ANSI blitting.

### MDI Window Shell
* Every application window can be opened from the menus and supports full MDI window management: open via the *Tools* menu, Close (`Alt+F3`), Focus cycle (`Tab`/`F6`), Cascade (`F4`), Tile (`F5`), Bring to front on click.
* `win_about.kq`: modal dialog displaying version and Koloq information.

### Domain Model & Single-File Store
* In-memory document repository with atomic read/write support for `.money` files.
* `model.kq`: strongly typed structures for `Account`, `Transaction`, `ScheduledTransaction`, `Category`, `Currency`, `Budget`, `Report`.
* `store.kq`: repository handling JSON parsing (`encoding.json.parse`), serialization (`encoding.json.stringify_pretty`), and document dirty flags.
* Seed data template `resources/default_wallet.money`, read as a resource on startup; it is never written: the first `File > Save` asks where to save the wallet.
* `File > New`, `File > Open`, `File > Save` actions.

### Reference Data (Currencies, Categories & Language Switcher)
* `win_currencies.kq`: interactive table, Add/Edit currency modal form.
* `win_categories.kq`: interactive table, Add/Edit category modal form.
* `win_languages.kq`: selectable language list switching the active language application-wide.

### Bank Account Management
* `win_accounts.kq`: multi-column table with accounts, currencies, and balances.
* Account creation & edit dialogs with form validation.
* Account deletion with a safety confirmation dialog.
* Selecting an account sets it as the active account in the status bar and opens its ledger.

### Account Ledger & Reconciliation
* `win_transactions.kq`: full transaction ledger for the active account.
* Header metrics: Total Balance, Reconciled Balance, and Pending Difference.
* Reconciliation: pressing `[Space]` toggles the reconciled `[✓]` flag on the active transaction row and immediately updates balances.
* Transaction creation & edit modal forms (Date, Payee, Category, Amount, Type).

### Scheduled Transactions & Recurrence
* `win_scheduled.kq`: table of scheduled transactions with recurrence rules.
* Recurrence configuration form (Monthly, Quarterly, Annual, custom interval of $X$ months, target day of month).
* Posting action (`[Post to Account]`) that creates the real transaction and advances the next due date.
* Status line alerts for due operations.

### Budgets & Envelopes
* `win_budgets.kq`: table pairing categories with budget amounts and actual spending, with a gauge per row (green <75%, yellow 75-99%, red ≥100%).
* Budget creation and threshold adjustment dialogs.

### Financial Reports & Analytics
* `win_reports.kq`: two-pane view with the report list and charts or tabular breakdowns.
* Category spending distribution, income vs. expenses, and asset balances; export to `money_report.txt`.

### Help & Clipboard
* `win_help.kq`: help overlay (`F1`) displaying a context-sensitive keyboard cheat sheet.
* Clipboard operations (`Edit > Cut/Copy/Paste`).
* Terminal resize handling and bounds-checking.
