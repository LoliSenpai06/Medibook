import 'package:flutter/material.dart';

void main() {
  runApp(const MediBookApp());
}

const Color ntcBlue = Color(0xFF1565C0);
const int dailyTicketLimit = 16;

enum UserRole { student, staff }

enum AppointmentStatus {
  pending,
  confirmed,
  completed,
  noShow,
  cancelled,
}

class ClinicService {
  const ClinicService({
    required this.doctor,
    required this.office,
    required this.weekdays,
  });

  final String doctor;
  final String office;

  // DateTime weekdays: Monday = 1, Sunday = 7.
  final Set<int> weekdays;
}

const Map<String, ClinicService> services = {
  'General Checkup': ClinicService(
    doctor: 'Dr. A. Santos',
    office: 'Clinic Office 1',
    weekdays: {
      DateTime.monday,
      DateTime.tuesday,
      DateTime.wednesday,
      DateTime.thursday,
      DateTime.friday,
      DateTime.saturday,
    },
  ),
  'Dental': ClinicService(
    doctor: 'Dr. B. Reyes',
    office: 'Clinic Office 2',
    weekdays: {
      DateTime.monday,
      DateTime.wednesday,
      DateTime.friday,
    },
  ),
};

class Appointment {
  Appointment({
    required this.id,
    required this.ticketNumber,
    required this.studentName,
    required this.course,
    required this.yearLevel,
    required this.service,
    required this.dateTime,
    this.isWalkIn = false,
  });

  final String id;
  final int ticketNumber;
  final String studentName;
  final String course;
  final String yearLevel;
  final String service;
  final DateTime dateTime;
  final bool isWalkIn;
  AppointmentStatus status = AppointmentStatus.pending;

  String get displayTicket => isWalkIn ? 'W-$ticketNumber' : '$ticketNumber';
}

class MediBookStore extends ChangeNotifier {
  String? userName;
  String? course;
  String? yearLevel;
  UserRole? role;

  final List<Appointment> _appointments = [];

  List<Appointment> get appointments => List.unmodifiable(_appointments);

  void loginStudent({
    required String name,
    required String studentCourse,
    required String studentYear,
  }) {
    userName = name.trim();
    course = studentCourse.trim();
    yearLevel = studentYear.trim();
    role = UserRole.student;
    notifyListeners();
  }

  void loginStaff(String name) {
    userName = name.trim();
    course = null;
    yearLevel = null;
    role = UserRole.staff;
    notifyListeners();
  }

  void logout() {
    userName = null;
    course = null;
    yearLevel = null;
    role = null;
    notifyListeners();
  }

  /// Counts how many regular (1–16) tickets were issued for a specific service on a date.
  /// Tickets remain counted even if completed, no-show, or cancelled, and reset the next day.
  int ticketsIssuedOnDate(DateTime date, String service) {
    return _appointments
        .where((a) =>
            !a.isWalkIn &&
            a.service == service &&
            _sameDay(a.dateTime, date))
        .length;
  }

  /// Counts walk-in override tickets issued on a given date across all services.
  int walkInsOnDate(DateTime date) {
    return _appointments
        .where((a) => a.isWalkIn && _sameDay(a.dateTime, date))
        .length;
  }

  /// Counts total booked/walk-in students for a specific service on a given date.
  int countByServiceAndDate(String service, DateTime date) {
    return _appointments
        .where((a) => a.service == service && _sameDay(a.dateTime, date))
        .length;
  }

  List<DateTime> availableSlots(String service, DateTime date) {
    final serviceInfo = services[service];
    if (serviceInfo == null || !serviceInfo.weekdays.contains(date.weekday)) {
      return [];
    }

    if (ticketsIssuedOnDate(date, service) >= dailyTicketLimit) {
      return [];
    }

    // Slots run every 30 minutes from 9:00 a.m. through 3:30 p.m.
    // The last appointment ends by the 4:00 p.m. closing time.
    final slots = <DateTime>[];

    for (var minutesAfterMidnight = 9 * 60;
        minutesAfterMidnight < 16 * 60;
        minutesAfterMidnight += 30) {
      final slot = DateTime(
        date.year,
        date.month,
        date.day,
        minutesAfterMidnight ~/ 60,
        minutesAfterMidnight % 60,
      );

      if (_isSlotAvailable(service, slot)) {
        slots.add(slot);
      }
    }

    return slots;
  }

