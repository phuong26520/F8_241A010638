// lib/state/kho_bai_viet.dart
//
// QUẢN LÝ TRẠNG THÁI bằng ChangeNotifier — lớp có sẵn của Flutter,
// không cần cài thêm gói nào.
//
// Vì sao không dùng setState như các lab trước?
//   - setState chỉ vẽ lại ĐÚNG widget đang chứa nó. Khi ba màn hình cùng
//     cần biết "đang tải hay chưa", setState bắt bạn truyền cờ đó đi khắp nơi.
//   - ChangeNotifier tách DỮ LIỆU ra khỏi GIAO DIỆN: kho giữ dữ liệu và
//     gọi notifyListeners(); widget nào đang nghe thì tự vẽ lại.
//   - Kho là lớp Dart thuần nên unit test được, không cần dựng giao diện.

import 'package:flutter/foundation.dart';

import '../data/csdl.dart';
import '../data/dich_vu_api.dart';
import '../models/bai_viet.dart';

enum TrangThai { banDau, dangTai, xong, loi }

class KhoBaiViet extends ChangeNotifier {
  static const int _soLuongMoiTrang = 20;

  final DichVuApi _api;
  final Csdl? _csdl;

  KhoBaiViet({DichVuApi? api, Csdl? csdl, bool dungNgoaiTuyen = true})
      : _api = api ?? DichVuApi(),
        _csdl = csdl ?? (dungNgoaiTuyen ? Csdl.instance : null);

  TrangThai _trangThai = TrangThai.banDau;
  List<BaiViet> _tatCa = const [];
  String _loi = '';
  String _tuKhoa = '';
  bool _dangTaiThem = false;
  bool _conDuLieu = true;
  DateTime? _duLieuNgoaiTuyenLuc;

  TrangThai get trangThai => _trangThai;
  String get loi => _loi;
  String get tuKhoa => _tuKhoa;
  bool get dangTaiThem => _dangTaiThem;
  bool get conDuLieu => _conDuLieu;
  DateTime? get duLieuNgoaiTuyenLuc => _duLieuNgoaiTuyenLuc;

  /// Danh sách ĐÃ LỌC để màn hình vẽ. Việc lọc nằm ở đây, không nằm trong
  /// build() của widget — build() có thể bị gọi hàng chục lần mỗi giây.
  List<BaiViet> get danhSach {
    if (_tuKhoa.trim().isEmpty) return _tatCa;
    final k = _tuKhoa.toLowerCase();
    return _tatCa
        .where((b) =>
            b.tieuDe.toLowerCase().contains(k) ||
            b.noiDung.toLowerCase().contains(k))
        .toList();
  }

  int get tongSo => _tatCa.length;

  Future<void> tai({bool lamMoi = false}) async {
    // Đang tải rồi thì đừng gọi chồng lên nhau.
    if (_trangThai == TrangThai.dangTai) return;

    // Khi kéo để làm mới, giữ nguyên danh sách cũ trên màn hình
    // thay vì xóa trắng rồi hiện vòng xoay — người dùng đỡ chói mắt.
    if (!lamMoi) {
      _trangThai = TrangThai.dangTai;
      notifyListeners();
    }

    try {
      final kq = await _api.layDanhSach(batDau: 0, soLuong: _soLuongMoiTrang);
      _tatCa = kq;
      _conDuLieu = kq.length == _soLuongMoiTrang;
      _duLieuNgoaiTuyenLuc = null;
      _loi = '';
      _trangThai = TrangThai.xong;
      await _luuNgoaiTuyen(kq);
    } on LoiMang catch (e) {
      _loi = e.thongDiep;
      await _xuLyKhiLoiMang();
    } catch (e) {
      _loi = 'Lỗi không lường trước: $e';
      await _xuLyKhiLoiMang();
    }
    notifyListeners();
  }

  Future<void> _xuLyKhiLoiMang() async {
    if (_tatCa.isNotEmpty) {
      // Có dữ liệu cũ thì vẫn hiện, chỉ báo lỗi bằng SnackBar.
      _trangThai = TrangThai.xong;
      return;
    }
    final banSao = await _docNgoaiTuyen();
    if (banSao != null && banSao.danhSach.isNotEmpty) {
      _tatCa = banSao.danhSach;
      _duLieuNgoaiTuyenLuc = banSao.luuLuc;
      _conDuLieu = false;
      _trangThai = TrangThai.xong;
    } else {
      _trangThai = TrangThai.loi;
    }
  }

  Future<void> _luuNgoaiTuyen(List<BaiViet> ds) async {
    if (_csdl == null) return;
    try {
      await _csdl.luuDanhSach(ds);
    } catch (_) {}
  }

  Future<BanSaoNgoaiTuyen?> _docNgoaiTuyen() async {
    if (_csdl == null) return null;
    try {
      return await _csdl.docDanhSach();
    } catch (_) {
      return null;
    }
  }

  Future<void> taiThem() async {
    if (_trangThai != TrangThai.xong || _dangTaiThem || !_conDuLieu) return;
    _dangTaiThem = true;
    notifyListeners();

    try {
      final kq = await _api.layDanhSach(
        batDau: _tatCa.length,
        soLuong: _soLuongMoiTrang,
      );
      _tatCa = [..._tatCa, ...kq];
      _conDuLieu = kq.length == _soLuongMoiTrang;
      _loi = '';
      await _luuNgoaiTuyen(_tatCa);
    } on LoiMang catch (e) {
      _loi = e.thongDiep;
    } catch (e) {
      _loi = 'Lỗi không lường trước: $e';
    }
    _dangTaiThem = false;
    notifyListeners();
  }

  void datTuKhoa(String v) {
    if (v == _tuKhoa) return;
    _tuKhoa = v;
    notifyListeners();
  }

  void xoaLoi() {
    if (_loi.isEmpty) return;
    _loi = '';
    notifyListeners();
  }

  @override
  void dispose() {
    _api.dong();
    super.dispose();
  }
}
