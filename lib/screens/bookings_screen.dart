import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_providers.dart';
import 'package:flutter/material.dart';

import '../domain/booking_logic.dart';
import '../domain/models.dart';

class BookingsScreen extends ConsumerWidget {
  const BookingsScreen({super.key, required this.user});
  final AppUser user;

  // The repository handles date locks. This screen requests the change and shows the result.
  Future<void> _updateStatus(
    WidgetRef ref,
    BuildContext context,
    Booking booking,
    BookingStatus nextStatus,
  ) async {
    try {
      await ref.read(repositoryProvider).changeStatus(booking, nextStatus);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Booking ${nextStatus.name}.')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyError(e)),
          ),
        );
      }
    }
  }

  // open 1-5 star review dialog and recalculate trust score on submit
  Future<void> _openReviewDialog(
      WidgetRef ref, BuildContext context, Booking booking) async {
    int rating = 5;
    final comment = TextEditingController();
    final isOwner = user.role == UserRole.owner;
    final targetUserId = isOwner ? booking.renterId : booking.ownerId;

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Leave a review'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final star = i + 1;
                  return IconButton(
                    icon: Icon(
                      star <= rating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                    ),
                    onPressed: () => setDialogState(() => rating = star),
                  );
                }),
              ),
              TextField(
                controller: comment,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Comment (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );

    if (submitted != true) {
      comment.dispose();
      return;
    }

    try {
      await ref.read(repositoryProvider).submitReview(
            Review(
              // Using both IDs lets each person review the booking once.
              id: '${booking.id}_${user.id}',
              bookingId: booking.id,
              spaceId: booking.spaceId,
              reviewerId: user.id,
              targetUserId: targetUserId,
              rating: rating,
              comment: comment.text.trim(),
              createdAt: DateTime.now(),
            ),
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Review submitted & Trust Score updated.'),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Could not submit review: ${friendlyError(e)}')),
        );
      }
    } finally {
      comment.dispose();
    }
  }

  Color _statusColor(BookingStatus status) {
    switch (status) {
      case BookingStatus.pending:
        return const Color(0xFF995500);
      case BookingStatus.approved:
        return const Color(0xFF147344);
      case BookingStatus.confirmed:
        return const Color(0xFF006D68);
      case BookingStatus.completed:
        return const Color(0xFF245B99);
      case BookingStatus.rejected:
        return const Color(0xFFB42318);
      case BookingStatus.cancelled:
        return Colors.blueGrey;
    }
  }

  String _statusHint(BookingStatus status, bool isOwner) {
    switch (status) {
      case BookingStatus.pending:
        return isOwner
            ? 'Waiting for your approval'
            : 'Waiting for owner approval';
      case BookingStatus.approved:
        return isOwner
            ? 'Approved — mark paid & confirm when renter pays'
            : 'Approved by owner — pay cash on arrival';
      case BookingStatus.confirmed:
        return 'Confirmed & paid';
      case BookingStatus.completed:
        return 'Stay/event completed';
      case BookingStatus.rejected:
        return 'Declined by owner';
      case BookingStatus.cancelled:
        return 'Booking cancelled';
    }
  }

  Widget _buildActions(
      WidgetRef ref, BuildContext context, Booking booking, bool isOwner) {
    final buttons = <Widget>[];

    if (isOwner) {
      if (booking.status == BookingStatus.pending) {
        buttons.addAll([
          FilledButton.tonal(
            onPressed: () =>
                _updateStatus(ref, context, booking, BookingStatus.approved),
            child: const Text('Approve'),
          ),
          TextButton(
            onPressed: () =>
                _updateStatus(ref, context, booking, BookingStatus.rejected),
            child: const Text('Reject'),
          ),
        ]);
      } else if (booking.status == BookingStatus.approved) {
        buttons.addAll([
          FilledButton(
            onPressed: () =>
                _updateStatus(ref, context, booking, BookingStatus.confirmed),
            child: const Text('Mark paid & confirm'),
          ),
          TextButton(
            onPressed: () =>
                _updateStatus(ref, context, booking, BookingStatus.cancelled),
            child: const Text('Cancel'),
          ),
        ]);
      } else if (booking.status == BookingStatus.confirmed) {
        buttons.add(
          FilledButton.tonal(
            onPressed: () =>
                _updateStatus(ref, context, booking, BookingStatus.completed),
            child: const Text('Mark completed'),
          ),
        );
      }
    } else {
      if (booking.status == BookingStatus.pending ||
          booking.status == BookingStatus.approved) {
        buttons.add(
          TextButton(
            onPressed: () =>
                _updateStatus(ref, context, booking, BookingStatus.cancelled),
            child: const Text('Cancel booking'),
          ),
        );
      }
    }

    if (BookingLogic.canReview(booking.status)) {
      buttons.add(
        OutlinedButton.icon(
          onPressed: () => _openReviewDialog(ref, context, booking),
          icon: const Icon(Icons.star_outline, size: 18),
          label: const Text('Leave review'),
        ),
      );
    }

    if (buttons.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Wrap(spacing: 8, runSpacing: 6, children: buttons),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOwner = user.role == UserRole.owner;

    return Scaffold(
      appBar: AppBar(title: const Text('Bookings')),
      body: StreamBuilder<List<Booking>>(
        stream: ref
            .watch(repositoryProvider)
            .watchBookings(uid: user.id, owner: isOwner),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(friendlyError(snapshot.error!)));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snapshot.data!
            ..sort((a, b) {
              final aTime = a.createdAt ?? a.startDate;
              final bTime = b.createdAt ?? b.startDate;
              return bTime.compareTo(aTime);
            });

          if (items.isEmpty) {
            return Center(
                child: Text(isOwner
                    ? 'New requests will appear here.'
                    : 'Explore spaces to make your first booking.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final booking = items[index];
              final statusColor = _statusColor(booking.status);

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: FutureBuilder<AppUser?>(
                    future: isOwner && booking.renterName.isEmpty
                        ? ref.read(repositoryProvider).getUser(booking.renterId)
                        : null,
                    builder: (context, userSnap) {
                      final requesterName = booking.renterName.isNotEmpty
                          ? booking.renterName
                          : (userSnap.data?.name.isNotEmpty == true
                              ? userSnap.data!.name
                              : userSnap.data?.email ?? 'Renter');

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  booking.spaceTitle.isEmpty
                                      ? 'Space booking'
                                      : booking.spaceTitle,
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  booking.status.name.toUpperCase(),
                                  style: TextStyle(
                                    color: statusColor,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          if (isOwner) Text('Requested by: $requesterName'),
                          Text(
                            'Dates: ${BookingLogic.formatDateKey(booking.startDate)} → '
                            '${BookingLogic.formatDateKey(booking.endDate)}',
                          ),
                          Text(
                            'Total: PKR ${booking.totalPrice.toStringAsFixed(0)}',
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _statusHint(booking.status, isOwner),
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: statusColor),
                          ),
                          if (booking.note.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Note: ${booking.note}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                          _buildActions(ref, context, booking, isOwner),
                        ],
                      );
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
