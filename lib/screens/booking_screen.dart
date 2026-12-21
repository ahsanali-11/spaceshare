import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../data/firebase_service.dart';
import '../domain/booking_logic.dart';
import '../domain/models.dart';
import '../providers/app_providers.dart';

class BookingScreen extends ConsumerStatefulWidget {
  const BookingScreen({super.key, required this.space});
  final Space space;

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  late DateTime start = _dateOnly(DateTime.now().add(const Duration(days: 1)));
  late DateTime end = _dateOnly(DateTime.now().add(const Duration(days: 2)));
  final note = TextEditingController();
  bool sending = false;
  List<String> _bookedDates = const [];

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  Set<String> get _unavailableDates => {
        ...widget.space.blockedDates,
        ..._bookedDates,
      };

  @override
  void initState() {
    super.initState();
    _loadBookedDates();
  }

  Future<void> _loadBookedDates() async {
    try {
      final dates = await FirebaseService().getBookedDates(widget.space.id);
      if (mounted) setState(() => _bookedDates = dates);
    } catch (_) {}
  }

  Future<void> chooseDate(bool isStart) async {
    final unavailable = _unavailableDates;
    var candidate = isStart ? start : end;
    for (var i = 0; i < 365; i++) {
      if (!unavailable.contains(BookingLogic.formatDateKey(candidate))) break;
      candidate = candidate.add(const Duration(days: 1));
    }

    final selected = await showDatePicker(
      context: context,
      initialDate: candidate,
      firstDate: _dateOnly(DateTime.now()),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      selectableDayPredicate: (day) =>
          !unavailable.contains(BookingLogic.formatDateKey(day)),
    );
    if (selected != null) {
      setState(() {
        if (isStart) {
          start = _dateOnly(selected);
          if (!end.isAfter(start)) end = start.add(const Duration(days: 1));
        } else if (selected.isAfter(start)) {
          end = _dateOnly(selected);
        }
      });
    }
  }

  // check internet, verify dates are free, and submit booking transaction
  Future<void> submit() async {
    setState(() => sending = true);
    try {
      final connectivity = await Connectivity().checkConnectivity();
      if (connectivity.contains(ConnectivityResult.none)) {
        throw Exception(
          'An internet connection is required to request a booking.',
        );
      }

      final requestedDays = BookingLogic.datesBetween(start, end);
      final blockedConflict = requestedDays.where(
        (d) => widget.space.blockedDates.contains(d),
      );
      if (blockedConflict.isNotEmpty) {
        throw Exception(
          'Selected dates include blocked date ${blockedConflict.first}.',
        );
      }

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('Please login again.');

      final currentProfile = ref.read(currentUserProvider);
      final renterName = currentProfile?.name.isNotEmpty == true
          ? currentProfile!.name
          : (user.displayName?.isNotEmpty == true
              ? user.displayName!
              : (user.email ?? 'Renter'));

      final id = const Uuid().v4();
      final booking = Booking(
        id: id,
        spaceId: widget.space.id,
        spaceTitle: widget.space.title,
        renterId: user.uid,
        ownerId: widget.space.ownerId,
        startDate: start,
        endDate: end,
        totalPrice: BookingLogic.calculateTotal(widget.space, start, end),
        status: BookingStatus.pending,
        note: note.text.trim(),
        renterName: renterName,
        createdAt: DateTime.now(),
      );

      await FirebaseService().createBookingRequest(booking);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Booking request sent to the owner.')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = BookingLogic.calculateTotal(widget.space, start, end);
    return Scaffold(
      appBar: AppBar(title: const Text('Booking request')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            widget.space.title,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            '${widget.space.city} • PKR ${widget.space.price.toStringAsFixed(0)} / day',
            style: const TextStyle(color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => chooseDate(true),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Check-in',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.calendar_today, size: 16),
                              const SizedBox(width: 6),
                              Text(
                                BookingLogic.formatDateKey(start),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => chooseDate(false),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Check-out',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.calendar_today, size: 16),
                              const SizedBox(width: 6),
                              Text(
                                BookingLogic.formatDateKey(end),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: note,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Booking note (optional)',
            ),
          ),
          if (_unavailableDates.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Already booked / unavailable dates',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: BookingLogic.groupDateRanges(_unavailableDates)
                  .map(
                    (r) => Chip(
                      backgroundColor: Colors.red.shade50,
                      side: BorderSide(color: Colors.red.shade300),
                      avatar: Icon(
                        Icons.event_busy,
                        size: 16,
                        color: Colors.red.shade800,
                      ),
                      label: Text(
                        r,
                        style: TextStyle(color: Colors.red.shade800),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Estimated total',
                    style: TextStyle(fontSize: 15, color: Color(0xFF475569)),
                  ),
                  Text(
                    'PKR ${total.toStringAsFixed(0)}',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: const Color(0xFF12345A),
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: sending ? null : submit,
            child: Text(sending ? 'Sending...' : 'Send booking request'),
          ),
        ],
      ),
    );
  }
}
