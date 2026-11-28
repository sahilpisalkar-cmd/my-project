# FastPay – Uncertainty-Free Android UPI Payment App

> **FastPay** is an Android payment app built to eliminate the biggest anxiety in Indian digital payments: **uncertainty**.  
> Every payment concludes with an unambiguous status: **Success**, **Failed**, or **Pending**, alongside an immediate, plain-language **"Where is my money?"** breakdown and an atomic, on-device tracked balance.

---

## 📱 How to Run & Test FastPay Right Now

You can test and explore FastPay in two ways:

### Option 1: Live Interactive App / Simulator (No SDK required)
FastPay comes with an interactive, pixel-perfect Material 3 simulator that models the entire Android app experience, complete with camera QR scanning, realistic bank response simulation, local storage persistence, and ledger reconciliation:

1. **Directly in your browser**:
   - Double-click or open [`web/index.html`](file:///c:/Users/Sahil/Downloads/fastpay/web/index.html) in Google Chrome, Microsoft Edge, or any modern browser.
2. **Via local server**:
   - Run the included Python launcher:
     ```bash
     python run_preview.py
     ```
   - Open [http://localhost:8080](http://localhost:8080) in your browser.

---

### Option 2: Flutter Android Project (For Android Studio / VS Code)
The complete production-ready Flutter app codebase is located in `lib/` and `android/`.

To build and run on an Android phone or emulator:
```bash
# 1. Ensure Flutter SDK is installed (https://flutter.dev)
flutter doctor

# 2. Get dependencies
flutter pub get

# 3. Run on connected Android device
flutter run
```

---

## 🎯 Key Updates & PRD Highlights

1. **Dedicated Failed Payment Result Screen**:
   - Explicitly answers the user's core question: **"Did my money get deducted?"**
   - Displays a prominent red status icon, the sub-headline: `🛡️ YOUR MONEY WAS NOT DEDUCTED. IT IS SAFE IN YOUR BANK ACCOUNT.`
   - Shows the exact failure reason (e.g., Bank Server Timeout, Incorrect UPI PIN, Insufficient Balance), zero balance deduction (`₹0.00`), and an instant **"Retry Payment"** action button.
   - Includes a quick one-tap banner on the Home Screen (*"Tap to See: Failed Payment Screen"*) and immediate access on tapping any failed transaction in History or Recent Transactions.

2. **Streamlined Quick Payments**:
   - Removed redundant "Scan QR" from the quick action grid, keeping a clean 4-item grid: **Recharge**, **Electricity**, **Loan EMI**, and **To UPI ID**.
   - "Scan QR" remains permanently accessible via the highlighted center circular FAB in the bottom navigation bar.

3. **Bottom Navigation Reordering**:
   - **Search** is positioned directly on the **left of the Home button**:
     `[Search]  [Home]  [Scan QR (Center FAB)]  [History]  [Alerts]`
   - The app defaults to the **Home** dashboard on launch.

---

## 📋 Features Implemented (PRD Mapping)

| PRD Section | Feature | Implementation Details |
|---|---|---|
| **Section 1 & 2** | Uncertainty Elimination | Dedicated Payment Result screen with **"Where is my money?"** card and running ledger |
| **Section 6** | Design & Palette | Material 3, White (`#FFFFFF`), Primary Blue (`#1565C0`), Green (`#2E7D32`), Red (`#D32F2F`), Amber (`#F9A825`) |
| **Section 7.1** | Transaction States | Full support for **SUCCESS**, **FAILED**, **PENDING** (with balance hold), **FAILED_AMOUNT_DEDUCTED** (refund in progress), and **CANCELLED** |
| **Section 7.2** | Balance Formula | `Available Balance = Opening Balance + Credits - Successful Debits - On-Hold (Pending)` |
| **Section 7.3** | Pending Resolution | Manual status resolution ("Mark as Success" / "Mark as Failed") and automated local reminders |
| **Section 7.4** | Payment Result Screen | Animated status checkmark/clock/cross, amount, payee, UPI Ref ID (with copy), "Where is my money?" card, updated balance, retry/check buttons |
| **Section 8.1** | Splash & Security | FastPay brand animation (under 2s), SQLite/Storage init, startup recovery check, 4-digit PIN lock |
| **Section 8.2** | Home Dashboard | Tracked balance card, eye icon to hide/show, Bank Sync dialog, quick action grid (Recharge, Electricity, Loan, UPI), recent transactions |
| **Section 8.2.2** | Bottom Navigation | Search on left of Home: `[Search]` `[Home]` `[Scanner]` `[History]` `[Alerts]` |
| **Section 8.2.4** | Mobile Recharge | 10-digit validation, operator select (Jio, Airtel, Vi, BSNL), popular plan selection, saved numbers |
| **Section 8.2.5** | Electricity Bill | Provider selection (MSEDCL, Adani, Tata Power, BESCOM), consumer number, bill amount, saved billers |
| **Section 8.2.6** | Loan EMI Payment | Lender selection (HDFC, Bajaj, SBI, Tata Capital), loan account number, EMI amount, monthly due date reminder |
| **Section 8.3** | QR Scanner | Live webcam/camera scanning, demo merchant QRs (Blue Tokai, Nature's Basket, Apollo Pharmacy), custom `upi://pay` URI parsing |
| **FR-SC-6** | First-Time Payee Alert | Reassuring warning banner if paying an unverified recipient for the first time |
| **FR-SC-8** | Accidental Double Payment | Protection banner if user attempts an identical payment to the same payee within 2 minutes |
| **Section 8.4** | Transaction History | Grouped by date (Today, Yesterday, etc.), filters by status (Success/Pending/Failed) and category (QR/Recharge/Electricity/Loan), CSV export |
| **Section 8.5** | Instant Search | Debounced (<300ms) search across payee names, UPI VPAs, amounts, notes, and saved contacts |
| **Section 8.6** | Notifications & Alerts | Unread badge indicator, transaction updates, pending hold reminders, mark read/clear |
| **Section 8.7** | Profile & Receive QR | Dynamic UPI QR generator with custom request amount, bank selection, PIN lock toggle, data reset |
| **Section 9.4** | Mid-Payment Recovery | Detects interrupted/unconfirmed payments on startup and guides user to resolve without double debit |

---

## 🔒 Security & Privacy Notice (PRD Section 11 & A8)
- FastPay **never** stores, logs, or prompts for the user's UPI PIN.
- UPI PIN entry occurs strictly inside the user's official UPI app or banking module.
- FastPay operates on an **offline-first, zero-backend** architecture: all transaction history, ledger entries, and profile data stay on your device.
