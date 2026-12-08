# BeautyRoutine — User Manual

**App Name:** Skincare Routine Timer & Logger (`BeautyRoutine`)  
**Version:** 1.2.0  
**Architecture:** Offline-First Mobile App (with Optional Cloud Sync)

---

## Table of Contents

1. [Introduction](#1-introduction)
2. [App Navigation Overview](#2-app-navigation-overview)
3. [Home Dashboard (`ပင်မ`)](#3-home-dashboard-ပင်မ)
4. [Creating & Editing Routines](#4-creating--editing-routines)
5. [Active Ingredient Conflict Alerts](#5-active-ingredient-conflict-alerts)
6. [Using the Guided Routine Timer](#6-using-the-guided-routine-timer)
7. [Logging Completion & Progress Photos](#7-logging-completion--progress-photos)
8. [Progress Calendar, Before/After & Export](#8-progress-calendar-beforeafter--export)
9. [Product Shelf & PAO Expiry Tracker](#9-product-shelf--pao-expiry-tracker)
10. [Settings, Reminders, Security & Cloud Sync](#10-settings-reminders-security--cloud-sync)
11. [Troubleshooting & FAQ](#11-troubleshooting--faq)

---

## 1. Introduction

**BeautyRoutine** is an offline-first skincare companion designed to help you build safe, consistent daily skincare habits. All routines, product inventory, completion logs, and encrypted photos are stored locally on your device by default—no account or internet connection is required.

### Core Capabilities
- **Guided Step-by-Step Timer** with voice prompts (TTS), sound, vibration, screen wake-lock, and automatic crash recovery.
- **Active Ingredient Conflict Engine** that warns you before layering incompatible ingredients (such as Retinol with AHA/BHA acids or Vitamin C with Benzoyl Peroxide).
- **Product Shelf & PAO (Period After Opening) Tracker** with countdowns and 14-day pre-expiry reminders.
- **Progress Logger & Calendar** with streak tracking, skin mood check-ins, AES-256 encrypted selfies, and an interactive Before/After comparison slider.
- **Dermatologist-Ready Exports** in CSV and PDF formats.
- **Privacy & Security** with an optional 4-digit PIN, biometric unlock, and private sandboxed photo storage.

---

## 2. App Navigation Overview

If **App Lock** is enabled, you will first see the **Skincare Routine App Lock** screen on launch. Enter your 4-digit PIN (or authenticate with Fingerprint/Face ID if enabled) to unlock the app.

Once unlocked, the bottom navigation bar provides three main tabs:

| Tab Label | Purpose |
| :--- | :--- |
| **ပင်မ** *(Home)* | View your streak, expiry alerts, crash recovery prompts, and quick-start routine cards. |
| **တိုးတက်မှု & စာရင်း** *(Progress & Inventory)* | Switch between **ပြက္ခဒိန် & ဓာတ်ပုံ** *(Calendar & Photos)* and **Product Shelf**. |
| **ဆက်တင်** *(Settings)* | Configure theme, audio/TTS/vibration, reminders, snooze, PIN/biometric lock, and optional cloud sync. |

---

## 3. Home Dashboard (`ပင်မ`)

The Home Dashboard is your daily starting point:

- **Streak Banner (`🔥 N Days Streak`)**: Displays your current consecutive-day streak, how many routines you completed today (`ယနေ့ ပြီးမြောက်မှု`), and your all-time longest streak (`အရှည်ဆုံး`).
- **PAO Expiry Alert Banner**: Automatically appears in amber when one or more products on your shelf are within **14 days** of expiring or have already expired.
- **Crash Recovery Banner (`မပြီးဆုံးသေးသော Routine တွေ့ရှိသည်`)**: If the app closed unexpectedly while a routine timer was running, this banner lets you:
  - Tap **ဆက်လုပ်မည်** *(Continue)* to resume right where you left off (adjusting for elapsed wall-clock time).
  - Tap **ပယ်ဖျက်မည်** *(Cancel)* to discard the interrupted session.
- **Quick-Start Routine Cards (`သင့် Routine များ`)**: Each card shows the routine icon (morning, night, or spa/exfoliation/custom), title, routine type, step count, estimated total duration in minutes, and any active ingredient conflict count.
  - Tap **Routine စတင်မည်** *(Start Routine)* to launch the guided timer.
  - Tap the **Edit (✏️)** icon on a card to modify or delete the routine.
- **Restore Starter Templates (`✨` icon in top-right app bar)**: Restores the three built-in starter templates if you deleted or modified them:
  1. **မနက်ပိုင်း အခြေခံ Routine (Morning)** — 4 steps (`07:30` default reminder, Auto-Advance on).
  2. **ညပိုင်း အခြေခံ Routine (Night)** — 3 steps (`21:30` default reminder, Auto-Advance on).
  3. **အပတ်စဉ် Exfoliation ညပိုင်း** *(Weekly Exfoliation Night)* — 4 steps (Auto-Advance off).
- **Create New Routine (`+ Routine အသစ်`)**: Floating button in the bottom-right corner opens the Routine Builder.
- **Refresh**: Pull down on the dashboard list to reload routines, logs, and product shelf data.

---

## 4. Creating & Editing Routines

Open the Routine Builder by tapping **`+ Routine အသစ်`** (new) or the **Edit (✏️)** icon on an existing routine card.

### Routine Details
1. **Routine Name (`Routine အမည်`)**: Enter a descriptive name (for example, `ညပိုင်း Anti-Aging`).
2. **Routine Type (`Routine အမျိုးအစား`)**: Choose from:
   - `မနက်ပိုင်း` *(Morning)*
   - `ညပိုင်း` *(Night)*
   - `Exfoliation နေ့` *(Exfoliation)*
   - `ကိုယ်ပိုင်` *(Custom)*
3. **Auto-Advance (`အဆင့်ပြီးလျှင် အလိုအလျောက် ကူးပြောင်းမည်`)**:
   - **On**: Automatically starts the next step when the current timer reaches `00:00`.
   - **Off**: Pauses at the end of each step and waits for you to tap **နောက်အဆင့် သွားမည်** *(Next Step)*.

### Managing Steps
- **Add a Step (`+ အဆင့်သစ် ထည့်မည်`)**: Opens the Step Editor dialog:
  - **Product Name (`ပစ္စည်းအမည်`)**: Required.
  - **Category (`အမျိုးအစား`)**: `Cleanser`, `Toner`, `Serum`, `Moisturizer`, `Sunscreen`, `Mask`, or `Other`.
  - **Instructions (`အသုံးပြုပုံ ညွှန်ကြားချက်`)**: Optional application notes displayed during the timer.
  - **Duration (`ကြာမြင့်ချိန်`)**: Drag the slider between **10 seconds** and **1800 seconds (30 minutes)** in 10-second increments.
  - **Active Ingredients**: Select one or more ingredient chips (`Retinol`, `AHA`, `BHA`, `Glycolic Acid`, `Salicylic Acid`, `Vitamin C`, `Benzoyl Peroxide`, `Niacinamide`, `Hyaluronic Acid`, `Ceramides`, `Copper Peptides`, `Centella`, `Azelaic Acid`) to enable automatic conflict checking.
- **Reorder Steps**: Press and hold the drag handle (`≡`) on any step card and drag it up or down to change the application order.
- **Edit or Remove a Step**: Tap the **Edit (✏️)** icon to adjust a step, or **Close (`✕`)** to remove it.
- **Save or Delete Routine**:
  - Tap the **Check (`✓`)** icon in the top-right bar to save (requires a non-empty name and at least 1 step).
  - When editing an existing routine, tap the **Trash (`🗑`)** icon in the top-right bar to delete it.

---

## 5. Active Ingredient Conflict Alerts

As you add or edit steps in the Routine Builder, BeautyRoutine evaluates all active ingredients across your steps in real time and displays a **Conflict Banner** if any pair should not be layered together. Conflict counts also appear on your Home Dashboard routine cards.

### Built-in Conflict Rules

| Severity | Ingredient Combination | Why It Is Flagged | Recommended Action |
| :--- | :--- | :--- | :--- |
| **High Risk** | **Retinol / Retinoid / Tretinoin / Adapalene** + **AHA / BHA / Glycolic / Salicylic / Lactic / Mandelic Acid** | Using both together can cause severe dryness, redness, and skin barrier damage. | Alternate on different nights or use acids on a separate day. |
| **High Risk** | **Vitamin C (Ascorbic / L-Ascorbic Acid)** + **Benzoyl Peroxide** | Benzoyl Peroxide oxidizes Vitamin C, reducing the effectiveness of both. | Use Vitamin C in the morning and Benzoyl Peroxide at night. |
| **High Risk** | **Retinol / Retinoid / Tretinoin / Adapalene** + **Benzoyl Peroxide** | Benzoyl Peroxide degrades Retinol and can cause intense skin irritation. | Use Benzoyl Peroxide in the morning and Retinol at night. |
| **Warning** | **Retinol / Retinoid / Tretinoin** + **Vitamin C (Ascorbic / L-Ascorbic Acid)** | Different pH requirements may cause stinging or irritation on sensitive skin. | Use Vitamin C in the morning (with sunscreen) and Retinol at night. |
| **Warning** | **Vitamin C (Ascorbic / L-Ascorbic Acid)** + **AHA / BHA / Glycolic / Salicylic / Lactic Acid** | Combining multiple low-pH actives can cause stinging and weaken the barrier. | Separate into morning and evening routines. |
| **Warning** | **Copper Peptides / Peptides** + **AHA / BHA / Glycolic / Salicylic Acid / Vitamin C** | Acids or Vitamin C can diminish the efficacy of peptides. | Use peptides in a separate routine time slot. |

---

## 6. Using the Guided Routine Timer

Tap **Routine စတင်မည်** *(Start Routine)* on any Home Dashboard card to open the **Active Timer** screen.

### During a Session
- **Header**: Shows the routine name and an **Auto** toggle in the top-right so you can switch Auto-Advance on or off mid-routine.
- **Step Indicator**: Displays `အဆင့် X / Y • Category` and the current product name.
- **Countdown Ring**: Shows remaining time (`MM:SS`). The timer uses wall-clock target timestamps (`±0.5s` accuracy) and automatically syncs if your phone goes to sleep or switches apps.
- **Screen Wake-Lock**: Keeps your screen awake automatically while the timer is actively counting down, and releases wake-lock when paused or finished.
- **Audio & Haptic Cues** (controlled in Settings):
  - Speaks the step product name when a step begins (when **Voice TTS** is enabled).
  - Plays an alert sound, vibrates, and announces completion when a step or routine finishes.
- **Instructions & Preview**: Displays the current step's usage instructions and previews the next step (`နောက်တစ်ဆင့်`).

### Timer Controls
Designed with large bottom touch targets for easy one-handed use:
- **`+30s`** / **`+1m`**: Adds 30 seconds or 1 minute to the current step's remaining time.
- **`ခေတ္တရပ် (Pause)`** / **`ပြန်စမည် (Resume)`**: Pauses or resumes the countdown.
- **`Skip`**: Immediately advances to the next step (or finishes the routine if on the last step).
- **`နောက်အဆင့် သွားမည်`** *(Next Step)*: Appears when **Auto** is off and the step countdown has reached `00:00`.

---

## 7. Logging Completion & Progress Photos

When the final step finishes, the **Routine ပြီးမြောက်ပါပြီ! 🎉** *(Routine Completed)* modal opens automatically:

1. **Review Summary**: Displays the routine name and total elapsed duration in seconds.
2. **Select Skin Mood (`ယနေ့ အသားအရေ အခြေအနေ`)**: Tap an emoji that reflects your skin today:
   `✨` (Glowing) · `😊` (Good) · `💧` (Hydrated) · `😐` (Neutral) · `😣` (Irritated/Dry) · `🔴` (Redness/Breakout)
3. **Add Notes (`မှတ်စု`)**: Optional text notes (e.g., how your skin felt or reacted).
4. **Attach a Progress Photo (Optional)**:
   - Tap **ကင်မရာ** *(Camera)* to take a selfie or **ပုံရွေးရန်** *(Gallery)* to pick an existing photo.
   - **Privacy Protection**: Selected photos are encrypted with **AES-256-CBC** and saved inside the app's sandboxed `private_photos/` folder alongside a `.nomedia` file so they **never appear in your phone's public photo gallery**.
5. **Save (`မှတ်တမ်း သိမ်းဆည်းမည်`)**: Saves the completion log, updates your streak, and returns to the Home Dashboard.

---

## 8. Progress Calendar, Before/After & Export

Open the **တိုးတက်မှု & စာရင်း** *(Progress & Inventory)* tab and stay on the first sub-tab: **ပြက္ခဒိန် & ဓာတ်ပုံ** *(Calendar & Photos)*.

### Calendar & Completion Logs
- Days with completed routines are marked on the interactive calendar.
- Tap any date on the calendar to filter **Routine ပြီးမြောက်မှု မှတ်တမ်းများ** *(Completion Logs)* to that day. When no date is selected, the 10 most recent logs are shown.

### Before / After Photo Comparison (`Before / After နှိုင်းယှဉ်မှု`)
Once you have saved **at least 2 logs with progress photos**, the comparison card activates:
- **Date Selectors**: Pick any two photo dates from the **Before ရက်စွဲ** and **After ရက်စွဲ** dropdowns. (By default, the oldest photo is set to Before and the newest to After.)
- **Mode Switcher**:
  - **Slider**: Drag directly across the photo (or use the slider bar below it) to wipe between the Before and After images.
  - **ဘေးချင်းယှဉ်** *(Side-by-Side)*: Displays the Before and After photos next to each other.

### Exporting Reports (CSV & PDF)
At the top of the Progress tab, you can export your skincare history to share with a dermatologist or keep as a backup:
- **CSV ထုတ်မည်** *(Export CSV)*: Generates `skincare_report_<timestamp>.csv` containing all completion logs and product shelf/PAO statuses, then opens the system Share Sheet.
- **PDF ထုတ်မည်** *(Export PDF)*: Generates `skincare_report_<timestamp>.pdf` summarizing your current/longest streak, total logs, product shelf table, and recent 40 completion logs, then opens the system Share Sheet.

---

## 9. Product Shelf & PAO Expiry Tracker

Open the **တိုးတက်မှု & စာရင်း** *(Progress & Inventory)* tab and switch to the **Product Shelf** sub-tab.

### Adding or Editing a Product
Tap **`+ ပစ္စည်းအသစ်`** *(New Product)* to add an item, or tap the **Edit (✏️)** icon on an existing product card:
1. **Brand (`အမှတ်တံဆိပ်`)** & **Product Name (`ပစ္စည်းအမည်`)**: Required.
2. **Category (`အမျိုးအစား`)**: `Cleanser`, `Toner`, `Serum`, `Moisturizer`, `Sunscreen`, `Mask`, or `Other`.
3. **PAO Duration (`PAO သက်တမ်း`)**: Select how long the product remains safe after opening: `3M`, `6M`, `9M`, `12M`, `18M`, or `24M`.
4. **Opened Date (`စတင်ဖွင့်ဖောက်သည့်ရက်စွဲ`)**: Defaults to today; tap the date picker to choose when you first opened the product.
5. **Active Ingredients**: Select active ingredients present in the product.
6. Tap **သိမ်းမည်** *(Save)* to store the product, or **ဖျက်မည်** *(Delete)* when editing to remove it.

### Expiry Status Badges & Alerts
BeautyRoutine calculates `Opened Date + PAO Months` and assigns a status badge to each product:

| Status Badge | Condition | Meaning |
| :--- | :--- | :--- |
| **အသုံးပြုနိုင်သည်** *(Active)* | More than 14 days remaining | Safe to use; shows remaining days (`ကျန် X ရက်`). |
| **သက်တမ်းကုန်ခါနီး** *(Expiring Soon)* | 1 to 14 days remaining | Appears in the Home Dashboard warning banner; triggers a local notification 14 days before expiry. |
| **သက်တမ်းကုန်ဆုံးပြီး** *(Expired)* | 0 or fewer days remaining | Past PAO date; shows days overdue (`သက်တမ်းလွန် X ရက်`). |

---

## 10. Settings, Reminders, Security & Cloud Sync

Open the **ဆက်တင်** *(Settings)* tab to customize the app:

### Appearance & Timer Feedback (`အပြင်အဆင်နှင့် အသံ`)
- **Dark Mode (WCAG 2.1 AA)**: Switches between Light and Dark themes.
- **Sound (`အသံ သတိပေးချက်`)**: Plays an alert tone when a step or routine completes (default: On).
- **Voice TTS (`အသံထွက် ဖတ်ပြခြင်း`)**: Reads step names and completion cues aloud (default: On).
- **Vibration (`တုန်ခါမှု`)**: Vibrates when a step or routine finishes (default: On).

### Daily Reminders & Smart Snooze (`သတိပေးနှိုးဆော်ချက်များ & Smart Snooze`)
- **Morning Routine Time (`မနက်ပိုင်း Routine အချိန်`)**: Tap to pick your daily morning reminder time (default: `07:30`).
- **Night Routine Time (`ညပိုင်း Routine အချိန်`)**: Tap to pick your daily night reminder time (default: `21:30`).
- **Smart Snooze**: Tap **`Snooze 15m`**, **`Snooze 30m`**, or **`Snooze 1h`** in Settings—or directly from the notification banner's action buttons—to postpone your reminder by 15 minutes, 30 minutes, or 1 hour.

### Privacy & App Lock (`ကိုယ်ရေးလုံခြုံမှု`)
- **4-Digit PIN App Lock (`4-Digit PIN App Lock ဖွင့်မည်`)**: Toggle on to set a 4-digit numeric PIN. The PIN is stored as a salted SHA-256 hash and locks the app on startup.
- **Biometric (`Biometric (Fingerprint / FaceID) သုံးမည်`)**: When App Lock is enabled and your device supports biometrics, lets you unlock with Fingerprint or Face ID.

### Optional Cloud Sync (`Optional Cloud Sync`)
BeautyRoutine works completely offline by default (**Offline-First Mode**). If you run or connect to a BeautyRoutine FastAPI sync server:
1. Enable **Cloud Sync ဖွင့်မည်**.
2. Tap **ယခု Sync ပြုလုပ်မည်** *(Sync Now)* to synchronize routines, products, and completion logs using **Last-Write-Wins** conflict resolution.
3. The screen displays the timestamp of your last successful sync (`နောက်ဆုံး Sync`). If the server is unreachable, your data remains safely stored locally and you can continue using the app offline.

---

## 11. Troubleshooting & FAQ

**Q: Why didn't my routine advance automatically to the next step?**  
Check whether **Auto** is enabled in the top-right of the Active Timer screen (or **Auto-Advance** in the Routine Builder). When disabled, the timer waits for you to tap **နောက်အဆင့် သွားမည်** *(Next Step)*.

**Q: Will my progress selfies appear in my phone's main Photos/Gallery app?**  
No. Progress photos are encrypted with AES-256-CBC and stored inside the app's private `private_photos/` directory with a `.nomedia` marker so system gallery apps ignore them.

**Q: What happens if my phone screen turns off or the app closes mid-routine?**  
While the timer is running, the app keeps the screen awake (`WakeLock`). If you manually lock the screen or background the app, the timer recalculates remaining seconds from the target timestamp when you return. If the app terminates unexpectedly, a recovery banner appears on the Home Dashboard next time you open it.

**Q: Why is Cloud Sync failing?**  
Cloud Sync is optional and requires a reachable BeautyRoutine backend server. If the server is offline or unreachable, the app notifies you that sync did not complete and continues operating normally in offline-first mode.

**Q: How is my streak calculated?**  
Your streak counts consecutive calendar days (in your local timezone) with at least one saved completion log. If you completed a routine today or yesterday, your active streak continues; missing a full calendar day resets the current streak to `0` while preserving your `longestStreak`.