  bool _isSlotAvailable(String service, DateTime slot) {
    if (ticketsIssuedOnDate(slot, service) >= dailyTicketLimit) return false;

    // A cancelled ticket frees its time slot, though its ticket number remains used for that day.
    final isTaken = _appointments.any(
      (appointment) =>
          !appointment.isWalkIn &&
          appointment.service == service &&
          appointment.dateTime == slot &&
          appointment.status != AppointmentStatus.cancelled,
    );

    // Do not offer times that have already passed today.
    final isInPast = slot.isBefore(DateTime.now());

    return !isTaken && !isInPast;
  }

  DateTime? firstAvailableDate(String service) {
    final today = _dateOnly(DateTime.now());

    for (var offset = 0; offset < 31; offset++) {
      final date = today.add(Duration(days: offset));
      if (availableSlots(service, date).isNotEmpty) return date;
    }

    return null;
  }

  DateTime? nextAvailableSlot(String service) {
    final today = _dateOnly(DateTime.now());

    for (var offset = 0; offset < 31; offset++) {
      final date = today.add(Duration(days: offset));
      final slots = availableSlots(service, date);
      if (slots.isNotEmpty) return slots.first;
    }

    return null;
  }

  String? bookAppointment({
    required String studentName,
    required String studentCourse,
    required String studentYear,
    required String service,
    required DateTime slot,
  }) {
    if (studentName.trim().isEmpty ||
        studentCourse.trim().isEmpty ||
        studentYear.trim().isEmpty) {
      return 'Student name, course, and year level are required.';
    }

    final issuedToday = ticketsIssuedOnDate(slot, service);
    if (issuedToday >= dailyTicketLimit) {
      return 'All 16 $service tickets for this date have already been used.';
    }

    if (!_isSlotAvailable(service, slot)) {
      return 'That time is no longer available. Please choose another.';
    }

    final ticketNumber = issuedToday + 1;

    _appointments.add(
      Appointment(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        ticketNumber: ticketNumber,
        studentName: studentName.trim(),
        course: studentCourse.trim(),
        yearLevel: studentYear.trim(),
        service: service,
        dateTime: slot,
      ),
    );

    notifyListeners();
    return null;
  }

  String? addStaffTicket({
    required String studentName,
    required String service,
    required bool immediateWalkIn,
  }) {
    if (studentName.trim().isEmpty) return 'Enter the student’s name.';

    if (immediateWalkIn) {
      final now = DateTime.now();
      final serviceInfo = services[service];
      if (serviceInfo != null && !serviceInfo.weekdays.contains(now.weekday)) {
        return '$service is not scheduled on ${_weekdayName(now.weekday)}.';
      }

      final walkInNumber = walkInsOnDate(now) + 1;

      _appointments.add(
        Appointment(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          ticketNumber: walkInNumber,
          studentName: studentName.trim(),
          course: 'Walk-in',
          yearLevel: '-',
          service: service,
          dateTime: now,
          isWalkIn: true,
        ),
      );

      notifyListeners();
      return null;
    }

    final slot = nextAvailableSlot(service);
    if (slot == null) {
      return 'No regular slots left. Switch ON "Immediate Walk-in" to override.';
    }

    return bookAppointment(
      studentName: studentName,
      studentCourse: 'Staff-added',
      studentYear: '-',
      service: service,
      slot: slot,
    );
  }

  bool updateStatus(String appointmentId, AppointmentStatus status) {
    final index = _appointments.indexWhere(
      (appointment) => appointment.id == appointmentId,
    );

    if (index == -1) return false;

    final currentStatus = _appointments[index].status;
    final canUpdate = currentStatus == AppointmentStatus.pending ||
        currentStatus == AppointmentStatus.confirmed;

    if (!canUpdate) return false;

    _appointments[index].status = status;
    notifyListeners();
    return true;
  }
}

final MediBookStore store = MediBookStore();

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

bool _sameDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;

String _formatDate(DateTime date) =>
    '${date.month}/${date.day}/${date.year}';

