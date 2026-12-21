# 0011. Ride assist call display platform limits

The scooter display should name the other side of a phone call and let the rider
act on it. Android and iOS tell an app very different things about calls, and a
name or number can reach Saddle late, from a second source, or not at all.

## Decision

**What each platform provides.** Android relays Maps and call notifications and
the telephony state, with the other party's number and, with contacts access,
the contact name looked up for it. A call that goes off hook straight from idle
is outgoing. iOS reports only call state and direction through CallKit's call
observer (`PhoneCallMonitor` in `AppDelegate.swift`): `CXCall` carries no name
or number. `ChannelRideAssistDataSource` therefore listens for events on both
platforms, but answering, ending, texting and reading the call log are Android
only. Display settings hide the turns, call button and reject SMS rows on iOS
and keep Caller ID.

**Fallback labels.** An incoming call without a usable name or number (iOS, or
Android without call log access, and no notification name) shows "Unknown". An
outgoing one shows "Outgoing call".

**Labels only get better.** `CallFrames.rank` orders a contact name above a bare
number, and a number above a fallback. A tracked call's label is replaced only
by a higher ranked one, so a late number never overwrites a name already shown.
The country code is removed from numbers. A name from a call notification that
arrives before the phone state is kept for the call the phone state reports.

**Outgoing calls have no display timeout.** Neither platform says when the other
side answers, so the callee stays on the display until the call ends or the
rider dismisses the call screen with the accept button. Dismissing does not
touch the call: it is marked accepted and the display returns to the route.

**Contacts are asked for with the phone permission.** The phone group requests
phone and contacts together so Android can resolve names. Phone alone still
counts as granted.

## Related platform decisions

**iOS asks to upgrade location to Always.** A ride that starts while Saddle is in
the background, after a background reconnect, can only start tracking its route
with Always. While Using alone still counts as granted.

**The parked spot opens without a scheme query.** On iOS `ParkedSpotMaps` tries
the `comgooglemaps` scheme first and then the web link. It never calls
`canOpenURL`, so no `LSApplicationQueriesSchemes` entry is needed. The web link
opens the Google Maps app where it claims the link, otherwise the browser.

**Dashboard tabs switch instantly.** The tabs sit in an `IndexedStack` that hides
the outgoing tab at once, so a fade-in would show a blank frame behind the glass
bar. `DashboardShell` uses a zero transition duration and builds every tab up
front so none opens on a loading skeleton.

**Routes sit on a theme coloured canvas.** Page transitions slide the outgoing
page aside. `App` paints the scaffold background behind every route so the
native window never shows through as a white flash.

## Consequences

An iOS rider sees that a call is in progress but not who it is, unless the
scooter reads the name itself (ADR 0015), and uses the phone to act on it. An answered outgoing call keeps the callee on the display,
in place of the route, until it ends or is dismissed.
