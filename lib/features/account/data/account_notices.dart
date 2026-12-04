/// One-line notices the account controller puts on the Account tile.
library;

/// The saved (or built-in) server address is plain http: sync stays off.
const unprotectedServerNotice =
    'Sync is off: the saved server address is not '
    'encrypted (http). Set up the server again to go on.';

/// The server ended the session (expiry, or signed out elsewhere).
const sessionEndedNotice =
    'Your session ended. Sign in again to keep '
    'syncing; your data on this device is kept.';

/// After "Delete account".
const accountDeletedNotice =
    'Your account and its synced data were deleted. '
    'Everything on this device is kept.';
