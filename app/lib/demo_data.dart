import 'models.dart';
import 'rules.dart';

const demoManagerId = 'demo-priya';

typedef DemoData = ({
  Company company,
  List<Person> people,
  List<Idea> ideas,
  List<PointEvent> points,
  List<Thanks> thanks,
});

/// An invented company, so the app can be explored without typing anything in.
DemoData buildDemo(String companyId, DateTime now) {
  DateTime day(int ago) => now.subtract(Duration(days: ago, hours: 3));

  Person person(String key, String name, Role role, String team, {bool hide = false}) => Person(
    id: 'demo-$key',
    companyId: companyId,
    name: name,
    login: 'demo-$key',
    role: role,
    status: MemberStatus.active,
    team: team,
    hideName: hide,
  );

  final people = [
    person('helen', 'Helen Marsh', Role.owner, 'Office'),
    person('priya', 'Priya Nair', Role.manager, 'Production'),
    person('tom', 'Tom Ashby', Role.employee, 'Production'),
    person('kasia', 'Kasia Nowak', Role.employee, 'Production'),
    person('dev', 'Dev Patel', Role.employee, 'Warehouse'),
    person('ruth', 'Ruth Okoro', Role.employee, 'Warehouse', hide: true),
    person('leo', 'Leo Grant', Role.employee, 'Office'),
    person('sam', 'Sam Whitlock', Role.employee, 'Production')..status = MemberStatus.pending,
  ];

  final ideas = <Idea>[];
  final points = <PointEvent>[];
  void award(String who, int n, String reason, DateTime at, String ideaId) => points.add(
    PointEvent(
      companyId: companyId,
      personId: 'demo-$who',
      points: n,
      reason: reason,
      at: at,
      ideaId: ideaId,
    ),
  );

  void idea(
    String author,
    String problem,
    String fix,
    Waste waste,
    int shared, {
    SavingKind kind = SavingKind.none,
    double estimate = 0,
    double? confirmed,
    IdeaStatus status = IdeaStatus.submitted,
    int? replied,
    int? done,
    int? dueIn,
    String? doer,
    String? reason,
    List<(String, String, int)> comments = const [],
    List<String> backers = const [],
  }) {
    final id = 'demo-idea-${ideas.length + 1}';
    ideas.add(
      Idea(
        id: id,
        companyId: companyId,
        authorId: 'demo-$author',
        problem: problem,
        fix: fix,
        waste: waste,
        createdAt: day(shared),
        status: status,
        savingKind: kind,
        estimate: estimate,
        confirmed: confirmed,
        firstReplyAt: replied == null ? null : day(replied),
        assigneeId: doer == null ? null : 'demo-$doer',
        due: dueIn == null ? null : now.add(Duration(days: dueIn)),
        declineReason: reason,
        doneAt: done == null ? null : day(done),
        comments: [
          for (final c in comments) Comment(personId: 'demo-${c.$1}', text: c.$2, at: day(c.$3)),
        ],
        backers: {for (final b in backers) 'demo-$b'},
      ),
    );
    award(author, Points.ideaShared, 'Shared an idea', day(shared), id);
    if (replied != null) {
      award('priya', Points.firstReplyInTime, 'Replied to an idea within a week', day(replied), id);
      if (status != IdeaStatus.declined && status != IdeaStatus.submitted) {
        award(author, Points.ideaApproved, 'Idea approved', day(replied), id);
      }
    }
    if (done != null) {
      award(author, Points.ideaFinishedAuthor, 'Your idea was finished', day(done), id);
      award(doer!, Points.ideaFinishedDoer, 'Finished an improvement', day(done), id);
    }
  }

  // Older wins, so the charts have a history to show.
  idea(
    'kasia',
    'Hunting for the right spanner at every changeover',
    'Shadow board by each press',
    Waste.motion,
    172,
    kind: SavingKind.time,
    estimate: 1035,
    confirmed: 980,
    status: IdeaStatus.done,
    replied: 167,
    done: 149,
    doer: 'tom',
  );
  idea(
    'dev',
    'Cartons bought in fives cost more than a pallet load',
    'Order a pallet each quarter',
    Waste.inventory,
    151,
    kind: SavingKind.material,
    estimate: 1500,
    confirmed: 1420,
    status: IdeaStatus.done,
    replied: 146,
    done: 121,
    doer: 'leo',
  );
  idea(
    'tom',
    'Drawings are reprinted because old versions get mixed in',
    'One folder of current drawings at the cell',
    Waste.defects,
    128,
    kind: SavingKind.time,
    estimate: 700,
    confirmed: 1150,
    status: IdeaStatus.done,
    replied: 121,
    done: 92,
    doer: 'tom',
  );
  idea(
    'ruth',
    'Picking route doubles back past the racking twice',
    'Renumber the bays in walking order',
    Waste.transport,
    104,
    kind: SavingKind.time,
    estimate: 1900,
    confirmed: 1760,
    status: IdeaStatus.done,
    replied: 99,
    done: 70,
    doer: 'dev',
  );
  idea(
    'tom',
    'We walk to the far store for M8 bolts about ten times a shift',
    'Keep a two-bin rack of M8 bolts next to press 3',
    Waste.motion,
    64,
    kind: SavingKind.time,
    estimate: 1725,
    confirmed: 1540,
    status: IdeaStatus.done,
    replied: 62,
    done: 41,
    doer: 'tom',
    comments: [('kasia', 'Same problem at press 4, can we do both?', 61)],
    backers: ['kasia', 'dev', 'ruth'],
  );
  idea(
    'kasia',
    'First parts after a die change are scrapped while we find the right settings',
    'Tape a settings card for each die onto its storage rack',
    Waste.defects,
    48,
    kind: SavingKind.material,
    estimate: 4140,
    confirmed: 3680,
    status: IdeaStatus.done,
    replied: 46,
    done: 24,
    doer: 'kasia',
    comments: [('priya', 'Scrap log shows six fewer blanks a week since this went in.', 20)],
    backers: ['tom', 'helen', 'leo'],
  );
  idea(
    'dev',
    'Forklift waits because empty pallets block bay 2',
    'Paint a marked lane for empties by the back door',
    Waste.waiting,
    30,
    kind: SavingKind.time,
    estimate: 2300,
    confirmed: 2300,
    status: IdeaStatus.done,
    replied: 28,
    done: 9,
    doer: 'ruth',
    backers: ['ruth', 'tom'],
  );
  idea(
    'leo',
    'Job cards are typed in twice, once in the spreadsheet and once in accounts',
    'Import the spreadsheet into accounts every Friday',
    Waste.overprocessing,
    21,
    kind: SavingKind.time,
    estimate: 1380,
    status: IdeaStatus.done,
    replied: 19,
    done: 2,
    doer: 'leo',
  );
  idea(
    'ruth',
    'Air line by the packing bench hisses all day',
    'Replace the coupling and check the other lines',
    Waste.defects,
    14,
    kind: SavingKind.material,
    estimate: 920,
    status: IdeaStatus.inProgress,
    replied: 12,
    dueIn: -2,
    doer: 'dev',
    backers: ['dev', 'tom', 'leo'],
  );
  idea(
    'tom',
    'Nobody on nights knows how to reset the shrink wrapper',
    'Kasia films a two minute how-to and we stick a QR code on the machine',
    Waste.skills,
    11,
    status: IdeaStatus.approved,
    replied: 9,
    dueIn: 10,
    doer: 'kasia',
    backers: ['kasia'],
  );
  idea(
    'dev',
    'Buy a second forklift so we never wait',
    'Lease one alongside the current truck',
    Waste.waiting,
    18,
    kind: SavingKind.time,
    estimate: 3000,
    status: IdeaStatus.declined,
    replied: 16,
    reason:
        'The lease costs more than the waiting time. The marked lane fixed most of it, '
        'so let us look again if queues come back.',
  );
  idea(
    'kasia',
    'Offcuts of 3 mm sheet pile up behind the guillotine',
    'Sort them by size so we use them for brackets',
    Waste.inventory,
    9,
    kind: SavingKind.material,
    estimate: 1610,
    backers: ['tom', 'dev'],
  );
  idea(
    'leo',
    'The Monday order meeting runs an hour with ten people in it',
    'Ten minutes standing at the board instead',
    Waste.waiting,
    7,
    kind: SavingKind.time,
    estimate: 2760,
    status: IdeaStatus.approved,
    replied: 5,
    dueIn: 3,
    doer: 'priya',
    backers: ['helen', 'kasia'],
  );
  idea(
    'ruth',
    'Labels run out mid-shift and packing stops',
    'Mark a reorder line on the label shelf',
    Waste.waiting,
    2,
    kind: SavingKind.time,
    estimate: 690,
  );

  Thanks thank(String from, String to, String message, int ago) => Thanks(
    companyId: companyId,
    fromId: 'demo-$from',
    toId: 'demo-$to',
    message: message,
    at: day(ago),
  );
  final thanks = [
    thank('dev', 'ruth', 'Painting the pallet lane on your break saved us all a headache', 8),
    thank('helen', 'kasia', 'The die settings cards are brilliant', 4),
    thank('priya', 'tom', 'Showing Sam round the press line', 1),
  ];
  for (final t in thanks) {
    points.add(
      PointEvent(
        companyId: companyId,
        personId: t.toId,
        points: Points.thanked,
        reason: 'A colleague thanked you',
        at: t.at,
      ),
    );
  }
  points.sort((a, b) => a.at.compareTo(b.at));

  return (
    company: Company(
      id: companyId,
      name: 'Marsh Metalworks (demo)',
      code: 'DEMO2345',
      monthlyGoal: 4,
      settingsChecked: true,
    ),
    people: people,
    ideas: ideas,
    points: points,
    thanks: thanks,
  );
}
