// Shadow mode — let the official app own the band's history for a while.
//
// The band trims its flash once a client ACKs a HISTORY_END, so two clients
// that both drain split every night between them. In shadow mode this app
// never REQUESTS a history transfer of its own: no drain on INIT, no periodic
// / foreground / manual / auto-continue refresh, no headless background drain.
// It still records the official app's transfers on the shared link — the
// foreign path ([BleEngine._observeForeignMarker]) banks those records and
// never acknowledges them — so the official app keeps receiving every record
// while this app gets the same raw nights alongside it.
//
// Meant for a bounded side-by-side comparison window, not for daily use: the
// official app staying installed is what keeps it running, and that app can
// push firmware.

import '../state/prefs.dart';

/// SharedPreferences key. Versioned so a future change of meaning can start
/// from a clean default instead of inheriting an old opt-in.
const String kShadowModePref = 'shadow_mode_v1';

/// Whether shadow mode is on. Off when storage is unavailable or the key is
/// unset. Background isolates must `await Prefs.ensureLoaded()` before relying
/// on this — an unloaded cache reads as off.
bool shadowModeEnabled() => Prefs.getBool(kShadowModePref, false);

/// Persist the choice. Returns whether storage acknowledged the write.
Future<bool> setShadowModeEnabled(bool on) =>
    Prefs.setBoolAcked(kShadowModePref, on);
