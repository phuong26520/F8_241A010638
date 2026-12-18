import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/bai_viet.dart';

class BanSaoNgoaiTuyen {
  final List<BaiViet> danhSach;
  final DateTime? luuLuc;

  const BanSaoNgoaiTuyen({required this.danhSach, required this.luuLuc});
}

class Csdl {
  Csdl._tao();
  static final Csdl instance = Csdl._tao();

  static const _tenTep = 'bai_viet_ngoai_tuyen.db';
  static const _phienBan = 1;
  static const bang = 'bai_viet';
  static const cId = 'id';
  static const cIdTacGia = 'user_id';
  static const cTieuDe = 'title';
  static const cNoiDung = 'body';
  static const cLuuLuc = 'luu_luc';

  Database? _db;

  Future<Database> _moDb() async {
    if (_db != null) return _db!;
    final path = p.join(await getDatabasesPath(), _tenTep);
    _db = await openDatabase(
      path,
      version: _phienBan,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $bang (
            $cId INTEGER PRIMARY KEY,
            $cIdTacGia INTEGER NOT NULL,
            $cTieuDe TEXT NOT NULL,
            $cNoiDung TEXT NOT NULL,
            $cLuuLuc INTEGER NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  Future<void> luuDanhSach(List<BaiViet> ds) async {
    final db = await _moDb();
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      await txn.delete(bang);
      final batch = txn.batch();
      for (final b in ds) {
        batch.insert(bang, {
          cId: b.id,
          cIdTacGia: b.idTacGia,
          cTieuDe: b.tieuDe,
          cNoiDung: b.noiDung,
          cLuuLuc: now,
        });
      }
      await batch.commit(noResult: true);
    });
  }

  Future<BanSaoNgoaiTuyen> docDanhSach() async {
    final db = await _moDb();
    final rows = await db.query(bang, orderBy: '$cId ASC');
    if (rows.isEmpty) {
      return const BanSaoNgoaiTuyen(danhSach: [], luuLuc: null);
    }
    final ms = rows.first[cLuuLuc] as int?;
    final ds = rows
        .map(
          (r) => BaiViet(
            id: (r[cId] as int?) ?? 0,
            idTacGia: (r[cIdTacGia] as int?) ?? 0,
            tieuDe: (r[cTieuDe] as String?) ?? '',
            noiDung: (r[cNoiDung] as String?) ?? '',
          ),
        )
        .toList();
    return BanSaoNgoaiTuyen(
      danhSach: ds,
      luuLuc: ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms),
    );
  }
}
