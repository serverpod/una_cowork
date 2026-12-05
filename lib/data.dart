import 'package:flutter/widgets.dart';

/// Everything Una Cowork shows: the people, the labels, the workspaces and
/// their boards, lists and cards. All of it is fictional.
///
/// Dates are counted from [today], so a due date reads "tomorrow" on
/// whichever day the app is opened.

/// The day the app counts its dates from.
final DateTime today = _dateOnly(DateTime.now());

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime _in(int days) => today.add(Duration(days: days));

// ---- People ----------------------------------------------------------------

class Person {
  const Person({
    required this.id,
    required this.name,
    required this.role,
    required this.photo,
    this.email,
    this.online = false,
  });

  final String id;
  final String name;
  final String role;
  final String photo;
  final String? email;
  final bool online;

  String get firstName => name.split(' ').first;

  String get initials {
    final parts = name.split(' ');
    return parts.length < 2
        ? parts.first.substring(0, 1)
        : '${parts.first[0]}${parts.last[0]}';
  }

  String get handle => '@${name.split(' ').first.toLowerCase()}';
}

abstract final class People {
  static const me = Person(
    id: 'me',
    name: 'Alex Lindgren',
    role: 'Product lead',
    photo: 'assets/images/avatar_me.webp',
    email: 'alex@fernhill.studio',
    online: true,
  );
  static const maya = Person(
    id: 'maya',
    name: 'Maya Brooks',
    role: 'Product designer',
    photo: 'assets/images/avatar_maya.webp',
    email: 'maya@fernhill.studio',
    online: true,
  );
  static const jonas = Person(
    id: 'jonas',
    name: 'Jonas Falk',
    role: 'Engineering manager',
    photo: 'assets/images/avatar_jonas.webp',
    email: 'jonas@fernhill.studio',
  );
  static const ines = Person(
    id: 'ines',
    name: 'Inès Duval',
    role: 'Marketing lead',
    photo: 'assets/images/avatar_ines.webp',
    email: 'ines@fernhill.studio',
    online: true,
  );
  static const oliver = Person(
    id: 'oliver',
    name: 'Oliver Grant',
    role: 'Mobile engineer',
    photo: 'assets/images/avatar_oliver.webp',
    email: 'oliver@fernhill.studio',
  );
  static const ruth = Person(
    id: 'ruth',
    name: 'Ruth Okafor',
    role: 'Content strategist',
    photo: 'assets/images/avatar_ruth.webp',
    email: 'ruth@fernhill.studio',
    online: true,
  );
  static const samir = Person(
    id: 'samir',
    name: 'Samir Nouri',
    role: 'Backend engineer',
    photo: 'assets/images/avatar_samir.webp',
    email: 'samir@fernhill.studio',
  );
  static const mei = Person(
    id: 'mei',
    name: 'Mei Lin',
    role: 'QA engineer',
    photo: 'assets/images/avatar_mei.webp',
    email: 'mei@fernhill.studio',
  );
  static const noah = Person(
    id: 'noah',
    name: 'Noah Adeyemi',
    role: 'Data analyst',
    photo: 'assets/images/avatar_noah.webp',
    email: 'noah@fernhill.studio',
  );
  static const hana = Person(
    id: 'hana',
    name: 'Hana Ito',
    role: 'People & ops',
    photo: 'assets/images/avatar_hana.webp',
    email: 'hana@fernhill.studio',
    online: true,
  );
  static const zara = Person(
    id: 'zara',
    name: 'Zara Khan',
    role: 'Freelance illustrator',
    photo: 'assets/images/avatar_zara.webp',
    email: 'zara@studiokhan.art',
  );

  static const all = [
    me,
    maya,
    jonas,
    ines,
    oliver,
    ruth,
    samir,
    mei,
    noah,
    hana,
    zara,
  ];

  static Person byId(String id) => all.firstWhere((p) => p.id == id);
}

// ---- Labels ----------------------------------------------------------------

class CardLabel {
  const CardLabel(this.id, this.name, this.color);

  final String id;
  final String name;
  final Color color;
}

abstract final class Labels {
  static const design = CardLabel('design', 'Design', Color(0xFF8B5CF6));
  static const engineering = CardLabel(
    'engineering',
    'Engineering',
    Color(0xFF3B82F6),
  );
  static const research = CardLabel('research', 'Research', Color(0xFF06B6D4));
  static const marketing = CardLabel(
    'marketing',
    'Marketing',
    Color(0xFFEC4899),
  );
  static const content = CardLabel('content', 'Content', Color(0xFFF59E0B));
  static const bug = CardLabel('bug', 'Bug', Color(0xFFEF4444));
  static const urgent = CardLabel('urgent', 'Urgent', Color(0xFFF97316));
  static const ops = CardLabel('ops', 'Ops', Color(0xFF10B981));

