import 'package:flutter_test/flutter_test.dart';
import 'package:kampusku/models/models.dart';
import 'package:kampusku/utils/logic.dart';

void main() {
  test('IP dihitung dari nilai mutu dan SKS', () {
    final e = [GradeEntry(sks: 3, grade: 'A'), GradeEntry(sks: 3, grade: 'B')];
    expect(Logic.calcIp(e), 3.5);
  });

  test('IPK gabungan', () {
    expect(Logic.calcIpk(prevIpk: 3.0, prevSks: 20, ip: 4.0, sks: 20), 3.5);
  });

  test('IP dibutuhkan untuk target', () {
    final need = Logic.requiredIp(targetIpk: 3.5, currentIpk: 3.0, doneSks: 20, nextSks: 20);
    expect(need, 4.0);
  });

  test('deteksi jadwal bentrok', () {
    const a = Course(id: '1', name: 'A', room: 'R1', weekday: 1, startMin: 480, endMin: 600);
    const b = Course(id: '2', name: 'B', room: 'R2', weekday: 1, startMin: 540, endMin: 660);
    const c = Course(id: '3', name: 'C', room: 'R3', weekday: 1, startMin: 600, endMin: 700);
    expect(Logic.findConflict(b, [a]), isNotNull);
    expect(Logic.findConflict(c, [a]), isNull);
  });

  test('validasi email dan password', () {
    expect(Logic.validateEmail('abc'), isNotNull);
    expect(Logic.validateEmail('a@b.co'), isNull);
    expect(Logic.validatePassword('123'), isNotNull);
  });

  test('label deadline', () {
    final now = DateTime(2026, 12, 1, 10);
    expect(Logic.deadlineLabel(DateTime(2026, 12, 2, 9), now), 'H-1');
    expect(Logic.deadlineLabel(DateTime(2026, 11, 30), now), 'Terlambat');
  });
}
