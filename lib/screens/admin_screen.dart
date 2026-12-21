import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../core/space_image.dart';
import '../domain/booking_logic.dart';
import '../domain/models.dart';

// admin overview screen showing all listings, bookings, and users live from firestore
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Overview'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.home_work_outlined), text: 'Listings'),
              Tab(icon: Icon(Icons.calendar_month_outlined), text: 'Bookings'),
              Tab(icon: Icon(Icons.people_outline), text: 'Users'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // tab 1: all listings (active + archived) with archive toggle
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: db.collection('spaces').snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final spaces = snap.data!.docs
                    .map((d) => Space.fromMap(d.data(), docId: d.id))
                    .toList();
                return _CountList(
                  label: '${spaces.length} total listings',
                  itemCount: spaces.length,
                  itemBuilder: (_, i) {
                    final s = spaces[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SpaceImage(
                            source: s.allImages.isNotEmpty ? s.allImages.first : '',
                            width: 48,
                            height: 48,
                          ),
                        ),
                        title: Text(s.title),
                        subtitle: Text(
                          '${s.city} • Host: ${s.ownerName.isEmpty ? s.ownerId : s.ownerName}\n'
                          'PKR ${s.price.toStringAsFixed(0)}/day • ${s.isArchived ? 'ARCHIVED' : 'ACTIVE'}',
                        ),
                        isThreeLine: true,
                        trailing: IconButton(
                          tooltip: s.isArchived ? 'Restore' : 'Archive',
                          icon: Icon(
                            s.isArchived ? Icons.unarchive_outlined : Icons.archive_outlined,
                          ),
                          onPressed: () => db
                              .collection('spaces')
                              .doc(s.id)
                              .update({'isArchived': !s.isArchived}),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            // tab 2: all bookings sorted newest-first
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: db.collection('bookings').snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final bookings = snap.data!.docs
                    .map((d) => Booking.fromMap(d.data(), docId: d.id))
                    .toList()
                  ..sort((a, b) => (b.createdAt ?? b.startDate)
                      .compareTo(a.createdAt ?? a.startDate));
                return _CountList(
                  label: '${bookings.length} total bookings',
                  itemCount: bookings.length,
                  itemBuilder: (_, i) {
                    final b = bookings[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        title: Text(b.spaceTitle.isEmpty ? b.spaceId : b.spaceTitle),
                        subtitle: Text(
                          'Renter: ${b.renterName.isEmpty ? b.renterId : b.renterName}\n'
                          '${BookingLogic.formatDateKey(b.startDate)} → ${BookingLogic.formatDateKey(b.endDate)} • PKR ${b.totalPrice.toStringAsFixed(0)}',
                        ),
                        isThreeLine: true,
                        trailing: Chip(label: Text(b.status.name.toUpperCase())),
                      ),
                    );
                  },
                );
              },
            ),
            // tab 3: all registered users and their trust scores
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: db.collection('users').snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final users = snap.data!.docs
                    .map((d) => AppUser.fromMap(d.data(), docId: d.id))
                    .toList();
                return _CountList(
                  label: '${users.length} total users',
                  itemCount: users.length,
                  itemBuilder: (_, i) {
                    final u = users[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: ClipOval(
                          child: SpaceImage(
                            source: u.photoUrl,
                            width: 40,
                            height: 40,
                            fallbackIconSize: 22,
                          ),
                        ),
                        title: Text(u.name.isEmpty ? u.email : u.name),
                        subtitle: Text('${u.email} • Trust ${u.trustScore}/100'),
                        trailing: Chip(label: Text(u.role.name.toUpperCase())),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CountList extends StatelessWidget {
  const _CountList({
    required this.label,
    required this.itemCount,
    required this.itemBuilder,
  });

  final String label;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(label, style: Theme.of(context).textTheme.titleSmall),
        ),
        Expanded(
          child: itemCount == 0
              ? const Center(child: Text('No records yet.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: itemCount,
                  itemBuilder: itemBuilder,
                ),
        ),
      ],
    );
  }
}