  static const all = [
    design,
    engineering,
    research,
    marketing,
    content,
    bug,
    urgent,
    ops,
  ];

  static CardLabel byId(String id) => all.firstWhere((l) => l.id == id);
}

// ---- Cards -----------------------------------------------------------------

class ChecklistItem {
  const ChecklistItem(this.id, this.text, {this.done = false});

  final String id;
  final String text;
  final bool done;

  ChecklistItem copyWith({String? text, bool? done}) =>
      ChecklistItem(id, text ?? this.text, done: done ?? this.done);
}

class Checklist {
  const Checklist(this.id, this.title, this.items);

  final String id;
  final String title;
  final List<ChecklistItem> items;

  int get done => items.where((i) => i.done).length;

  Checklist copyWith({String? title, List<ChecklistItem>? items}) =>
      Checklist(id, title ?? this.title, items ?? this.items);
}

class Comment {
  const Comment(this.id, this.authorId, this.text, this.at);

  final String id;
  final String authorId;
  final String text;
  final DateTime at;

  Person get author => People.byId(authorId);
}

enum AttachmentKind { image, pdf, doc, sheet, link, figma }

class Attachment {
  const Attachment(this.name, this.kind, {this.size, this.image});

  final String name;
  final AttachmentKind kind;
  final String? size;

  /// A picture to show for an image attachment.
  final String? image;
}

/// A card. Immutable: the session replaces it on every change.
class TaskCard {
  const TaskCard({
    required this.id,
    required this.title,
    this.description = '',
    this.labels = const [],
    this.members = const [],
    this.start,
    this.due,
    this.dueDone = false,
    this.cover,
    this.coverColor,
    this.checklists = const [],
    this.comments = const [],
    this.attachments = const [],
    this.watching = false,
  });

  final String id;
  final String title;
  final String description;
  final List<String> labels;
  final List<String> members;
  final DateTime? start;
  final DateTime? due;
  final bool dueDone;
  final String? cover;
  final Color? coverColor;
  final List<Checklist> checklists;
  final List<Comment> comments;
  final List<Attachment> attachments;
  final bool watching;

  int get checkDone => checklists.fold(0, (sum, c) => sum + c.done);
  int get checkTotal => checklists.fold(0, (sum, c) => sum + c.items.length);

  TaskCard copyWith({
    String? id,
    String? title,
    String? description,
    List<String>? labels,
    List<String>? members,
    DateTime? Function()? start,
    DateTime? Function()? due,
    bool? dueDone,
    String? Function()? cover,
    Color? Function()? coverColor,
    List<Checklist>? checklists,
    List<Comment>? comments,
    List<Attachment>? attachments,
    bool? watching,
  }) => TaskCard(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    labels: labels ?? this.labels,
    members: members ?? this.members,
    start: start == null ? this.start : start(),
    due: due == null ? this.due : due(),
    dueDone: dueDone ?? this.dueDone,
    cover: cover == null ? this.cover : cover(),
    coverColor: coverColor == null ? this.coverColor : coverColor(),
    checklists: checklists ?? this.checklists,
    comments: comments ?? this.comments,
    attachments: attachments ?? this.attachments,
    watching: watching ?? this.watching,
  );
}

/// Where a due date stands.
enum DueStatus { done, overdue, soon, later }

DueStatus? dueStatusOf(TaskCard card) {
  final due = card.due;
  if (due == null) return null;
  if (card.dueDone) return DueStatus.done;
  final days = due.difference(today).inDays;
  if (days < 0) return DueStatus.overdue;
  if (days <= 1) return DueStatus.soon;
  return DueStatus.later;
}

// ---- Boards ----------------------------------------------------------------

/// What a board is drawn on: a photograph, or a gradient of two colours.
class BoardBackground {
  const BoardBackground.photo(this.photo, {required this.tint})
    : colors = const [];

  const BoardBackground.gradient(this.colors) : photo = null, tint = null;

  final String? photo;
  final List<Color> colors;

  /// The photograph's dominant colour, for the tile while it loads and for
  /// the sidebar's swatch.
  final Color? tint;

  Color get swatch => tint ?? colors.first;

