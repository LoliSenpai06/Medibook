 MediBook — NTC Clinic Appointment System

MediBook is a Flutter mobile and web appointment queuing application designed for the National Teachers College (NTC) Clinic. It replaces long physical waiting lines with a digital ticketing system that enforces fair daily limits, respects doctor schedules, and gives clinic staff real-time control over student queues and walk-in emergencies.

 Key Features

Role-Based Access (Student & Clinic Staff): Separate, tailored interfaces for NTC students and clinic personnel.

Official NTC Clinic Schedules:

General Checkup (Dr. A. Santos — Clinic Office 1): Monday to Saturday, 9:00 AM – 4:00 PM.

Dental (Dr. B. Reyes — Clinic Office 2): Monday, Wednesday, and Friday only, 9:00 AM – 4:00 PM.

Independent 16-Ticket Daily Quotas: Both General Checkup and Dental have their own separate quota of 16 tickets (1–16) per day, which automatically resets to 1 on the next calendar day.

30-Minute Appointment Slots: Prevents double-booking by letting students pick from open 30-minute time slots.

Immediate Walk-In Override (W-1): Clinic staff can manually add urgent walk-in students even if all 16 regular tickets are full or without requiring an online appointment slot.

Automated Daily History Log: Once staff marks a ticket as Complete, Did not show, or Cancel, it moves automatically from the active Queue into the date-filtered History tab.

Clean Error Handling: Built-in form validation and 1.5-second auto-dismissing alerts keep the interface responsive and clutter-free.

 How to Run the Project

Install Flutter: Make sure the Flutter SDK is installed on your computer.

Replace lib/main.dart: Copy the project's lib/main.dart code into your Flutter project's lib/main.dart file and save (Ctrl + S).

Run the App: Open your terminal inside the project folder and run:

flutter run


(Or run flutter run -d chrome to launch it directly in Google Chrome).

 How to Use MediBook

1. Using the App as a Student

On the Login Screen, select Student from the Login as dropdown.

Enter your Student Name, Course, and Year Level, then tap Log in.

Book an Appointment:

Choose your Specialization (General Checkup or Dental).

Check the remaining daily ticket counter (X / 16 left) and pick an available Date.

Tap an open 30-minute time slot (e.g., 10:00 AM) and tap Book my ticket.

View or Cancel Tickets:

Tap the My Tickets tab at the bottom to view your digital ticket number (1–16), doctor, room, and status—or tap Cancel ticket if you can no longer attend.

2. Using the App as Clinic Staff (Admin)

On the Login Screen, select Clinic staff from the Login as dropdown.

Enter the prototype staff credentials:

Staff username: staff

Staff password: 1234

Manage the Active Queue (Queue Tab):

View daily counters for Gen. Checkup (X / 16), Dental (X / 16), and Walk-ins.

Filter tickets by Date or by service (All, General Checkup, Dental).

Tap Complete, Did not show, or Cancel on any ticket once the student is served.

Add an Urgent Walk-In (Add walk-in Button):

Tap Add walk-in, enter the student's name, choose the specialization, and keep Immediate Walk-in (No Appointment) switched ON.

This issues a W-1 walk-in ticket immediately—even if all 16 regular slots are already used.

Review Past & Completed Appointments (History Tab):

Tap the History tab at the bottom and select any date to see all completed, missed, and cancelled appointments along with total daily student counts.

Check Clinic Hours (Schedules Tab):

Tap Schedules to view clinic operating hours, assigned doctors, rooms, and active weekdays.

 Built With

Framework: Flutter (Material 3)

Language: Dart

State Management: ChangeNotifier & AnimatedBuilder (MediBookStore)
