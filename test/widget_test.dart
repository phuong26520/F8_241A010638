import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:f8_api_bai_viet/data/csdl.dart';
import 'package:f8_api_bai_viet/data/dich_vu_api.dart';
import 'package:f8_api_bai_viet/main.dart';
import 'package:f8_api_bai_viet/models/bai_viet.dart';
import 'package:f8_api_bai_viet/state/kho_bai_viet.dart';

class _CsdlGia implements Csdl {
  List<BaiViet> _luu = const [];
  DateTime? _luc;

  @override
  Future<void> luuDanhSach(List<BaiViet> ds) async {
    _luu = List<BaiViet>.from(ds);
    _luc = DateTime(2026, 12, 18, 9, 30);
  }

  @override
  Future<BanSaoNgoaiTuyen> docDanhSach() async {
    return BanSaoNgoaiTuyen(danhSach: _luu, luuLuc: _luc);
  }
}

void main() {
  test('DichVuApi giai ma UTF-8 va lay danh sach dung', () async {
    final client = MockClient((req) async {
      expect(req.url.queryParameters['_start'], '0');
      expect(req.url.queryParameters['_limit'], '20');
      final jsonText = jsonEncode([
        {
          'id': '1',
          'userId': 2,
          'title': 'Tiếng Việt có dấu',
          'body': 'Nội dung bài viết mẫu',
        },
      ]);
      return http.Response.bytes(utf8.encode(jsonText), 200);
    });

    final api = DichVuApi(client: client);
    final ds = await api.layDanhSach();
    expect(ds.length, 1);
    expect(ds.first.id, 1);
    expect(ds.first.idTacGia, 2);
    expect(ds.first.tieuDe, 'Tiếng Việt có dấu');
    api.dong();
  });

  test('DichVuApi phan biet 404, 5xx, mat mang va timeout', () async {
    final api404 = DichVuApi(
      client: MockClient((_) async => http.Response('Not found', 404)),
    );
    await expectLater(
      api404.layDanhSach(),
      throwsA(
        isA<LoiMang>().having((e) => e.thongDiep, 'thongDiep', contains('404')),
      ),
    );
    api404.dong();

    final api500 = DichVuApi(
      client: MockClient((_) async => http.Response('Server error', 500)),
    );
    await expectLater(
      api500.layDanhSach(),
      throwsA(
        isA<LoiMang>().having((e) => e.thongDiep, 'thongDiep', contains('500')),
      ),
    );
    api500.dong();

    final apiMatMang = DichVuApi(
      client: MockClient((_) async => throw const SocketException('No net')),
    );
    await expectLater(
      apiMatMang.layDanhSach(),
      throwsA(
        isA<LoiMang>().having(
          (e) => e.thongDiep,
          'thongDiep',
          contains('Không có kết nối mạng'),
        ),
      ),
    );
    apiMatMang.dong();

    final apiTimeout = DichVuApi(
      client: MockClient((_) async => throw TimeoutException('Slow')),
    );
    await expectLater(
      apiTimeout.layDanhSach(),
      throwsA(
        isA<LoiMang>().having(
          (e) => e.thongDiep,
          'thongDiep',
          contains('quá chậm'),
        ),
      ),
    );
    apiTimeout.dong();
  });

  test('KhoBaiViet phan trang dung va luu/doc ban sao ngoai tuyen', () async {
    final csdlGia = _CsdlGia();
    int lanGoi = 0;
    final client = MockClient((req) async {
      lanGoi++;
      if (lanGoi == 1) {
        final trang1 = List.generate(
          20,
          (i) => {'id': i + 1, 'userId': 1, 'title': 'Bài ${i + 1}', 'body': 'nd'},
        );
        return http.Response.bytes(utf8.encode(jsonEncode(trang1)), 200);
      }
      if (lanGoi == 2) {
        final trang2 = List.generate(
          5,
          (i) => {'id': 21 + i, 'userId': 1, 'title': 'Bài ${21 + i}', 'body': 'nd'},
        );
        return http.Response.bytes(utf8.encode(jsonEncode(trang2)), 200);
      }
      throw const SocketException('Offline');
    });

    final kho = KhoBaiViet(api: DichVuApi(client: client), csdl: csdlGia);
    await kho.tai();
    expect(kho.trangThai, TrangThai.xong);
    expect(kho.tongSo, 20);
    expect(kho.conDuLieu, isTrue);

    await kho.taiThem();
    expect(kho.tongSo, 25);
    expect(kho.conDuLieu, isFalse);

    kho.datTuKhoa('Bài 25');
    expect(kho.danhSach.map((e) => e.id).toList(), [25]);
    kho.datTuKhoa('');

    await kho.tai(lamMoi: true);
    expect(kho.trangThai, TrangThai.xong);
    expect(kho.tongSo, 25);
    expect(kho.loi, contains('Không có kết nối mạng'));
    kho.dispose();

    final khoOffline = KhoBaiViet(
      api: DichVuApi(
        client: MockClient((_) async => throw const SocketException('Offline')),
      ),
      csdl: csdlGia,
    );
    await khoOffline.tai();
    expect(khoOffline.trangThai, TrangThai.xong);
    expect(khoOffline.tongSo, 25);
    expect(khoOffline.duLieuNgoaiTuyenLuc, isNotNull);
    khoOffline.dispose();
  });

  testWidgets('ManChiTiet hien thi tieu de va noi dung bai viet', (tester) async {
    const bv = BaiViet(
      id: 1,
      idTacGia: 1,
      tieuDe: 'Tiêu đề thử nghiệm',
      noiDung: 'Nội dung chi tiết',
    );
    await tester.pumpWidget(
      const MaterialApp(home: ManChiTiet(baiViet: bv)),
    );
    expect(find.text('Bài #1'), findsOneWidget);
    expect(find.text('Tiêu đề thử nghiệm'), findsOneWidget);
    expect(find.text('Nội dung chi tiết'), findsOneWidget);
  });
}