  static const lake = BoardBackground.photo(
    'assets/images/bg_lake.webp',
    tint: Color(0xFF1F6F6B),
  );
  static const peaks = BoardBackground.photo(
    'assets/images/bg_peaks.webp',
    tint: Color(0xFF3B82C4),
  );
  static const violet = BoardBackground.photo(
    'assets/images/bg_violet.webp',
    tint: Color(0xFF5B3BD6),
  );
  static const waves = BoardBackground.photo(
    'assets/images/bg_waves.webp',
    tint: Color(0xFF0F766E),
  );
  static const sunburst = BoardBackground.photo(
    'assets/images/bg_sunburst.webp',
    tint: Color(0xFF0EA5E9),
  );
  static const steel = BoardBackground.photo(
    'assets/images/bg_steel.webp',
    tint: Color(0xFF64748B),
  );
  static const dunes = BoardBackground.photo(
    'assets/images/bg_dunes.webp',
    tint: Color(0xFFC2884F),
  );
  static const fog = BoardBackground.photo(
    'assets/images/bg_fog.webp',
    tint: Color(0xFF4B6B57),
  );
  static const coast = BoardBackground.photo(
    'assets/images/bg_coast.webp',
    tint: Color(0xFF0C5973),
  );

  static const emerald = BoardBackground.gradient([
    Color(0xFF0E9F6E),
    Color(0xFF0B6E99),
  ]);
  static const sunset = BoardBackground.gradient([
    Color(0xFFF97316),
    Color(0xFFDB2777),
  ]);
  static const midnight = BoardBackground.gradient([
    Color(0xFF1E293B),
    Color(0xFF4338CA),
  ]);
  static const lagoon = BoardBackground.gradient([
    Color(0xFF06B6D4),
    Color(0xFF6366F1),
  ]);
  static const orchid = BoardBackground.gradient([
    Color(0xFFA855F7),
    Color(0xFFEC4899),
  ]);
  static const moss = BoardBackground.gradient([
    Color(0xFF65A30D),
    Color(0xFF0F766E),
  ]);

  static const photos = [
    lake,
    peaks,
    violet,
    waves,
    sunburst,
    steel,
    dunes,
    fog,
    coast,
  ];
  static const gradients = [emerald, sunset, midnight, lagoon, orchid, moss];
}

/// How a board can be seen.
enum BoardVisibility {
  private('Private', 'Only board members can see it'),
  workspace('Workspace', 'Everyone in Fernhill Studio can see it'),
  public('Public', 'Anyone with the link can see it');

  const BoardVisibility(this.label, this.description);

  final String label;
  final String description;
}

class Workspace {
  const Workspace({
    required this.id,
    required this.name,
    required this.initials,
    required this.color,
    required this.description,
  });

  final String id;
  final String name;
  final String initials;
  final Color color;
  final String description;

  static const studio = Workspace(
    id: 'studio',
    name: 'Fernhill Studio',
    initials: 'FS',
    color: Color(0xFF0E9F6E),
    description: 'Product, design and growth for the Aurora app.',
  );
  static const personal = Workspace(
    id: 'personal',
    name: 'Personal',
    initials: 'AL',
    color: Color(0xFFF59E0B),
    description: 'Your own boards.',
  );

  static const all = [studio, personal];
}

/// A board's starting point: its lists and the cards in them.
class BoardSeed {
  const BoardSeed({
    required this.id,
    required this.title,
    required this.workspace,
    required this.background,
    required this.lists,
    this.members = const [],
    this.starred = false,
    this.visibility = BoardVisibility.workspace,
    this.description = '',
  });

  final String id;
  final String title;
  final Workspace workspace;
  final BoardBackground background;
  final List<ListSeed> lists;
  final List<String> members;
  final bool starred;
  final BoardVisibility visibility;
  final String description;
}

class ListSeed {
  const ListSeed(this.id, this.title, this.cards);

  final String id;
  final String title;
  final List<TaskCard> cards;
}

Checklist _check(String id, String title, List<(String, bool)> items) =>
    Checklist(id, title, [
      for (final (i, (text, done)) in items.indexed)
        ChecklistItem('$id-$i', text, done: done),
    ]);

DateTime _ago({int days = 0, int hours = 0}) =>
    DateTime.now().subtract(Duration(days: days, hours: hours));

// ---- The boards --------------------------------------------------------------

