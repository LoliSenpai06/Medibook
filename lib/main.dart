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
    weekdays: {DateTime.monday, DateTime.wednesday, DateTime.friday},
  ),
  'Dental': ClinicService(
    doctor: 'Dr. B. Reyes',
    office: 'Clinic Office 2',
    weekdays: {DateTime.tuesday, DateTime.thursday},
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
  });

  final String id;
  final int ticketNumber;
  final String studentName;
  final String course;
  final String yearLevel;
  final String service;
  final DateTime dateTime;
  AppointmentStatus status = AppointmentStatus.pending;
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

  List<DateTime> availableSlots(String service, DateTime date) {
    final serviceInfo = services[service];
    if (serviceInfo == null || !serviceInfo.weekdays.contains(date.weekday)) {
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
    final dayCount = _appointments
        .where((appointment) => _sameDay(appointment.dateTime, slot))
        .length;

    if (dayCount >= dailyTicketLimit) return false;

    // A cancelled ticket frees its time slot.
    final isTaken = _appointments.any(
      (appointment) =>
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

    if (!_isSlotAvailable(service, slot)) {
      return 'That time is no longer available. Please choose another.';
    }

    final ticketNumber = _appointments
            .where((appointment) => _sameDay(appointment.dateTime, slot))
            .length +
        1;

    if (ticketNumber > dailyTicketLimit) {
      return 'The clinic has reached its 16-ticket daily limit.';
    }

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
  }) {
    if (studentName.trim().isEmpty) return 'Enter the student’s name.';

    final slot = nextAvailableSlot(service);
    if (slot == null) {
      return 'No available times were found in the next 30 days.';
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

class MediBookApp extends StatelessWidget {
  const MediBookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'MediBook',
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Demo staff login: username staff, password 1234.'),
        ),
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
                                ? 'Student username'
                                : 'Staff username',
                            border: const OutlineInputBorder(),
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                                  ? 'Enter a username.'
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
        ? const [StaffDashboard(), StaffScheduleScreen()]
        : const [BookingScreen(), StudentTicketsScreen()];
    final labels = isStaff
        ? const ['Staff Dashboard', 'Schedules']
        : const ['Book', 'My Tickets'];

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
                  label: 'Dashboard',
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select an available time first.')),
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      setState(() => _selectedSlot = null);
      return;
    }

    setState(() => _selectedSlot = null);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Your ticket has been booked.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final slots = store.availableSlots(_selectedService, _selectedDate);
    final serviceInfo = services[_selectedService]!;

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
          ),
        ),
        OutlinedButton.icon(
          onPressed: _pickDate,
          icon: const Icon(Icons.calendar_month),
          label: Text('Date: ${_formatDate(_selectedDate)}'),
        ),
        const SizedBox(height: 12),
        Text('Available times (30 minutes each)',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (slots.isEmpty)
          const Text(
            'No times are available for this date. Try another clinic day.',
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
          'Clinic hours: 9:00 a.m.–4:00 p.m. Maximum 16 tickets per day.',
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

class StaffDashboard extends StatelessWidget {
  const StaffDashboard({super.key});

  Future<void> _addTicket(BuildContext context) async {
    final nameController = TextEditingController();
    String selectedService = services.keys.first;

    final added = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Add a ticket'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Student name',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: selectedService,
                    decoration: const InputDecoration(
                      labelText: 'Specialization',
                    ),
                    items: services.keys
                        .map((name) =>
                            DropdownMenuItem(value: name, child: Text(name)))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => selectedService = value);
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  const Text('The next available slot will be assigned.'),
                ],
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
                    );

                    if (error != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(error)),
                      );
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

    nameController.dispose();

    if (added == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ticket added to the queue.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tickets = store.appointments.toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _addTicket(context),
              icon: const Icon(Icons.add),
              label: const Text('Add ticket if a time is available'),
            ),
          ),
        ),
        Expanded(
          child: tickets.isEmpty
              ? const Center(child: Text('No tickets have been booked.'))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: tickets.length,
                  itemBuilder: (context, index) {
                    final ticket = tickets[index];
                    final canUpdate =
                        ticket.status == AppointmentStatus.pending ||
                            ticket.status == AppointmentStatus.confirmed;

                    return TicketCard(
                      ticket: ticket,
                      showStudentDetails: true,
                      actions: canUpdate
                          ? [
                              TextButton(
                                onPressed: () => store.updateStatus(
                                  ticket.id,
                                  AppointmentStatus.completed,
                                ),
                                child: const Text('Complete'),
                              ),
                              TextButton(
                                onPressed: () => store.updateStatus(
                                  ticket.id,
                                  AppointmentStatus.noShow,
                                ),
                                child: const Text('Did not show'),
                              ),
                              TextButton(
                                onPressed: () => store.updateStatus(
                                  ticket.id,
                                  AppointmentStatus.cancelled,
                                ),
                                child: const Text('Cancel'),
                              ),
                            ]
                          : const [],
                    );
                  },
                ),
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
          child: Text('Maximum 16 tickets per clinic day.'),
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

    return _HoverCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              'TICKET ${ticket.ticketNumber}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            Text(
              '${ticket.ticketNumber}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displayMedium?.copyWith(
                    color: ntcBlue,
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
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: AnimatedScale(
        scale: _hovering ? 1.015 : 1,
        duration: const Duration(milliseconds: 160),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          margin: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: _hovering ? const Color(0xFFEAF3FF) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _hovering ? ntcBlue : Colors.black12,
            ),
            boxShadow: _hovering
                ? const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ]
                : const [],
          ),
          child: widget.child,
        ),
      ),
    );
  }
}