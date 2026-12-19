import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../data/firebase_service.dart';
import '../data/notification_service.dart';
import '../domain/booking_logic.dart';
import '../domain/models.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key, required this.space});
  final Space space;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  late DateTime start = _dateOnly(DateTime.now().add(const Duration(days: 1)));
  late DateTime end = _dateOnly(DateTime.now().add(const Duration(days: 2)));
  final note = TextEditingController();
  bool sending = false;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  Future<void> chooseDate(bool isStart) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: isStart ? start : end,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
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
      );

      await FirebaseService().createBookingWithOverlapCheck(booking);
      await NotificationService.showBookingAlert(
        'Booking Request Sent',
        'Requested ${widget.space.title} (${requestedDays.length} day(s)).',
      );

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
          Text(widget.space.title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          ListTile(
            title: const Text('Start date'),
            subtitle: Text(BookingLogic.formatDateKey(start)),
            trailing: const Icon(Icons.calendar_today),
            onTap: () => chooseDate(true),
          ),
          ListTile(
            title: const Text('End date'),
            subtitle: Text(BookingLogic.formatDateKey(end)),
            trailing: const Icon(Icons.calendar_today),
            onTap: () => chooseDate(false),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: note,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Booking note (optional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Estimated total: PKR ${total.toStringAsFixed(0)}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: sending ? null : submit,
            child: Text(sending ? 'Sending...' : 'Send booking request'),
          ),
        ],
      ),
    );
  }
}