abstract final class Seeds {
  static final aurora = BoardSeed(
    id: 'aurora',
    title: 'Aurora 2.0 launch',
    workspace: Workspace.studio,
    background: BoardBackground.lake,
    starred: true,
    members: const ['me', 'maya', 'jonas', 'ines', 'oliver', 'samir', 'mei'],
    description:
        'Everything between today and Aurora 2.0 in the stores: the new '
        'onboarding, the redesign and the launch campaign.',
    lists: [
      ListSeed('aurora-backlog', 'Backlog', [
        const TaskCard(
          id: 'c-widgets',
          title: 'Home screen widgets for iOS and Android',
          labels: ['engineering'],
          members: ['oliver'],
          description:
              'Small and medium widgets showing today\'s focus. Spike first: '
              'how much of the timeline can a widget refresh?',
        ),
        const TaskCard(
          id: 'c-offline',
          title: 'Offline mode: queue edits and sync later',
          labels: ['engineering', 'research'],
          members: ['samir'],
        ),
        TaskCard(
          id: 'c-pricing-survey',
          title: 'Pricing survey with 40 power users',
          labels: const ['research'],
          members: const ['noah', 'ines'],
          due: _in(12),
          checklists: [
            _check('ck-ps', 'Survey', [
              ('Draft questions', true),
              ('Pick 40 users', false),
              ('Send and chase', false),
            ]),
          ],
        ),
        const TaskCard(
          id: 'c-a11y',
          title: 'Accessibility audit of the new flows',
          labels: ['design'],
          members: ['maya', 'mei'],
        ),
      ]),
      ListSeed('aurora-week', 'This week', [
        TaskCard(
          id: 'c-onboarding',
          title: 'Onboarding: from six screens to two',
          cover: 'assets/images/cover_wireframes.webp',
          labels: const ['design', 'urgent'],
          members: const ['maya', 'me'],
          due: _in(1),
          description:
              'Most people leave on screen three. Keep the name and the first '
              'goal; everything else becomes optional and moves to Settings.\n\n'
              'Prototype is in Figma, page "Onboarding v4".',
          checklists: [
            _check('ck-on', 'Design', [
              ('Audit the current flow', true),
              ('Sketch three directions', true),
              ('Prototype the favourite', true),
              ('Test with five users', false),
              ('Hand over to engineering', false),
            ]),
          ],
          attachments: const [
            Attachment(
              'Onboarding v4',
              AttachmentKind.figma,
              size: 'Figma file',
            ),
            Attachment(
              'Wireframes.webp',
              AttachmentKind.image,
              size: '1.2 MB',
              image: 'assets/images/cover_wireframes.webp',
            ),
            Attachment(
              'Drop-off funnel.pdf',
              AttachmentKind.pdf,
              size: '340 KB',
            ),
          ],
          comments: [
            Comment(
              'cm1',
              'jonas',
              'Can we keep the notification permission on screen two? It '
                  'doubles opt-ins.',
              _ago(hours: 3),
            ),
            Comment(
              'cm2',
              'maya',
              'Yes, as a toggle at the bottom. Updated the prototype.',
              _ago(hours: 2),
            ),
          ],
          watching: true,
        ),
        TaskCard(
          id: 'c-store',
          title: 'App Store screenshots and preview video',
          labels: const ['marketing', 'design'],
          members: const ['ines', 'zara'],
          due: _in(4),
          checklists: [
            _check('ck-st', 'Assets', [
              ('Storyboard', true),
              ('Six screenshots', false),
              ('30 s preview', false),
            ]),
          ],
          comments: [
            Comment(
              'cm3',
              'zara',
              'Illustrations for frames 2 and 5 are in the shared drive.',
              _ago(days: 1),
            ),
          ],
        ),
        TaskCard(
          id: 'c-crash',
          title: 'Crash on launch when the calendar is empty',
          labels: const ['bug', 'urgent'],
          members: const ['samir'],
          due: _in(-1),
          description:
              'Reported by 23 users on 2.0 beta 3. Stack trace points at the '
              'week view when there are no events.',
          comments: [
            Comment(
              'cm4',
              'mei',
              'Reproduced on a fresh install with calendar access denied.',
              _ago(days: 1, hours: 4),
            ),
          ],
        ),
      ]),
      ListSeed('aurora-doing', 'In progress', [
        TaskCard(
          id: 'c-design-system',
          title: 'Move every screen to the new design system',
          cover: 'assets/images/cover_desk.webp',
          labels: const ['design', 'engineering'],
          members: const ['maya', 'oliver', 'jonas'],
          start: _in(-6),
          due: _in(6),
          checklists: [
            _check('ck-ds', 'Screens', [
              ('Today', true),
              ('Timeline', true),
              ('Goals', true),
              ('Settings', false),
              ('Paywall', false),
              ('Widgets', false),
            ]),
          ],
          attachments: const [
            Attachment('Tokens.json', AttachmentKind.doc, size: '18 KB'),
          ],
        ),
        TaskCard(
          id: 'c-launch-post',
          title: 'Write the launch post',
          labels: const ['content', 'marketing'],
          members: const ['ruth'],
          due: _in(3),
          description: 'Story first: why we rebuilt onboarding. 900 words.',
          checklists: [
            _check('ck-lp', 'Post', [
              ('Outline', true),
              ('First draft', true),
              ('Edit', false),
            ]),
          ],
        ),
        TaskCard(
          id: 'c-sync',
          title: 'Faster sync: batch the writes',
          labels: const ['engineering'],
          members: const ['samir', 'jonas'],
          due: _in(8),
        ),
      ]),
      ListSeed('aurora-review', 'Review', [
        TaskCard(
          id: 'c-paywall',
          title: 'New paywall copy and trial length',
          labels: const ['marketing', 'research'],
          members: const ['ines', 'noah'],
          due: _in(2),
          comments: [
            Comment(
              'cm5',
              'noah',
              'The 14-day trial converts 18% better in the test.',
              _ago(hours: 20),
            ),
          ],
        ),
        TaskCard(
          id: 'c-dark',
          title: 'Dark mode polish',
          cover: 'assets/images/cover_flow.webp',
          labels: const ['design'],
          members: const ['maya'],
          due: _in(0),
        ),
      ]),
      ListSeed('aurora-done', 'Done', [
        TaskCard(
          id: 'c-beta',
          title: 'Ship beta 3 to TestFlight',
          labels: const ['engineering'],
          members: const ['oliver'],
          due: _in(-3),
          dueDone: true,
          checklists: [
            _check('ck-b3', 'Release', [
              ('Changelog', true),
              ('Build', true),
              ('Invite testers', true),
            ]),
          ],
        ),
        TaskCard(
          id: 'c-interviews',
          title: 'Twelve user interviews',
          cover: 'assets/images/cover_meeting.webp',
          labels: const ['research'],
          members: const ['maya', 'noah'],
          due: _in(-8),
          dueDone: true,
        ),
        TaskCard(
          id: 'c-brief',
          title: 'Launch brief signed off',
          labels: const ['ops'],
          members: const ['me'],
          due: _in(-10),
          dueDone: true,
        ),
      ]),
    ],
  );