String _formatTime(DateTime date) {
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final period = date.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $period';
}

String _weekdayName(int weekday) {
  const names = {
    DateTime.monday: 'Monday',
    DateTime.tuesday: 'Tuesday',
    DateTime.wednesday: 'Wednesday',
    DateTime.thursday: 'Thursday',
    DateTime.friday: 'Friday',
    DateTime.saturday: 'Saturday',
    DateTime.sunday: 'Sunday',
  };
  return names[weekday] ?? '';
}

String _statusLabel(AppointmentStatus status) {
  switch (status) {
    case AppointmentStatus.pending:
      return 'Pending';
    case AppointmentStatus.confirmed:
      return 'Confirmed';
    case AppointmentStatus.completed:
      return 'Completed';
    case AppointmentStatus.noShow:
      return 'Did not show up';
    case AppointmentStatus.cancelled:
      return 'Cancelled';
  }
}

/// Shows a SnackBar message that automatically disappears after 1.5 seconds
/// and clears any existing snackbar so notifications never stack or stay stuck.
void _showAutoSnackBar(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  if (!context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      duration: const Duration(milliseconds: 1500),
      behavior: SnackBarBehavior.floating,
      backgroundColor: isError ? Colors.red.shade700 : null,
    ),
  );
}

class MediBookApp extends StatelessWidget {
  const MediBookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'MediBook - NTC Clinic',
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: ntcBlue),
            useMaterial3: true,
          ),
          home: store.role == null ? const LoginScreen() : const HomeScreen(),
        );
      },
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _course = TextEditingController();
  final _year = TextEditingController();
  final _password = TextEditingController();

  UserRole _role = UserRole.student;
  bool _shiftGradient = false;

  @override
  void dispose() {
    _username.dispose();
    _course.dispose();
    _year.dispose();
    _password.dispose();
    super.dispose();
  }

  void _login() {
    if (!_formKey.currentState!.validate()) return;

    if (_role == UserRole.student) {
      store.loginStudent(
        name: _username.text,
        studentCourse: _course.text,
        studentYear: _year.text,
      );
      return;
    }

    // Demo staff credentials. Replace with real authentication if required.
    if (_username.text.trim() != 'staff' || _password.text != '1234') {
      _showAutoSnackBar(
        context,
        'Demo staff login: username staff, password 1234.',
        isError: true,
      );
      return;
    }

    store.loginStaff(_username.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(seconds: 4),
        onEnd: () {
          if (mounted) setState(() => _shiftGradient = !_shiftGradient);
        },
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: _shiftGradient ? Alignment.topRight : Alignment.topLeft,
            end: _shiftGradient ? Alignment.bottomLeft : Alignment.bottomRight,
            colors: const [
              Color(0xFF0D47A1),
              Color(0xFF1976D2),
              Color(0xFF64B5F6),
            ],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                elevation: 10,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const CircleAvatar(
                          radius: 38,
                          backgroundColor: ntcBlue,
                          child: Icon(
                            Icons.local_hospital,
                            color: Colors.white,
                            size: 42,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'MediBook',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const Text(
                          'NTC Clinic Appointment System',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.black54),
                        ),
                        const SizedBox(height: 20),
                        DropdownButtonFormField<UserRole>(
                          value: _role,
                          decoration: const InputDecoration(
                            labelText: 'Login as',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: UserRole.student,
                              child: Text('Student'),
                            ),
                            DropdownMenuItem(
                              value: UserRole.staff,
                              child: Text('Clinic staff'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) setState(() => _role = value);
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _username,
                          decoration: InputDecoration(
                            labelText: _role == UserRole.student
                                ? 'Student name'
                                : 'Staff username',
                            border: const OutlineInputBorder(),
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                                  ? 'Enter a name.'
                                  : null,
                        ),
                        if (_role == UserRole.student) ...[
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _course,
                            decoration: const InputDecoration(
                              labelText: 'Course',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                    ? 'Enter your course.'
                                    : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _year,
                            decoration: const InputDecoration(
                              labelText: 'Year level',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                    ? 'Enter your year level.'
                                    : null,
                          ),
                        ] else ...[
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _password,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Staff password',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) =>
                                value == null || value.isEmpty
                                    ? 'Enter the staff password.'
                                    : null,
                          ),
                        ],
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _login,
                          child: const Text('Log in'),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Prototype login only. Demo staff: staff / 1234',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final isStaff = store.role == UserRole.staff;
    final pages = isStaff
        ? const [
            StaffDashboard(),
            StaffHistoryScreen(),
            StaffScheduleScreen(),
          ]
        : const [
            BookingScreen(),
            StudentTicketsScreen(),
          ];
    final labels = isStaff
        ? const ['Active Queue', 'Daily History', 'Schedules']
        : const ['Book Appointment', 'My Tickets'];

    return Scaffold(
      appBar: AppBar(
        title: Text(labels[_index]),
        actions: [
          IconButton(
            tooltip: 'Log out',
            onPressed: store.logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: isStaff
            ? const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard),
                  label: 'Queue',
                ),
                NavigationDestination(
                  icon: Icon(Icons.history),
                  label: 'History',
                ),
                NavigationDestination(
                  icon: Icon(Icons.schedule),
                  label: 'Schedules',
                ),
              ]
            : const [
                NavigationDestination(
                  icon: Icon(Icons.add_circle_outline),
                  label: 'Book',
                ),
                NavigationDestination(
                  icon: Icon(Icons.confirmation_number_outlined),
                  label: 'My Tickets',
                ),
              ],
      ),
    );
  }
}

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  String _selectedService = services.keys.first;
  late DateTime _selectedDate;
  DateTime? _selectedSlot;

  @override
  void initState() {
    super.initState();
    _selectedDate =
        store.firstAvailableDate(_selectedService) ?? _dateOnly(DateTime.now());
  }

  Future<void> _pickDate() async {
    final today = _dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(today) ? today : _selectedDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 30)),
    );

    if (picked != null) {
      setState(() {
        _selectedDate = _dateOnly(picked);
        _selectedSlot = null;
      });
    }
  }

  void _submitBooking() {
    if (_selectedSlot == null) {
      _showAutoSnackBar(
        context,
        'Select an available time first.',
        isError: true,
      );
      return;
    }

    final error = store.bookAppointment(
      studentName: store.userName ?? '',
      studentCourse: store.course ?? '',
      studentYear: store.yearLevel ?? '',
      service: _selectedService,
      slot: _selectedSlot!,
    );

    if (error != null) {
      _showAutoSnackBar(context, error, isError: true);
      setState(() => _selectedSlot = null);
      return;
    }

    setState(() => _selectedSlot = null);
    _showAutoSnackBar(context, 'Your ticket has been booked.');
  }

  @override
  Widget build(BuildContext context) {
    final slots = store.availableSlots(_selectedService, _selectedDate);
    final serviceInfo = services[_selectedService]!;
    final usedTickets =
        store.ticketsIssuedOnDate(_selectedDate, _selectedService);
    final remainingTickets = (dailyTicketLimit - usedTickets).clamp(0, 16);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Welcome, ${store.userName}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          value: _selectedService,
          decoration: const InputDecoration(
            labelText: 'Specialization',
            border: OutlineInputBorder(),
          ),
          items: services.keys
              .map((name) => DropdownMenuItem(value: name, child: Text(name)))
              .toList(),
          onChanged: (value) {
            if (value == null) return;
            setState(() {
              _selectedService = value;
              _selectedDate = store.firstAvailableDate(value) ??
                  _dateOnly(DateTime.now());
              _selectedSlot = null;
            });
          },
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.medical_services, color: ntcBlue),
            title: Text(serviceInfo.doctor),
            subtitle: Text(serviceInfo.office),
            trailing: Chip(
              label: Text(
                '$_selectedService: $remainingTickets / $dailyTicketLimit left',
              ),
            ),
          ),
        ),
        OutlinedButton.icon(
          onPressed: _pickDate,
          icon: const Icon(Icons.calendar_month),
          label: Text(
            'Date: ${_formatDate(_selectedDate)} (${_weekdayName(_selectedDate.weekday)})',
          ),
        ),
        const SizedBox(height: 12),
        Text('Available times (30 minutes each)',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (slots.isEmpty)
          Text(
            remainingTickets == 0
                ? 'All 16 $_selectedService tickets for ${_formatDate(_selectedDate)} have been used. Please choose another date.'
                : 'No times are available for this date. Try another clinic day.',
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: slots.map((slot) {
              return ChoiceChip(
                label: Text(_formatTime(slot)),
                selected: _selectedSlot == slot,
                onSelected: (_) => setState(() => _selectedSlot = slot),
              );
            }).toList(),
          ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _submitBooking,
          icon: const Icon(Icons.confirmation_number),
          label: const Text('Book my ticket'),
        ),
        const SizedBox(height: 8),
        const Text(
          'Clinic hours: 9:00 a.m.–4:00 p.m. • 16 tickets per service daily (resets next day).',
        ),
      ],
    );
  }
}

