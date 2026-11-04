/// In-memory session for the signed-in user (demo or real).
class Session {
  static String? faydaSub;
  static String? displayName;

  static void clear() {
    faydaSub = null;
    displayName = null;
  }
}