  static final website = BoardSeed(
    id: 'website',
    title: 'Website redesign',
    workspace: Workspace.studio,
    background: BoardBackground.violet,
    starred: true,
    members: const ['maya', 'ines', 'ruth', 'me', 'zara'],
    description: 'fernhill.studio, rebuilt around Aurora.',
    lists: [
      ListSeed('web-ideas', 'Ideas', [
        const TaskCard(
          id: 'w-blog',
          title: 'A changelog that reads like a blog',
          labels: ['content'],
          members: ['ruth'],
        ),
        const TaskCard(
          id: 'w-quiz',
          title: '"Which plan is for me?" quiz',
          labels: ['marketing'],
        ),
      ]),
      ListSeed('web-wire', 'Wireframes', [
        TaskCard(
          id: 'w-home',
          title: 'Home page hero and three stories',
          cover: 'assets/images/cover_sticky.webp',
          labels: const ['design'],
          members: const ['maya'],
          due: _in(2),
          checklists: [
            _check('ck-wh', 'Sections', [
              ('Hero', true),
              ('Stories', false),
              ('Pricing teaser', false),
            ]),
          ],
        ),
        TaskCard(
          id: 'w-pricing',
          title: 'Pricing page',
          labels: const ['design', 'marketing'],
          members: const ['maya', 'ines'],
          due: _in(5),
        ),
      ]),
      ListSeed('web-design', 'Design', [
        TaskCard(
          id: 'w-illus',
          title: 'Illustrations for the three stories',
          labels: const ['design'],
          members: const ['zara'],
          due: _in(9),
        ),
      ]),
      ListSeed('web-build', 'Build', [
        TaskCard(
          id: 'w-cms',
          title: 'Move the blog to the new CMS',
          labels: const ['engineering', 'content'],
          members: const ['ruth', 'samir'],
          due: _in(-2),
        ),
      ]),
      ListSeed('web-shipped', 'Shipped', [
        TaskCard(
          id: 'w-fonts',
          title: 'Self-host the fonts',
          labels: const ['engineering'],
          members: const ['samir'],
          due: _in(-5),
          dueDone: true,
        ),
      ]),
    ],
  );

