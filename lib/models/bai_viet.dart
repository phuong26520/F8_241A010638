// lib/models/bai_viet.dart
//
// Mô hình dữ liệu nhận từ API.
//
// Nguyên tắc vàng khi đọc JSON: KHÔNG BAO GIỜ tin máy chủ trả về đúng kiểu.
// Một trường đáng lẽ là số có thể về dưới dạng chuỗi, hoặc thiếu hẳn.
// Vì vậy mọi phép ép kiểu đều có đường lui.

class BaiViet {
  final int id;
  final int idTacGia;
  final String tieuDe;
  final String noiDung;

  const BaiViet({
    required this.id,
    required this.idTacGia,
    required this.tieuDe,
    required this.noiDung,
  });

  factory BaiViet.fromJson(Map<String, dynamic> j) {
    return BaiViet(
      id: _soNguyen(j['id']),
      idTacGia: _soNguyen(j['userId']),
      tieuDe: (j['title'] as String?)?.trim() ?? '(không có tiêu đề)',
      noiDung: (j['body'] as String?)?.trim() ?? '',
    );
  }

  /// Nhận int, double, String hay null đều trả ra int.
  static int _soNguyen(Object? v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? 0;
    return 0;
  }
}

class TacGia {
  final int id;
  final String ten;
  final String email;

  const TacGia({required this.id, required this.ten, required this.email});

  factory TacGia.fromJson(Map<String, dynamic> j) {
    return TacGia(
      id: BaiViet._soNguyen(j['id']),
      ten: (j['name'] as String?) ?? 'Ẩn danh',
      email: (j['email'] as String?) ?? '',
    );
  }
}
