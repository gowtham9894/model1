import 'package:sqflite_common/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../database/powerplan_database.dart';
import '../models/bill_record.dart';

class BillRepository {
  BillRepository(this.database);

  final PowerPlanDatabase database;
  final Uuid _uuid = const Uuid();

  Future<BillRecord> saveBill(BillRecord bill) async {
    bill.validate();
    final record = bill.id.isEmpty
        ? BillRecord(
            id: _uuid.v4(),
            billingPeriodStart: bill.billingPeriodStart,
            billingPeriodEnd: bill.billingPeriodEnd,
            unitsConsumed: bill.unitsConsumed,
            energyCharges: bill.energyCharges,
            fixedCharges: bill.fixedCharges,
            additionalCharges: bill.additionalCharges,
            taxes: bill.taxes,
            totalBill: bill.totalBill,
            tariffReference: bill.tariffReference,
            calculationDate: bill.calculationDate,
            actualBillAmount: bill.actualBillAmount,
            breakdownJson: bill.breakdownJson,
            tariffVersion: bill.tariffVersion,
            source: bill.source,
            additionalMetadata: bill.additionalMetadata,
            duplicateKey: bill.duplicateKey,
          )
        : bill;
    final db = await database.database;
    if (record.duplicateKey != null) {
      final existing = await db.query(
        'bills',
        where: 'duplicate_key = ?',
        whereArgs: [record.duplicateKey],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        throw StateError('This bill has already been saved.');
      }
    }
    await db.insert(
      'bills',
      record.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    return record;
  }

  Future<List<BillRecord>> getBills() async {
    final db = await database.database;
    final rows =
        await db.query('bills', orderBy: 'billing_period_end DESC');
    return rows.map(BillRecord.fromMap).toList();
  }

  Future<BillRecord?> getBillById(String id) async {
    final db = await database.database;
    final rows =
        await db.query('bills', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : BillRecord.fromMap(rows.first);
  }

  Future<BillRecord> updateBill(BillRecord bill) async {
    bill.validate();
    final db = await database.database;
    final count = await db.update(
      'bills',
      bill.toMap(),
      where: 'id = ?',
      whereArgs: [bill.id],
    );
    if (count == 0) throw StateError('Bill not found: ${bill.id}');
    return bill;
  }

  Future<void> deleteBill(String id) async {
    final db = await database.database;
    await db.delete('bills', where: 'id = ?', whereArgs: [id]);
  }
}