  static final marketing = BoardSeed(
    id: 'marketing',
    title: 'Content calendar',
    workspace: Workspace.studio,
    background: BoardBackground.sunburst,
    members: const ['ines', 'ruth', 'me'],
    lists: [
      ListSeed('mk-planned', 'Planned', [
        TaskCard(
          id: 'm-newsletter',
          title: 'December newsletter',
          labels: const ['content'],
          members: const ['ruth'],
          due: _in(10),
        ),
        TaskCard(
          id: 'm-webinar',
          title: 'Webinar: planning a calm week',
          labels: const ['marketing'],
          members: const ['ines'],
          due: _in(18),
        ),
      ]),
      ListSeed('mk-writing', 'Writing', [
        TaskCard(
          id: 'm-case',
          title: 'Case study: Brightline Coffee',
          cover: 'assets/images/cover_cafe.webp',
          labels: const ['content', 'marketing'],
          members: const ['ruth', 'ines'],
          due: _in(5),
        ),
      ]),
      ListSeed('mk-scheduled', 'Scheduled', [
        TaskCard(
          id: 'm-social',
          title: 'Launch week social posts',
          labels: const ['marketing'],
          members: const ['ines'],
          due: _in(7),
          checklists: [
            _check('ck-so', 'Posts', [
              ('Teaser', true),
              ('Launch day', true),
              ('Behind the scenes', false),
              ('Thank you', false),
            ]),
          ],
        ),
      ]),
      ListSeed('mk-published', 'Published', [
        TaskCard(
          id: 'm-habits',
          title: '5 habits of teams that ship',
          labels: const ['content'],
          members: const ['ruth'],
          due: _in(-6),
          dueDone: true,
        ),
      ]),
    ],
  );

  static final mobile = BoardSeed(
    id: 'mobile',
    title: 'Mobile sprint 14',
    workspace: Workspace.studio,
    background: BoardBackground.waves,
    members: const ['oliver', 'samir', 'mei', 'jonas'],
    lists: [
      ListSeed('mo-todo', 'To do', [
        TaskCard(
          id: 'mo-haptics',
          title: 'Haptics on goal complete',
          labels: const ['engineering'],
          members: const ['oliver'],
          due: _in(4),
        ),
        const TaskCard(
          id: 'mo-deeplinks',
          title: 'Deep links from notifications',
          labels: ['engineering'],
          members: ['samir'],
        ),
      ]),
      ListSeed('mo-doing', 'Doing', [
        TaskCard(
          id: 'mo-tablet',
          title: 'Tablet layout for the timeline',
          labels: const ['engineering', 'design'],
          members: const ['oliver', 'maya'],
          due: _in(2),
        ),
      ]),
      ListSeed('mo-qa', 'QA', [
        TaskCard(
          id: 'mo-rtl',
          title: 'Right-to-left pass',
          labels: const ['bug'],
          members: const ['mei'],
          due: _in(1),
        ),
      ]),
      ListSeed('mo-done', 'Released', [
        TaskCard(
          id: 'mo-login',
          title: 'Sign in with passkeys',
          labels: const ['engineering'],
          members: const ['samir'],
          due: _in(-4),
          dueDone: true,
        ),
      ]),
    ],
  );

  static final hiring = BoardSeed(
    id: 'hiring',
    title: 'Hiring: senior designer',
    workspace: Workspace.studio,
    background: BoardBackground.steel,
    visibility: BoardVisibility.private,
    members: const ['me', 'hana', 'maya'],
    lists: [
      ListSeed('hi-applied', 'Applied', [
        const TaskCard(
          id: 'h-1',
          title: 'Portfolio review: 14 new applicants',
          labels: ['ops'],
          members: ['hana'],
        ),
      ]),
      ListSeed('hi-screen', 'Screen', [
        TaskCard(
          id: 'h-2',
          title: 'Call with Lena W.',
          labels: const ['ops'],
          members: const ['hana'],
          due: _in(1),
        ),
      ]),
      ListSeed('hi-interview', 'Interview', [
        TaskCard(
          id: 'h-3',
          title: 'Design exercise: Priya S.',
          labels: const ['design'],
          members: const ['maya', 'me'],
          due: _in(3),
        ),
      ]),
      const ListSeed('hi-offer', 'Offer', []),
    ],
  );

  static final offsite = BoardSeed(
    id: 'offsite',
    title: 'Team offsite in Lisbon',
    workspace: Workspace.studio,
    background: BoardBackground.dunes,
    members: const ['hana', 'me', 'jonas', 'ines', 'maya', 'oliver'],
    lists: [
      ListSeed('of-book', 'To book', [
        TaskCard(
          id: 'o-flights',
          title: 'Flights for eleven people',
          labels: const ['ops', 'urgent'],
          members: const ['hana'],
          due: _in(2),
        ),
      ]),
      ListSeed('of-booked', 'Booked', [
        TaskCard(
          id: 'o-house',
          title: 'The house in Sintra',
          cover: 'assets/images/cover_jars.webp',
          labels: const ['ops'],
          members: const ['hana'],
          due: _in(-12),
          dueDone: true,
        ),
      ]),
      ListSeed('of-agenda', 'Agenda', [
        TaskCard(
          id: 'o-roadmap',
          title: '${today.year + 1} roadmap session',
          labels: const ['research'],
          members: const ['me', 'jonas'],
        ),
      ]),
    ],
  );