class StudentTicketsScreen extends StatelessWidget {
  const StudentTicketsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tickets = store.appointments
        .where((ticket) => ticket.studentName == store.userName)
        .toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    if (tickets.isEmpty) {
      return const Center(child: Text('You have no tickets yet.'));
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        if (tickets.any((t) => t.status == AppointmentStatus.noShow))
          const Card(
            child: Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'If you missed an appointment, use Book to choose another '
                'available time today or on a future clinic day.',
              ),
            ),
          ),
        ...tickets.map(
          (ticket) => TicketCard(
            ticket: ticket,
            showStudentDetails: false,
            actions: ticket.status == AppointmentStatus.pending ||
                    ticket.status == AppointmentStatus.confirmed
                ? [
                    TextButton(
                      onPressed: () {
                        store.updateStatus(
                          ticket.id,
                          AppointmentStatus.cancelled,
                        );
                        _showAutoSnackBar(context, 'Ticket cancelled.');
                      },
                      child: const Text('Cancel ticket'),
                    ),
                  ]
                : const [],
          ),
        ),
      ],
    );
  }
}

class StaffDashboard extends StatefulWidget {
  const StaffDashboard({super.key});

  @override
  State<StaffDashboard> createState() => _StaffDashboardState();
}

class _StaffDashboardState extends State<StaffDashboard> {
  DateTime _selectedDate = _dateOnly(DateTime.now());
  String _serviceFilter = 'All';

