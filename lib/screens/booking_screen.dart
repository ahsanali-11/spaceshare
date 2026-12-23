import 'package:connectivity_plus/connectivity_plus.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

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
      final dates =
          await ref.read(repositoryProvider).getBookedDates(widget.space.id);
      if (mounted) setState(() => _bookedDates = dates);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(friendlyError(e))));
      }
    }
  }

  Future<void> chooseDate(bool isStart) async {
    final unavailable = _unavailableDates;
    final today = _dateOnly(DateTime.now());
    final last = today.add(const Duration(days: 365));
    final first = isStart ? today : start.add(const Duration(days: 1));
    final limit = isStart ? last.subtract(const Duration(days: 1)) : last;
    // Checkout is exclusive. Another stay can begin on our checkout day.
    bool selectable(DateTime day) => isStart
        ? !unavailable.contains(BookingLogic.formatDateKey(day))
        : !BookingLogic.datesBetween(start, day).any(unavailable.contains);
    var candidate = isStart ? start : end;
    if (candidate.isBefore(first) ||
        candidate.isAfter(limit) ||
        !selectable(candidate)) candidate = first;
    while (!candidate.isAfter(limit) && !selectable(candidate)) {
      candidate = candidate.add(const Duration(days: 1));
    }
    if (candidate.isAfter(limit)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('No available dates. Choose a different start or space.')));
      return;
    }
    final selected = await showDatePicker(
        context: context,
        initialDate: candidate,
        firstDate: first,
        lastDate: limit,
        selectableDayPredicate: selectable);
    if (mounted && selected != null) {
      setState(() {
        if (isStart) {
          start = _dateOnly(selected);
          if (!end.isAfter(start) ||
              BookingLogic.datesBetween(start, end).any(unavailable.contains)) {
            end = start.add(const Duration(days: 1));
          }
        } else {
          end = _dateOnly(selected);
        }
      });
    }
  }

  // Check dates here for quick feedback. The server checks again before saving.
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
      final currentProfile = ref.read(currentUserProvider);
      if (currentProfile == null) throw Exception('Please sign in again.');
      final renterName = currentProfile.name.isEmpty
          ? currentProfile.email
          : currentProfile.name;

      final id = const Uuid().v4();
      final booking = Booking(
        id: id,
        spaceId: widget.space.id,
        spaceTitle: widget.space.title,
        renterId: currentProfile.id,
        ownerId: widget.space.ownerId,
        startDate: start,
        endDate: end,
        totalPrice: BookingLogic.calculateTotal(widget.space, start, end),
        status: BookingStatus.pending,
        note: note.text.trim(),
        renterName: renterName,
        createdAt: DateTime.now(),
      );

      await ref.read(repositoryProvider).createBookingRequest(booking);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Booking request sent to the owner.')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyError(e))),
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
    final days = BookingLogic.datesBetween(start, end).length;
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
          Card(
              child: Column(children: [
            for (final arrival in [true, false])
              ListTile(
                  leading: const Icon(Icons.date_range_outlined),
                  title: Text(arrival ? 'Check-in' : 'Check-out'),
                  subtitle:
                      Text(BookingLogic.formatDateKey(arrival ? start : end)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => chooseDate(arrival))
          ])),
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
                  Expanded(
                      child: Text(
                          'PKR ${widget.space.price.toStringAsFixed(0)} \u00d7 $days ${days == 1 ? 'day' : 'days'}')),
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
            onPressed:
                sending || ref.watch(connectionProvider).valueOrNull == false
                    ? null
                    : submit,
            child: Text(ref.watch(connectionProvider).valueOrNull == false
                ? 'Connect to send request'
                : sending
                    ? 'Sending...'
                    : 'Send booking request'),
          ),
        ],
      ),
    );
  }
}