  static final brand = BoardSeed(
    id: 'brand',
    title: 'Brand refresh',
    workspace: Workspace.studio,
    background: BoardBackground.fog,
    members: const ['maya', 'zara', 'ines'],
    lists: [
      ListSeed('br-explore', 'Explore', [
        const TaskCard(
          id: 'b-moods',
          title: 'Three mood boards',
          labels: ['design'],
          members: ['zara'],
        ),
      ]),
      const ListSeed('br-refine', 'Refine', []),
      const ListSeed('br-final', 'Final', []),
    ],
  );

  static final personal = BoardSeed(
    id: 'personal',
    title: 'My week',
    workspace: Workspace.personal,
    background: BoardBackground.coast,
    visibility: BoardVisibility.private,
    members: const ['me'],
    lists: [
      ListSeed('pe-today', 'Today', [
        TaskCard(
          id: 'p-1:1',
          title: '1:1 with Jonas',
          labels: const ['ops'],
          members: const ['me'],
          due: _in(0),
        ),
        const TaskCard(
          id: 'p-run',
          title: 'Run before lunch',
          members: ['me'],
        ),
      ]),
      ListSeed('pe-week', 'This week', [
        TaskCard(
          id: 'p-review',
          title: 'Write the quarterly review',
          labels: const ['content'],
          members: const ['me'],
          due: _in(3),
        ),
      ]),
      const ListSeed('pe-someday', 'Someday', [
        TaskCard(id: 'p-book', title: 'Read "The Making of a Manager"'),
      ]),
    ],
  );

  static final all = [
    aurora,
    website,
    marketing,
    mobile,
    hiring,
    offsite,
    brand,
    personal,
  ];
}

// ---- Templates --------------------------------------------------------------

class BoardTemplate {
  const BoardTemplate({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.background,
    required this.lists,
    this.uses = 0,
  });

  final String id;
  final String title;
  final String description;
  final String category;
  final BoardBackground background;
  final List<String> lists;
  final int uses;

  static const all = [
    BoardTemplate(
      id: 't-kanban',
      title: 'Simple kanban',
      description: 'To do, doing, done. The board everything starts from.',
      category: 'Project management',
      background: BoardBackground.emerald,
      lists: ['To do', 'Doing', 'Done'],
      uses: 48200,
    ),
    BoardTemplate(
      id: 't-sprint',
      title: 'Sprint planning',
      description: 'Backlog to release, with a column for review and QA.',
      category: 'Engineering',
      background: BoardBackground.waves,
      lists: ['Backlog', 'Sprint', 'In progress', 'Review', 'Released'],
      uses: 21900,
    ),
    BoardTemplate(
      id: 't-content',
      title: 'Content calendar',
      description: 'Plan, write, schedule and publish, one card per piece.',
      category: 'Marketing',
      background: BoardBackground.sunset,
      lists: ['Ideas', 'Writing', 'Editing', 'Scheduled', 'Published'],
      uses: 17400,
    ),
    BoardTemplate(
      id: 't-hiring',
      title: 'Hiring pipeline',
      description: 'From application to offer, with a card per candidate.',
      category: 'People',
      background: BoardBackground.steel,
      lists: ['Applied', 'Screen', 'Interview', 'Offer', 'Hired'],
      uses: 9800,
    ),
    BoardTemplate(
      id: 't-weekly',
      title: 'Weekly planner',
      description: 'One list per day and one for the weekend.',
      category: 'Personal',
      background: BoardBackground.coast,
      lists: ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'],
      uses: 31500,
    ),
    BoardTemplate(
      id: 't-bugs',
      title: 'Bug tracker',
      description: 'Triage, reproduce, fix and verify.',
      category: 'Engineering',
      background: BoardBackground.midnight,
      lists: ['New', 'Triaged', 'Fixing', 'Verifying', 'Closed'],
      uses: 12700,
    ),
    BoardTemplate(
      id: 't-event',
      title: 'Event planning',
      description: 'Venue, speakers, travel and the day itself.',
      category: 'Operations',
      background: BoardBackground.dunes,
      lists: ['To book', 'Booked', 'Agenda', 'On the day'],
      uses: 6400,
    ),
    BoardTemplate(
      id: 't-design',
      title: 'Design sprint',
      description: 'Map, sketch, decide, prototype, test.',
      category: 'Design',
      background: BoardBackground.orchid,
      lists: ['Map', 'Sketch', 'Decide', 'Prototype', 'Test'],
      uses: 8100,
    ),
  ];

