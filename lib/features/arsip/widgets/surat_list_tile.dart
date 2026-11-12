import 'package:flutter/material.dart';

import '../../../core/theme/retro_theme.dart';
import '../../../core/utils/format_id.dart';
import '../../../data/models/surat.dart';

/// Aksi yang tersedia untuk satu surat di arsip.
enum AksiSurat { lihatPdf, bagikanPdf, ajukanUlang, hapus }

/// Baris satu surat pada daftar arsip.
class SuratListTile extends StatelessWidget {
  const SuratListTile({
    super.key,
    required this.surat,
    required this.onAksi,
  });

  final Surat surat;
  final ValueChanged<AksiSurat> onAksi;

  @override
  Widget build(BuildContext context) {
    final menuAksi = PopupMenuButton<AksiSurat>(
      onSelected: onAksi,
      itemBuilder: (context) => const [
        PopupMenuItem(
          value: AksiSurat.lihatPdf,
          child: ListTile(
            leading: Icon(Icons.picture_as_pdf),
            title: Text('Lihat PDF'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: AksiSurat.bagikanPdf,
          child: ListTile(
            leading: Icon(Icons.share),
            title: Text('Bagikan / Simpan PDF'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: AksiSurat.ajukanUlang,
          child: ListTile(
            leading: Icon(Icons.replay),
            title: Text('Ajukan Ulang'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: AksiSurat.hapus,
          child: ListTile(
            leading: Icon(Icons.delete_outline),
            title: Text('Hapus'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: Container(
        decoration: dekorasiKertas(offset: 3),
        // Material transparan di antara dekorasi kartu dan ListTile
        // agar efek sentuh ListTile tetap terlihat (tanpa ini Flutter
        // memberi peringatan dan tinta sentuh tertutup dekorasi).
        child: Material(
          type: MaterialType.transparency,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Responsif: di baris sempit (HP) chip varian dilebur
              // ke teks subjudul dan sisi kanan cukup tombol menu
              // aksi, agar judul nomor tidak terdesak.
              final sempit = constraints.maxWidth < 520;
              return ListTile(
                onTap: () => onAksi(AksiSurat.lihatPdf),
                leading: CircleAvatar(
                  child: Icon(
                    surat.varian.denganBarcode
                        ? Icons.qr_code_2
                        : Icons.article_outlined,
                  ),
                ),
                title: Text(
                  'Nomor: ${surat.nomorTampil}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '${surat.nama}\n'
                  '${sempit ? '${surat.varian.kode} • ' : ''}'
                  '${surat.nomorPolisi.isEmpty ? '-' : surat.nomorPolisi} • '
                  '${formatTanggalPanjang(surat.tanggalTerbit)}',
                ),
                isThreeLine: true,
                trailing: sempit
                    ? menuAksi
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Chip(
                            label: Text(surat.varian.kode),
                            visualDensity: VisualDensity.compact,
                          ),
                          menuAksi,
                        ],
                      ),
              );
            },
          ),
        ),
      ),
    );
  }
}
