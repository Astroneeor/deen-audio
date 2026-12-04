/// What a tab knows of the browser's history under its current entry: the
/// URLs of the entries it added itself, oldest first. A browser does not
/// let a page read its history, so this is kept by following what the
/// router reports, which it does once a frame: all of a frame's changes
/// reach the browser as one new entry, or as the current entry replaced.
///
/// It errs on the side of knowing nothing: an entry is only listed when it
/// is certain to be there, since going back to one that is not would leave
/// the app.
class HistoryTrail {
  final _below = <String>[];

  /// The tab's URL at the last report; null when another tab was showing.
  String? _reported;

  /// Where the tab is going this frame with a new entry, or by replacing
  /// the current one.
  String? _pushingTo, _replacingWith;

  /// The tab is adding an entry for [url] (a step into a page) this frame.
  void pushing(String url) => _pushingTo = url;

  /// The tab is putting [url] in place of the current entry this frame.
  void replacing(String url) => _replacingWith = url;

  /// How many entries back [url] is from the current entry [from], or null
  /// if it is not known to be under it. Nothing is known while [from] has
  /// yet to be reported.
  int? stepsBackTo(String url, {required String from}) {
    final i = from == _reported ? _below.lastIndexOf(url) : -1;
    return i < 0 ? null : _below.length - i;
  }

  /// The browser went back to [url], as asked.
  void arrived(String url) {
    _cutAt(url);
    _reported = url;
  }

  /// A frame has ended with the tab at [url] (null: another tab shows).
  void reported(String? url) {
    final before = _reported;
    if (url == null) {
      _below.clear();
    } else if (url == before || url == _replacingWith) {
      // Nothing new, or the same entry under another URL.
    } else if (url == _pushingTo) {
      before == null ? _below.clear() : _below.add(before);
    } else {
      // Not this tab's doing: back to one of these entries, or anything
      // else (forward, a link, the navigation), after which none is sure.
      _cutAt(url);
    }
    _reported = url;
    _pushingTo = _replacingWith = null;
  }

  void _cutAt(String url) {
    final i = _below.lastIndexOf(url);
    i < 0 ? _below.clear() : _below.removeRange(i, _below.length);
  }
}