  Future<void> _pickDate() async {
    final today = _dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: today.subtract(const Duration(days: 30)),
      lastDate: today.add(const Duration(days: 30)),
    );

    if (picked != null) {
      setState(() => _selectedDate = _dateOnly(picked));
    }
  }

  Future<void> _addTicket(BuildContext context) async {
    final nameController = TextEditingController();
    String selectedService = services.keys.first;
    bool isWalkIn = true;
    String? dialogError;

    final added = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Add walk-in / manual ticket'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Student name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedService,
                      decoration: const InputDecoration(
                        labelText: 'Specialization',
                        border: OutlineInputBorder(),
                      ),
                      items: services.keys
                          .map((name) =>
                              DropdownMenuItem(value: name, child: Text(name)))
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            selectedService = value;
                            dialogError = null;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Immediate Walk-in (No Appointment)'),
                      subtitle: Text(
                        isWalkIn
                            ? 'Bypasses time slots & the 16-ticket cap.'
                            : 'Assigns the next available 30-min slot.',
                      ),
                      value: isWalkIn,
                      onChanged: (val) => setDialogState(() {
                        isWalkIn = val;
                        dialogError = null;
                      }),
                    ),
                    if (dialogError != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        dialogError!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Back'),
                ),
                FilledButton(
                  onPressed: () {
                    final error = store.addStaffTicket(
                      studentName: nameController.text,
                      service: selectedService,
                      immediateWalkIn: isWalkIn,
                    );

                    if (error != null) {
                      setDialogState(() => dialogError = error);
                      return;
                    }

                    Navigator.pop(dialogContext, true);
                  },
                  child: const Text('Add ticket'),
                ),
              ],
            );
          },
        );
      },
    );

    if (added == true && mounted) {
      _showAutoSnackBar(this.context, 'Ticket added to the queue.');
    }

    // Wait for the dialog closing animation to finish before disposing
    Future.delayed(const Duration(milliseconds: 300), nameController.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final genCheckupCount =
        store.ticketsIssuedOnDate(_selectedDate, 'General Checkup');
    final dentalCount = store.ticketsIssuedOnDate(_selectedDate, 'Dental');
    final walkInCount = store.walkInsOnDate(_selectedDate);

    // Active Queue only displays Pending or Confirmed tickets for the selected date
    final activeTickets = store.appointments.where((t) {
      final isSameDate = _sameDay(t.dateTime, _selectedDate);
      final isActive = t.status == AppointmentStatus.pending ||
          t.status == AppointmentStatus.confirmed;
      final matchesService =
          _serviceFilter == 'All' || t.service == _serviceFilter;
      return isSameDate && isActive && matchesService;
    }).toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today),
                  label: Text('Date: ${_formatDate(_selectedDate)}'),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () => _addTicket(context),
                icon: const Icon(Icons.person_add),
                label: const Text('Add walk-in'),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Card(
            color: Colors.blue.shade50,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StatBadge(
                    label: 'Gen. Checkup',
                    value: '$genCheckupCount / $dailyTicketLimit',
                  ),
                  _StatBadge(
                    label: 'Dental',
                    value: '$dentalCount / $dailyTicketLimit',
                  ),
                  _StatBadge(
                    label: 'Walk-ins',
                    value: '$walkInCount',
                  ),
                ],
              ),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: ['All', ...services.keys].map((filter) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(filter),
                  selected: _serviceFilter == filter,
                  onSelected: (_) => setState(() => _serviceFilter = filter),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: activeTickets.isEmpty
              ? Center(
                  child: Text(
                    'No active tickets in queue for ${_formatDate(_selectedDate)}.',
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: activeTickets.length,
                  itemBuilder: (context, index) {
                    final ticket = activeTickets[index];
                    return TicketCard(
                      ticket: ticket,
                      showStudentDetails: true,
                      actions: [
                        TextButton(
                          onPressed: () {
                            store.updateStatus(
                              ticket.id,
                              AppointmentStatus.completed,
                            );
                            _showAutoSnackBar(
                              context,
                              'Ticket ${ticket.displayTicket} marked Completed.',
                            );
                          },
                          child: const Text('Complete'),
                        ),
                        TextButton(
                          onPressed: () {
                            store.updateStatus(
                              ticket.id,
                              AppointmentStatus.noShow,
                            );
                            _showAutoSnackBar(
                              context,
                              'Ticket ${ticket.displayTicket} moved to History (Did not show).',
                            );
                          },
                          child: const Text('Did not show'),
                        ),
                        TextButton(
                          onPressed: () {
                            store.updateStatus(
                              ticket.id,
                              AppointmentStatus.cancelled,
                            );
                            _showAutoSnackBar(
                              context,
                              'Ticket ${ticket.displayTicket} cancelled.',
                            );
                          },
                          child: const Text('Cancel'),
                        ),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class StaffHistoryScreen extends StatefulWidget {
  const StaffHistoryScreen({super.key});

  @override
  State<StaffHistoryScreen> createState() => _StaffHistoryScreenState();
}

class _StaffHistoryScreenState extends State<StaffHistoryScreen> {
  DateTime _selectedDate = _dateOnly(DateTime.now());
  String _serviceFilter = 'All';

  Future<void> _pickDate() async {
    final today = _dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: today.subtract(const Duration(days: 60)),
      lastDate: today.add(const Duration(days: 30)),
    );

    if (picked != null) {
      setState(() => _selectedDate = _dateOnly(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final allOnDate = store.appointments
        .where((t) => _sameDay(t.dateTime, _selectedDate))
        .toList();

    final genCheckupTotal =
        allOnDate.where((t) => t.service == 'General Checkup').length;
    final dentalTotal = allOnDate.where((t) => t.service == 'Dental').length;

    // History shows Completed, Did Not Show, and Cancelled tickets for the selected date
    final historyTickets = allOnDate.where((t) {
      final isDone = t.status == AppointmentStatus.completed ||
          t.status == AppointmentStatus.noShow ||
          t.status == AppointmentStatus.cancelled;
      final matchesService =
          _serviceFilter == 'All' || t.service == _serviceFilter;
      return isDone && matchesService;
    }).toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_month),
              label: Text('Select Date: ${_formatDate(_selectedDate)}'),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Card(
            color: Colors.grey.shade100,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StatBadge(
                    label: 'Gen. Checkup Appointed',
                    value: '$genCheckupTotal',
                  ),
                  _StatBadge(
                    label: 'Dental Appointed',
                    value: '$dentalTotal',
                  ),
                ],
              ),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: ['All', ...services.keys].map((filter) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(filter),
                  selected: _serviceFilter == filter,
                  onSelected: (_) => setState(() => _serviceFilter = filter),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: historyTickets.isEmpty
              ? Center(
                  child: Text(
                    'No completed or missed tickets recorded for ${_formatDate(_selectedDate)}.',
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: historyTickets.length,
                  itemBuilder: (context, index) {
                    return TicketCard(
                      ticket: historyTickets[index],
                      showStudentDetails: true,
                      actions: const [],
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _StatBadge extends StatelessWidget {
  const _StatBadge({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: ntcBlue,
                fontWeight: FontWeight.bold,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class StaffScheduleScreen extends StatelessWidget {
  const StaffScheduleScreen({super.key});

  String _days(Set<int> weekdays) {
    const names = {
      DateTime.monday: 'Mon',
      DateTime.tuesday: 'Tue',
      DateTime.wednesday: 'Wed',
      DateTime.thursday: 'Thu',
      DateTime.friday: 'Fri',
      DateTime.saturday: 'Sat',
      DateTime.sunday: 'Sun',
    };

    return weekdays.map((day) => names[day]).join(', ');
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const Card(
          child: ListTile(
            leading: Icon(Icons.access_time, color: ntcBlue),
            title: Text('Clinic hours'),
            subtitle: Text('9:00 a.m.–4:00 p.m. • 30-minute appointments'),
          ),
        ),
        ...services.entries.map((entry) {
          final serviceInfo = entry.value;
          return Card(
            child: ListTile(
              leading: const Icon(Icons.medical_services, color: ntcBlue),
              title: Text(entry.key),
              subtitle: Text(
                '${serviceInfo.doctor}\n'
                '${serviceInfo.office}\n'
                'Schedule: ${_days(serviceInfo.weekdays)}',
              ),
              isThreeLine: true,
            ),
          );
        }),
        const Padding(
          padding: EdgeInsets.all(12),
          child: Text(
            'Maximum 16 tickets per service per clinic day (resets automatically the next day).',
          ),
        ),
      ],
    );
  }
}

class TicketCard extends StatelessWidget {
  const TicketCard({
    required this.ticket,
    required this.showStudentDetails,
    required this.actions,
    super.key,
  });

  final Appointment ticket;
  final bool showStudentDetails;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final serviceInfo = services[ticket.service]!;
    final ticketColor = ticket.isWalkIn ? Colors.deepOrange : ntcBlue;

    return _HoverCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              ticket.isWalkIn
                  ? 'WALK-IN TICKET ${ticket.displayTicket}'
                  : 'TICKET ${ticket.displayTicket}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            Text(
              ticket.displayTicket,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displayMedium?.copyWith(
                    color: ticketColor,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            Text(
              '${ticket.service} • ${_statusLabel(ticket.status)}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              '${_formatDate(ticket.dateTime)} at ${_formatTime(ticket.dateTime)}',
              textAlign: TextAlign.center,
            ),
            Text(
              '${serviceInfo.doctor} • ${serviceInfo.office}',
              textAlign: TextAlign.center,
            ),
            if (showStudentDetails) ...[
              const Divider(),
              Text(
                '${ticket.studentName} • ${ticket.course} • Year ${ticket.yearLevel}',
                textAlign: TextAlign.center,
              ),
            ],
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                children: actions,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HoverCard extends StatefulWidget {
  const _HoverCard({required this.child});

  final Widget child;

  @override
  State<_HoverCard> createState() => _HoverCardState();
}

class _HoverCardState extends State<_HoverCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.symmetric(vertical: 6),
        child: Card(
          elevation: _hovered ? 8 : 2,
          child: widget.child,
        ),
      ),
    );
  }
}
