# Panel Listrik — Project Flutter
Simulator panel listrik interaktif (aset & gambar original, digambar dengan CustomPainter, bukan salinan aplikasi lain).
Isi simulasi: Stasiun Pompa, Star-Delta PLC, Reverser. Semua proyek: kabel berwarna per fasa, wire duct, rel DIN, terminal strip, tombol START/STOP, E-Stop, dan status LCD. Panel bisa di-zoom & digeser.
Cara build: flutter pub get, flutter build apk --release, hasil: build/app/outputs/flutter-apk/app-release.apk
Struktur: lib/main.dart, lib/panel_painter.dart, lib/sim_state.dart.
