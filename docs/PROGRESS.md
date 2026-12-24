# Progress

Last updated: 24 December 2026

## Where we are

Version 0.2.0 is the current test version of the Android app. It runs **on one
phone with no server**. A company created on one phone cannot be joined from
another, nothing is backed up, and it must not be used with real company or
personal data yet.

## New in 0.2.0

Conor's feedback on 0.1.0 was "make it epic. Super clean, easy to navigate,
metrics for management. Easy to see what needs doing."

- **To do** is now the first screen. It puts the most pressing thing first,
  with one button, then the rest in order. Late things are red. Managers see
  replies, overdue jobs, join requests and savings to check. Staff see their
  own jobs.
- **Results** shows savings by month to everyone. Owners and managers also get
  savings, finished improvements, ideas shared, reply time, people taking part
  and late work for 30 days, 90 days or 12 months, each against the period
  before, plus where ideas are now, kinds of waste, and teams. A summary can be
  copied into an email.
- Four tabs with sharing an idea always in the middle. Your profile is at the
  top right of every tab.
- Sharing an idea is three short steps.
- Ideas can be searched and filtered, and each shows how far it has got.
- Finishing, sharing and confirming a saving get a full-screen moment, with any
  new badge.
- Messages appear at the top, clear of the keyboard and buttons.

## Built in 0.1.0

- Set up a company as its owner, or ask to join with an 8-character code.
  Nobody gets in until a manager approves them. No work email is needed.
- Three roles: owner, manager, employee.
- Share an idea with a photo, a kind of waste and an optional saving estimate.
- Managers approve with a person and due date, or decline with a required
  reason. Ideas waiting for a reply show how long they have waited.
- Start and finish work, with an after photo.
- A manager checks each saving. Only checked savings count in the total.
- Points, six levels, eight badges, thank-yous, a shared monthly goal and a
  company engagement score. Individuals are not ranked, and points are private.
- Hide your name from colleagues. Delete your account or your whole company.
- A demo company that can be viewed as any of its people.

## Tested

- All automatic tests pass (`flutter test`).
- 0.2.0 was run on a simulated Android 11 phone: demo, To do, choosing a
  gallery photo and sharing an idea all worked. The camera was not tried.
- Known issue: on a stripped-down Android with no gallery app at all, choosing a
  photo closed 0.1.0. The fault is raised inside the `image_picker` plugin.
  Normal phones have a gallery, so this is low priority.

## Not built yet

- The server: shared data between phones, sign-in, backup and encryption in
  transit. Photos and data on the phone rely on Android's own protection.
- Password reset, notifications, QR joining, offline sync.
- Subscriptions and the yearly prizes.
- 5S audits, daily team board, 5 Whys, lean lessons.
- An iPhone build. The code is shared, but it has not been built or tested.
- Final art. See [ART.md](ART.md).

## Decisions

| Decision | Why |
| --- | --- |
| Flutter, not Godot | Godot is a game engine. This app is forms, lists, photos and secure sign-in, which Flutter handles directly, for Android, iPhone and web from one codebase. |
| No ranking of individuals | The project's research advised shared goals and thank-yous over personal leaderboards. |
| Engagement score uses shares, not totals | A company of 8 can compete with a company of 200. It is 40% people taking part, 30% ideas answered within a week and 30% approved ideas finished. **Draft, Conor to confirm before prizes are announced.** |
| Time savings use 46 working weeks and an hourly cost each company sets | Simple enough to explain on the shop floor. The starting cost of 15 is only a stand-in. |
| Public repository | Conor's choice on 24 December 2026. |

## Next

1. Conor tests 0.2.0 and reports what is confusing or missing.
2. Build the server, so several phones share one company securely.
3. 5S audits with photos and a score trend.
4. Daily team board, then 5 Whys, then short lessons.

Before the Play Store: settle the final app name and application ID (now
`app.leanbuilder.lean`), offer account deletion on the web as well as in the
app, and leave outside payment links out of the app.
