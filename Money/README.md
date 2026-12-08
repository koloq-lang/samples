# Money — Personal Finance Manager (MDI Terminal UI)

`Money` is a full-featured personal finance manager with a rich Multiple Document Interface (MDI) terminal UI built entirely in **Koloq**.

It demonstrates deep integration of terminal user interfaces (`tui`), low-level terminal handling (`term`), Unicode CLDR internationalization (`locale`, `i18n`), file system operations (`fs`, `io`), date arithmetic (`datetime`), and JSON persistence (`encoding.json`).

---

## 1. Key Features

- **MDI Terminal Windowing System**:
  - Movable, resizable, stackable windows on a virtual terminal desktop.
  - Full window management: Cascade (`F4`), Tile (`F5`), Focus cycling (`Tab` / `F6`), and Close (`Esc` / `Ctrl+W`).
  - Full mouse support (window dragging, button clicking, menu interaction) and keyboard navigation.
- **Financial Account Management**:
  - Multi-account tracking (Checking, Savings, Credit Card, Investment, Cash).
  - Real-time balance calculations with positive/negative visual badges.
- **Transaction Ledger**:
  - Filterable by account and category.
  - Payee autocomplete and categorization.
  - Running balance calculation per row.
- **Monthly Budgeting & Variance**:
  - Budget allocations per category.
  - Visual status indicators: On track, Near limit, and Over budget.
- **Scheduled Transactions & Reminders**:
  - Recurring expense/income tracking (Monthly, Weekly, Annual).
  - Due date calculation and notification badges in the global status bar.
- **Interactive Financial Reports**:
  - Expense breakdown by category with ASCII bar graphs.
  - Net worth timeline and account balance summaries.
- **Unicode CLDR Internationalization & Multi-Currency**:
  - Live language hot-switching across 5 languages: **English**, **French**, **German**, **Spanish**, and **Japanese**.
  - Localized currency symbols, decimal separators, and date formatting based on Unicode CLDR standards.
- **Document Persistence (`.money`)**:
  - Standalone JSON wallet documents (`.money`).
  - Interactive file dialogs: New (`Ctrl+N`), Open (`Ctrl+O`), Save (`Ctrl+S`), and Save As.

---

## 2. Standard Koloq Modules Used

| Module | Purpose in Money |
|---|---|
| `tui` | Virtual MDI `Desktop`, `Window`, `MenuBar`, `StatusLine`, `Table`, `Dialog` widgets |
| `term` | Raw terminal mode, double-buffered ANSI rendering, key events, mouse events |
| `locale` | Unicode CLDR monetary (`CurrencyFormat`) and numeric (`NumberFormat`) formatting |
| `i18n` | Dynamic translation catalogs (`MessageBundle`), fallback cascade, hot language toggling |
| `encoding.json` | Wallet document (`.money`) parsing, serialization, and translation bundles |
| `fs` & `io` | File system inspection, current directory tracking, file reading and writing |
| `datetime` | Date manipulation, due date calculation, and ISO-8601 formatting |
| `collections` & `sort` | In-memory transaction filtering, account indexing, and table column sorting |

---

## 3. User Manual & Quickstart

### 3.1 Launching Money

From the repository root or the `Money/` directory:

```bash
# Using the launcher script (builds, then runs; the 64M heap is declared in koloq.toml)
./Money/run.sh

# Or using koloq directly
koloq run -p money
```

---

### 3.2 Keyboard Shortcuts & Navigation

