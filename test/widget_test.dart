import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:campus_report/main.dart';
import 'package:campus_report/ui/detail/report_detail_screen.dart';
import 'package:campus_report/ui/form/report_form_screen.dart';
import 'package:campus_report/ui/widgets/report_card.dart';

import 'api_fixture.dart';

void main() {
  Future<void> tapLabel(WidgetTester tester, String label) async {
    final target = find.text(label);
    if (target.evaluate().length == 1 &&
        target.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
    }
    await tester.tap(target.hitTestable());
    await tester.pumpAndSettle();
  }

  Future<void> login(WidgetTester tester, String role) async {
    await tapLabel(tester, role);
    await tapLabel(tester, 'Masuk Sekarang');
  }

  Future<void> logout(WidgetTester tester) async {
    await tapLabel(tester, 'Profil');
    await tapLabel(tester, 'Keluar Akun');
  }

  void phoneSize(WidgetTester tester) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets(
    'rejects wrong credentials and opens the profile for a demo account',
    (tester) async {
      phoneSize(tester);
      await tester.pumpWidget(CampusReportApp(client: testClient()));
      await tapLabel(tester, 'Mahasiswa');
      await tester.enterText(find.byType(TextFormField).at(1), 'salah');
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk Sekarang'));
      await tester.pumpAndSettle();
      expect(find.text('Email atau kata sandi tidak cocok.'), findsOneWidget);

      await login(tester, 'Mahasiswa');
      await tapLabel(tester, 'Profil');
      expect(find.text('mahasiswa@demo.campus'), findsOneWidget);
    },
  );

  testWidgets(
    'combines search with status, then creates, edits, tracks and deletes a report',
    (tester) async {
      phoneSize(tester);
      await tester.pumpWidget(CampusReportApp(client: testClient()));
      await login(tester, 'Mahasiswa');

      await tester.enterText(find.byType(TextField), '  gEduNg a  ');
      await tester.pumpAndSettle();
      expect(find.byType(ReportCard), findsOneWidget);
      await tester.tap(find.byTooltip('Filter laporan'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Selesai'));
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Terapkan filter');
      expect(
        find.textContaining('Tidak ada laporan yang cocok'),
        findsOneWidget,
      );

      await tester.tap(find.text('Reset filter').first);
      await tester.pumpAndSettle();

      await tapLabel(tester, 'Buat laporan baru');
      await tapLabel(tester, 'Kirim Laporan Fasilitas');
      expect(find.text('Kolom ini wajib diisi.'), findsNWidgets(3));
      final formFields = find.descendant(
        of: find.byType(ReportFormScreen),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(formFields.at(0), 'Lampu koridor mati');
      await tester.enterText(formFields.at(1), 'Gedung C');
      await tester.enterText(formFields.at(2), 'Lampu dekat tangga mati.');
      await tapLabel(tester, 'Kirim Laporan Fasilitas');
      expect(find.text('Laporan CR-004 terkirim.'), findsOneWidget);

      await tapLabel(tester, 'Lihat laporan');
      await tapLabel(tester, 'Edit laporan');
      await tester.enterText(formFields.at(0), 'Lampu tangga mati');
      await tapLabel(tester, 'Simpan perubahan');
      final detail = find.byType(ReportDetailScreen);
      expect(
        find.descendant(of: detail, matching: find.text('Lampu tangga mati')),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await logout(tester);

      await login(tester, 'Petugas');
      await tapLabel(tester, 'Lampu tangga mati');
      expect(find.text('Edit laporan'), findsNothing);
      await tapLabel(tester, 'Tandai Diproses');
      expect(
        find.textContaining('Petugas sedang menangani laporan.'),
        findsOneWidget,
      );
      await tapLabel(tester, 'Tandai Selesai');
      expect(
        find.textContaining('Penanganan laporan sudah selesai.'),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await logout(tester);

      await login(tester, 'Mahasiswa');
      await tapLabel(tester, 'Laporan Saya');
      final trackedReport = find.text('Lampu tangga mati');
      await tester.ensureVisible(trackedReport);
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Lampu tangga mati');
      await tapLabel(tester, 'Hapus laporan');
      await tapLabel(tester, 'Batal');
      expect(detail, findsOneWidget);
      await tapLabel(tester, 'Hapus laporan');
      await tapLabel(tester, 'Hapus');
      expect(trackedReport, findsNothing);
    },
  );
  for (final size in [const Size(320, 640), const Size(1280, 800)]) {
    testWidgets('loads the dashboard and report form at $size', (tester) async {
      phoneSize(tester);
      tester.view.physicalSize = size;
      await tester.pumpWidget(CampusReportApp(client: testClient()));
      await login(tester, 'Mahasiswa');
      expect(find.byType(ReportCard), findsNWidgets(3));
      await tapLabel(tester, 'Buat laporan baru');
      await tapLabel(tester, 'Kirim Laporan Fasilitas');
      expect(find.text('Kolom ini wajib diisi.'), findsNWidgets(3));
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Proyektor tidak menyala');
      expect(find.text('Tahap saat ini'), findsOneWidget);
    });
  }

  testWidgets('offers retry and clears protected routes on expired session', (
    tester,
  ) async {
    phoneSize(tester);
    await tester.pumpWidget(
      CampusReportApp(client: testClient(listFailures: [503, 401])),
    );
    await login(tester, 'Mahasiswa');
    expect(find.text('Gagal memuat laporan'), findsOneWidget);
    await tapLabel(tester, 'Coba lagi');
    expect(find.text('Sesi berakhir. Silakan masuk kembali.'), findsOneWidget);
    expect(find.byType(ReportCard), findsNothing);
  });
}
