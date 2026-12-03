# MediBook — NTC Clinic Appointment & Queue System

**Digital Clinic Scheduling & Queue Management for the National Teachers College (NTC) Clinic.**

---

## Project Overview

MediBook replaces manual paper logbooks and long physical lines at the NTC Clinic with a streamlined digital appointment and queue system.

* **For Students:** Book 30-minute clinic appointments online, view remaining daily slots, and manage personal tickets.
* **For Clinic Staff:** Monitor the live patient queue, issue walk-in overrides, and track daily clinic history.

---

## Clinic Schedules & Daily Limits

| Service | Assigned Doctor | Location | Clinic Days | Operating Hours | Daily Ticket Limit |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **General Checkup** | Dr. A. Santos | Clinic Office 1 | Monday – Saturday | 9:00 AM – 4:00 PM | **16 Tickets** (`1–16`) |
| **Dental** | Dr. B. Reyes | Clinic Office 2 | Monday, Wednesday, Friday | 9:00 AM – 4:00 PM | **16 Tickets** (`1–16`) |
| **Urgent Walk-Ins** | On-Duty Doctor | Assigned Office | Active Clinic Days | 9:00 AM – 4:00 PM | **Unlimited** (`W-1+`) |

### Key Scheduling Rules
* **Independent Service Quotas:** Booking a **General Checkup** ticket does not reduce the 16 available **Dental** tickets.
* **Automatic Daily Reset:** Ticket counters reset automatically to `0 / 16` on the next calendar day.
* **Slot Duration:** All regular appointments are scheduled in **30-minute intervals** (9:00 AM to 3:30 PM).

---

## Core Features

### Student Portal
* **Smart Date Selection:** Automatically defaults to the earliest valid clinic day for the chosen specialization.
* **Real-Time Slot Availability:** Displays remaining daily tickets (`16 / 16 left`) and open 30-minute time slots.
* **My Tickets:** Shows ticket numbers, doctor assignments, office rooms, and a **Cancel ticket** option.

### Clinic Staff Portal
* **Active Queue Management:** Filter waiting students by date or specialization and mark tickets as **Complete**, **Did not show**, or **Cancel**.
* **Walk-In Override (`W-1`):** Issue immediate walk-in tickets even when all 16 regular slots are full.
* **Daily History Log:** Automatically records all completed, missed, and cancelled tickets by date.

### Validation & Error Handling
* **Form Validation:** Prevents empty fields or invalid login credentials from being submitted.
* **1.5-Second Auto-Dismiss Alerts:** Confirmation and error messages automatically clear after **1.5 seconds** so they never block the screen.

---

## Installation & Setup

### 1. Create the Flutter Project
```bash
flutter create medibook_ntc
cd medibook_ntc
```

### 2. Add the Source Code
* Open **`lib/main.dart`** in your code editor.
* Replace all existing code with the MediBook `lib/main.dart` source code and save (**`Ctrl + S`**).

### 3. Run the Application
```bash
flutter run -d chrome
```
*(Alternatively, run `flutter run` to launch on an Android or iOS emulator.)*

---

## User Guide

### Logging In as a Student
1. Set **Login as** to **Student**.
2. Enter your **Student Name**, **Course**, and **Year Level**, then select **Log in**.
3. Choose **General Checkup** or **Dental**, select a **Date**, and tap an available **30-minute time slot**.
4. Select **Book my ticket** and view your ticket under the **My Tickets** tab.

### Logging In as Clinic Staff
1. Set **Login as** to **Clinic staff**.
2. Enter the demo staff credentials:
   * **Username:** `staff`
   * **Password:** `1234`
3. Use the **Queue** tab to process active patients or select **Add walk-in** to issue a **`W-1`** ticket.
4. Use the **History** tab to review past records and the **Schedules** tab to view clinic hours.

---

## Technical Architecture

* **Framework:** Flutter (Material 3)
* **Language:** Dart
* **State Management:** `ChangeNotifier` (`MediBookStore`) with `AnimatedBuilder`
* **File Structure:** Single-file architecture (`lib/main.dart`) with documented models, state logic, and role-based UI screens
