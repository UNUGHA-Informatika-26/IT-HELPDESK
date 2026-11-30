import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:it_helpdesk_flutter/core/constants/app_constants.dart';
import 'package:it_helpdesk_flutter/data/local/app_database.dart';
import 'package:it_helpdesk_flutter/data/local/local_cache.dart';
import 'package:it_helpdesk_flutter/data/local/local_model_mapper.dart';
import 'package:it_helpdesk_flutter/data/local/sqlite_local_cache.dart';
import 'package:it_helpdesk_flutter/models/app_user.dart';
import 'package:it_helpdesk_flutter/models/ticket.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database database;
  late SqliteLocalCache cache;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    database = await AppDatabase.open(
      databasePath: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    cache = SqliteLocalCache(openDatabase: () async => database);
  });

  tearDown(() async {
    await database.close();
  });

  test('saves and reads tickets, replacing an existing ticket by ID', () async {
    final ticket = _ticket(title: 'Pertama');
    await cache.saveTicket('user-1', ticket);
    await cache.saveTicket('user-1', _ticket(title: 'Diperbarui'));

    final result = await cache.getTickets('user-1');

    expect(result, hasLength(1));
    expect(result.single.title, 'Diperbarui');
  });

  test('saves and reads a profile with a UTC creation date', () async {
    final user = _user(createdAt: DateTime.utc(2026, 11, 21, 8, 30));

    await cache.saveProfile(user);
    final result = await cache.getProfile(user.uid);

    expect(result?.createdAt, user.createdAt);
    expect(result?.createdAt?.isUtc, isTrue);
  });

  test('serializes DateTime and Timestamp values in outbox payloads', () async {
    final date = DateTime.utc(2026, 11, 21, 8, 30);
    final item = OutboxItem(
      localId: 'local-1',
      uid: 'user-1',
      action: OutboxActionType.create,
      ticketId: 'ticket-1',
      payload: {
        'createdAt': date,
        'nested': [Timestamp.fromDate(date)],
      },
      createdAt: date,
    );

    final row = LocalModelMapper.outboxToRow(item);
    final result = LocalModelMapper.outboxFromRow(row);

    expect(
      result.payload,
      {
        'createdAt': date.toIso8601String(),
        'nested': [date.toIso8601String()],
      },
    );
  });

  test('deletes only the selected uid data and outbox', () async {
    await cache.saveTicket('user-1', _ticket());
    await cache.saveTicket('user-2', _ticket(id: 'ticket-2'));
    await cache.enqueue(
      OutboxItem(
        localId: 'local-1',
        uid: 'user-1',
        action: OutboxActionType.create,
        ticketId: 'ticket-1',
        payload: const {},
        createdAt: DateTime.utc(2026),
      ),
    );

    await cache.clearUser('user-1');

    expect(await cache.getTickets('user-1'), isEmpty);
    expect(await cache.getOutbox('user-1'), isEmpty);
    expect((await cache.getTickets('user-2')).single.id, 'ticket-2');
  });
}

AppUser _user({DateTime? createdAt}) => AppUser(
      uid: 'user-1',
      name: 'Ayu Lestari',
      email: 'ayu@example.com',
      role: UserRoles.employee,
      companyId: 'company-1',
      companyCode: 'IT001',
      status: AccountStatuses.active,
      department: 'Operasional',
      createdAt: createdAt,
    );

Ticket _ticket({String id = 'ticket-1', String title = 'Tiket'}) => Ticket(
      id: id,
      ticketNumber: 'HD-TICKET',
      title: title,
      description: 'Deskripsi',
      category: 'Printer',
      priority: 'Biasa',
      status: TicketStatuses.waiting,
      userId: 'user-1',
      userName: 'Pengguna',
      companyId: 'company-1',
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
    );
