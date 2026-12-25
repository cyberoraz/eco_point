/// İnternetten indirdiğimiz avatar emoji görselleri.
/// Path'ler pubspec assets bölümünde tanımlıdır.
abstract final class Avatars {
  static const List<String> paths = [
    'assets/images/avatar_girl.png',
    'assets/images/avatar_boy.png',
    'assets/images/avatar_hero.png',
    'assets/images/avatar_mouse.png',
    'assets/images/avatar_fox.png',
    'assets/images/avatar_panda.png',
  ];

  static List<({String path})> get list => paths.map((p) => (path: p)).toList();
}