  static List<String> get categories => [
    for (final t in all)
      if (!all.takeWhile((x) => x != t).any((x) => x.category == t.category))
        t.category,
  ];
}

// ---- Notifications -----------------------------------------------------------

enum NoticeKind { mention, assigned, due, comment, moved, joined }

class Notice {
  const Notice({
    required this.id,
    required this.kind,
    required this.actorId,
    required this.text,
    required this.boardId,
    required this.at,
    this.cardId,
    this.unread = false,
  });

  final String id;
  final NoticeKind kind;
  final String actorId;
  final String text;
  final String boardId;
  final String? cardId;
  final DateTime at;
  final bool unread;

  Person get actor => People.byId(actorId);
}

final seedNotices = [
  Notice(
    id: 'n1',
    kind: NoticeKind.mention,
    actorId: 'jonas',
    text: 'mentioned you: "@alex can we keep the permission prompt?"',
    boardId: 'aurora',
    cardId: 'c-onboarding',
    at: _ago(hours: 3),
    unread: true,
  ),
  Notice(
    id: 'n2',
    kind: NoticeKind.due,
    actorId: 'me',
    text: 'is due tomorrow',
    boardId: 'aurora',
    cardId: 'c-onboarding',
    at: _ago(hours: 5),
    unread: true,
  ),
  Notice(
    id: 'n3',
    kind: NoticeKind.assigned,
    actorId: 'hana',
    text: 'added you to "Design exercise: Priya S."',
    boardId: 'hiring',
    cardId: 'h-3',
    at: _ago(hours: 9),
    unread: true,
  ),
  Notice(
    id: 'n4',
    kind: NoticeKind.comment,
    actorId: 'noah',
    text: 'commented on "New paywall copy and trial length"',
    boardId: 'aurora',
    cardId: 'c-paywall',
    at: _ago(hours: 20),
  ),
  Notice(
    id: 'n5',
    kind: NoticeKind.moved,
    actorId: 'oliver',
    text: 'moved "Ship beta 3 to TestFlight" to Done',
    boardId: 'aurora',
    cardId: 'c-beta',
    at: _ago(days: 1, hours: 2),
  ),
  Notice(
    id: 'n6',
    kind: NoticeKind.joined,
    actorId: 'zara',
    text: 'joined "Website redesign"',
    boardId: 'website',
    at: _ago(days: 2),
  ),
  Notice(
    id: 'n7',
    kind: NoticeKind.comment,
    actorId: 'zara',
    text: 'commented on "App Store screenshots and preview video"',
    boardId: 'aurora',
    cardId: 'c-store',
    at: _ago(days: 1),
  ),
  Notice(
    id: 'n8',
    kind: NoticeKind.due,
    actorId: 'me',
    text: 'is overdue',
    boardId: 'website',
    cardId: 'w-cms',
    at: _ago(days: 2, hours: 3),
  ),
];

/// Formats a date the way cards show it: "Today", "Tomorrow", "Mon 3",
/// "Dec 14".
String shortDate(DateTime date) {
  final days = _dateOnly(date).difference(today).inDays;
  if (days == 0) return 'Today';
  if (days == 1) return 'Tomorrow';
  if (days == -1) return 'Yesterday';
  return '${_months[date.month - 1]} ${date.day}';
}

String longDate(DateTime date) =>
    '${_weekdays[date.weekday - 1]}, ${_months[date.month - 1]} ${date.day}';

String monthName(int month) => _monthsLong[month - 1];

String weekdayShort(int weekday) => _weekdays[weekday - 1];

/// "3h", "2d", "just now".
String ago(DateTime at) {
  final d = DateTime.now().difference(at);
  if (d.inMinutes < 1) return 'just now';
  if (d.inHours < 1) return '${d.inMinutes}m';
  if (d.inDays < 1) return '${d.inHours}h';
  if (d.inDays < 7) return '${d.inDays}d';
  return shortDate(at);
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const _monthsLong = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// Whether two dates fall on the same day.
bool sameDay(DateTime? a, DateTime? b) =>
    a != null &&
    b != null &&
    a.year == b.year &&
    a.month == b.month &&
    a.day == b.day;