| Shortcut | Action | Description |
|---|---|---|
| **`F1`** | **Help** | Opens the interactive help window with keyboard guides |
| **`Ctrl+A`** | **Accounts** | Opens or focuses the Accounts overview window |
| **`Ctrl+L`** | **Ledger** | Opens the Transactions Ledger for the selected account |
| **`Ctrl+B`** | **Budgets** | Opens the Monthly Budget tracker window |
| **`Ctrl+P`** | **Scheduled** | Opens Scheduled & Recurring transactions |
| **`Ctrl+R`** | **Reports** | Opens the Financial Reports and ASCII analytics charts |
| **`Ctrl+N`** | **New Wallet** | Opens the New Wallet file dialog (`.money`) |
| **`Ctrl+O`** | **Open Wallet** | Opens the File Browser to load an existing wallet |
| **`Ctrl+S`** | **Save Wallet** | Saves the current wallet to disk |
| **`F4`** | **Cascade** | Arranges all open windows in an overlapping cascade |
| **`F5`** | **Tile** | Tiles all open windows side-by-side |
| **`Tab`** / **`F6`** | **Next Window** | Cycles active focus to the next window on the desktop |
| **`Esc`** / **`Ctrl+W`** | **Close Window** | Closes the currently active window |
| **`Alt+X`** / **`Q`** / **`Ctrl+C`** | **Quit** | Exits Money |

---

### 3.3 Menu Navigation

You can activate the top menu bar using **`Alt`** plus the highlighted menu letter:

- **`Alt+F`**: **File** Menu — New Wallet, Open Wallet, Save, Save As, Close Active Window, Quit.
- **`Alt+V`**: **View** Menu — Accounts (`Ctrl+A`), Ledger (`Ctrl+L`), Budgets (`Ctrl+B`), Scheduled (`Ctrl+P`), Reports (`Ctrl+R`), Categories, Currencies, Languages.
- **`Alt+W`**: **Windows** Menu — Cascade (`F4`), Tile (`F5`), Close Active Window.
- **`Alt+H`**: **Help** Menu — User Guide (`F1`), About Money.

Use the **Left / Right arrow keys** to switch menus, **Up / Down arrow keys** to select menu items, and **Enter** to trigger an action.

---

### 3.4 Working with Forms and Tables

- **Inside Tables (Ledger, Accounts, Budgets)**:
  - Press **Up / Down arrows** to navigate rows.
  - Press **Page Up / Page Down** to scroll through large transaction lists.
  - Press **Enter** on an account row to switch the active account.
- **Inside Dialogs & Forms (New Transaction, File Dialog)**:
  - Press **Tab** or **Down arrow** to move to the next field.
  - Press **Shift+Tab** or **Up arrow** to move to the previous field.
  - Type text into text boxes directly.
  - Press **Enter** or space on **[ OK ]** buttons to submit, or on **[ Cancel ]** to dismiss.

---

### 3.5 Language Switching

Money supports dynamic language toggling without restarting:
1. Press **`Alt+V`** to open the **View** menu.
2. Navigate to **Languages** (or open the Languages dialog).
3. Select your desired language:
   - **English (en)**
   - **Français (fr)**
   - **Deutsch (de)**
   - **Español (es)**
   - **日本語 (ja)**
4. All window titles, menus, table headers, currency formats, and status bars update immediately.

---

## 4. Wallet Document Format (`.money`)

Wallets are saved as human-readable JSON files with the `.money` extension:

```json
{
  "version": 1,
  "metadata": {
    "name": "My Personal Finances",
    "default_currency": "EUR",
    "language": "en",
    "created_at": "2026-10-14T08:00:00Z"
  },
  "accounts": [
    {
      "id": "acc-1",
      "name": "Checking Account",
      "type": "checking",
      "currency": "EUR",
      "initial_balance": 2500.00
    }
  ],
  "transactions": [
    {
      "id": "tx-1",
      "account_id": "acc-1",
      "date": "2026-10-15",
      "payee": "Grocery Market",
      "category": "Food & Dining",
      "amount": -65.40,
      "notes": "Weekly groceries"
    }
  ],
  "budgets": [
    { "category": "Food & Dining", "monthly_limit": 450.00 }
  ]
}
```

---

## 5. Running Tests

To run all unit tests for Money:

```bash
koloq test -p money
```
