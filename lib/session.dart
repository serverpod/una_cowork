import 'package:disco/disco.dart';
import 'package:flutter/widgets.dart';
import 'package:una_cowork/data.dart';

/// A list on a board: its title and its cards, in order.
class TeamList {
  TeamList(this.id, this.title, this.cardIds);

  final String id;
  String title;
  final List<String> cardIds;
}

/// A board as the user has changed it.
class TeamBoard {
  TeamBoard({
    required this.id,
    required this.title,
    required this.workspace,
    required this.background,
    required this.lists,
    required this.members,
    required this.starred,
    required this.visibility,
    required this.description,
    required this.lastViewed,
  });

  final String id;
  String title;
  final Workspace workspace;
  BoardBackground background;
  final List<TeamList> lists;
  final List<String> members;
  bool starred;
  BoardVisibility visibility;
  String description;
  DateTime lastViewed;

  int get cardCount => lists.fold(0, (sum, l) => sum + l.cardIds.length);
}

/// When a card is due, as a filter asks it.
enum DueFilter {
  overdue('Overdue'),
  week('Due in the next week'),
  none('No dates');

  const DueFilter(this.label);

  final String label;
}

/// Which cards a board shows.
@immutable
class CardFilter {
  const CardFilter({
    this.query = '',
    this.labels = const {},
    this.members = const {},
    this.due,
  });

  final String query;
  final Set<String> labels;
  final Set<String> members;
  final DueFilter? due;

  bool get isEmpty =>
      query.trim().isEmpty && labels.isEmpty && members.isEmpty && due == null;

  int get count =>
      (query.trim().isEmpty ? 0 : 1) +
      labels.length +
      members.length +
      (due == null ? 0 : 1);

  bool matches(TaskCard card) {
    final q = query.trim().toLowerCase();
    if (q.isNotEmpty && !card.title.toLowerCase().contains(q)) return false;
    if (labels.isNotEmpty && !card.labels.any(labels.contains)) return false;
    if (members.isNotEmpty && !card.members.any(members.contains)) {
      return false;
    }
    switch (due) {
      case null:
        break;
      case DueFilter.overdue:
        if (dueStatusOf(card) != DueStatus.overdue) return false;
      case DueFilter.week:
        final d = card.due;
        if (d == null || card.dueDone) return false;
        final days = d.difference(today).inDays;
        if (days < 0 || days > 7) return false;
      case DueFilter.none:
        if (card.due != null) return false;
    }
    return true;
  }

  CardFilter copyWith({
    String? query,
    Set<String>? labels,
    Set<String>? members,
    DueFilter? Function()? due,
  }) => CardFilter(
    query: query ?? this.query,
    labels: labels ?? this.labels,
    members: members ?? this.members,
    due: due == null ? this.due : due(),
  );
}

/// Something that happened to a card, for its activity log.
class Activity {
  const Activity(this.actorId, this.text, this.at);

  final String actorId;
  final String text;
  final DateTime at;

  Person get actor => People.byId(actorId);
}

/// Everything the user changes that more than one screen shows: boards,
/// lists, cards, stars, filters and notifications. One per app, provided
/// above `UnaApp`.
class CoworkSession extends ChangeNotifier {
  CoworkSession() {
    var minutes = 0;
    for (final seed in Seeds.all) {
      _boards[seed.id] = TeamBoard(
        id: seed.id,
        title: seed.title,
        workspace: seed.workspace,
        background: seed.background,
        lists: [
          for (final list in seed.lists)
            TeamList(list.id, list.title, [
              for (final card in list.cards) card.id,
            ]),
        ],
        members: [...seed.members],
        starred: seed.starred,
        visibility: seed.visibility,
        description: seed.description,
        lastViewed: DateTime.now().subtract(Duration(minutes: minutes += 47)),
      );
      for (final list in seed.lists) {
        for (final card in list.cards) {
          _cards[card.id] = card;
          final creator = card.members.isEmpty ? 'me' : card.members.first;
          _activity[card.id] = [
            Activity(
              creator,
              'added this card to ${list.title}',
              DateTime.now().subtract(Duration(days: 4 + card.id.length % 5)),
            ),
          ];
        }
      }
    }
    _notices.addAll(seedNotices);
  }

  final _boards = <String, TeamBoard>{};
  final _cards = <String, TaskCard>{};
  final _activity = <String, List<Activity>>{};
  final _archived = <String>[];
  final _filters = <String, CardFilter>{};
  final _notices = <Notice>[];
  var _nextId = 0;

  String _id(String prefix) => '$prefix-new-${_nextId++}';

  // ---- Boards --------------------------------------------------------------

  List<TeamBoard> get boards => _boards.values.toList();

  TeamBoard board(String id) => _boards[id]!;

  TeamBoard? maybeBoard(String id) => _boards[id];

  List<TeamBoard> boardsIn(Workspace workspace) =>
      boards.where((b) => b.workspace.id == workspace.id).toList();

  List<TeamBoard> get starred => boards.where((b) => b.starred).toList();

  /// Boards by when they were last opened, the latest first.
  List<TeamBoard> get recent =>
      boards.toList()..sort((a, b) => b.lastViewed.compareTo(a.lastViewed));

  void toggleStar(String boardId) {
    final b = board(boardId);
    b.starred = !b.starred;
    notifyListeners();
  }

  void viewed(String boardId) {
    board(boardId).lastViewed = DateTime.now();
    // No notification: opening a board reorders "Recently viewed", which
    // nothing on screen shows while the board is open.
  }

  void renameBoard(String boardId, String title) {
    if (title.trim().isEmpty) return;
    board(boardId).title = title.trim();
    notifyListeners();
  }

  void setBackground(String boardId, BoardBackground background) {
    board(boardId).background = background;
    notifyListeners();
  }

  void setVisibility(String boardId, BoardVisibility visibility) {
    board(boardId).visibility = visibility;
    notifyListeners();
  }

  /// Creates a board and returns its id.
  String createBoard({
    required String title,
    required BoardBackground background,
    Workspace workspace = Workspace.studio,
    BoardVisibility visibility = BoardVisibility.workspace,
    List<String> lists = const ['To do', 'Doing', 'Done'],
  }) {
    final id = _id('board');
    _boards[id] = TeamBoard(
      id: id,
      title: title.trim().isEmpty ? 'Untitled board' : title.trim(),
      workspace: workspace,
      background: background,
      lists: [
        for (final (i, name) in lists.indexed) TeamList('$id-l$i', name, []),
      ],
      members: ['me'],
      starred: false,
      visibility: visibility,
      description: '',
      lastViewed: DateTime.now(),
    );
    notifyListeners();
    return id;
  }

  // ---- Lists ---------------------------------------------------------------

  TeamList list(String boardId, String listId) =>
      board(boardId).lists.firstWhere((l) => l.id == listId);

  void addList(String boardId, String title) {
    if (title.trim().isEmpty) return;
    board(boardId).lists.add(TeamList(_id('list'), title.trim(), []));
    notifyListeners();
  }

  void renameList(String boardId, String listId, String title) {
    if (title.trim().isEmpty) return;
    list(boardId, listId).title = title.trim();
    notifyListeners();
  }

  /// Moves a list [delta] places along its board.
  void moveList(String boardId, String listId, int delta) {
    final lists = board(boardId).lists;
    final from = lists.indexWhere((l) => l.id == listId);
    final to = (from + delta).clamp(0, lists.length - 1);
    if (from == to) return;
    lists.insert(to, lists.removeAt(from));
    notifyListeners();
  }

  /// Archives a list with its cards.
  void archiveList(String boardId, String listId) {
    final lists = board(boardId).lists;
    final list = lists.firstWhere((l) => l.id == listId);
    _archived.addAll(list.cardIds);
    lists.remove(list);
    notifyListeners();
  }

  /// Sorts a list's cards by due date, the soonest first and undated last.
  void sortListByDue(String boardId, String listId) {
    final ids = list(boardId, listId).cardIds;
    ids.sort((a, b) {
      final da = _cards[a]!.due;
      final db = _cards[b]!.due;
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return da.compareTo(db);
    });
    notifyListeners();
  }

  // ---- Cards ---------------------------------------------------------------

  TaskCard card(String id) => _cards[id]!;

  TaskCard? maybeCard(String id) => _archived.contains(id) ? null : _cards[id];

  List<TaskCard> cardsIn(String boardId, String listId) => [
    for (final id in list(boardId, listId).cardIds) _cards[id]!,
  ];

  /// Every card on a board, list by list.
  List<(TeamList, TaskCard)> cardsOn(String boardId) => [
    for (final list in board(boardId).lists)
      for (final id in list.cardIds) (list, _cards[id]!),
  ];

  /// The board and list a card is on, or null once it is archived.
  (TeamBoard, TeamList)? locate(String cardId) {
    for (final board in _boards.values) {
      for (final list in board.lists) {
        if (list.cardIds.contains(cardId)) return (board, list);
      }
    }
    return null;
  }

  /// Every card with a member, across the boards: "Assigned to me".
  List<(TeamBoard, TeamList, TaskCard)> cardsFor(String personId) => [
    for (final board in _boards.values)
      for (final list in board.lists)
        for (final id in list.cardIds)
          if (_cards[id]!.members.contains(personId))
            (board, list, _cards[id]!),
  ];

  List<Activity> activity(String cardId) =>
      (_activity[cardId] ?? const []).reversed.toList();

  void _log(String cardId, String text) =>
      (_activity[cardId] ??= []).add(Activity('me', text, DateTime.now()));

  /// Adds a card at the end of a list and returns its id.
  String addCard(String boardId, String listId, String title) {
    final id = _id('card');
    _cards[id] = TaskCard(id: id, title: title.trim());
    list(boardId, listId).cardIds.add(id);
    _log(id, 'added this card to ${list(boardId, listId).title}');
    notifyListeners();
    return id;
  }

  void updateCard(TaskCard card) {
    _cards[card.id] = card;
    notifyListeners();
  }

  /// Moves a card into [toListId], before [beforeId] or at the end.
  void moveCard(
    String boardId,
    String cardId, {
    required String toListId,
    String? beforeId,
  }) {
    final b = board(boardId);
    final from = b.lists.firstWhere((l) => l.cardIds.contains(cardId));
    final to = b.lists.firstWhere((l) => l.id == toListId);
    from.cardIds.remove(cardId);
    final at = beforeId == null ? -1 : to.cardIds.indexOf(beforeId);
    if (at < 0) {
      to.cardIds.add(cardId);
    } else {
      to.cardIds.insert(at, cardId);
    }
    if (from != to) {
      _log(cardId, 'moved this card from ${from.title} to ${to.title}');
    }
    notifyListeners();
  }

  /// Moves a card to another board's list, at [index] or at the end.
  void moveCardToBoard(
    String cardId, {
    required String boardId,
    required String listId,
    int? index,
  }) {
    final from = locate(cardId);
    if (from == null) return;
    from.$2.cardIds.remove(cardId);
    final to = list(boardId, listId).cardIds;
    to.insert((index ?? to.length).clamp(0, to.length), cardId);
    _log(cardId, 'moved this card to ${list(boardId, listId).title}');
    notifyListeners();
  }

  /// Copies a card under it and returns the copy's id.
  String copyCard(String cardId) {
    final (_, list) = locate(cardId)!;
    final id = _id('card');
    final source = card(cardId);
    _cards[id] = source.copyWith(
      id: id,
      title: '${source.title} (copy)',
      comments: const [],
    );
    list.cardIds.insert(list.cardIds.indexOf(cardId) + 1, id);
    _log(id, 'copied this card from "${source.title}"');
    notifyListeners();
    return id;
  }

  void archiveCard(String cardId) {
    final location = locate(cardId);
    if (location == null) return;
    location.$2.cardIds.remove(cardId);
    _archived.add(cardId);
    notifyListeners();
  }

  /// Puts an archived card back at the end of [listId].
  void restoreCard(String boardId, String listId, String cardId) {
    if (!_archived.remove(cardId)) return;
    list(boardId, listId).cardIds.add(cardId);
    notifyListeners();
  }

  void toggleChecklistItem(String cardId, String checklistId, String itemId) {
    final c = card(cardId);
    updateCard(
      c.copyWith(
        checklists: [
          for (final list in c.checklists)
            list.id != checklistId
                ? list
                : list.copyWith(
                    items: [
                      for (final item in list.items)
                        item.id == itemId
                            ? item.copyWith(done: !item.done)
                            : item,
                    ],
                  ),
        ],
      ),
    );
  }

  void addChecklistItem(String cardId, String checklistId, String text) {
    if (text.trim().isEmpty) return;
    final c = card(cardId);
    updateCard(
      c.copyWith(
        checklists: [
          for (final list in c.checklists)
            list.id != checklistId
                ? list
                : list.copyWith(
                    items: [
                      ...list.items,
                      ChecklistItem(_id('item'), text.trim()),
                    ],
                  ),
        ],
      ),
    );
  }

  void addChecklist(String cardId, String title) {
    final c = card(cardId);
    _log(cardId, 'added the checklist "$title"');
    updateCard(
      c.copyWith(
        checklists: [...c.checklists, Checklist(_id('cl'), title, const [])],
      ),
    );
  }

  void removeChecklist(String cardId, String checklistId) {
    final c = card(cardId);
    updateCard(
      c.copyWith(
        checklists: [
          for (final list in c.checklists)
            if (list.id != checklistId) list,
        ],
      ),
    );
  }

  void addComment(String cardId, String text) {
    if (text.trim().isEmpty) return;
    final c = card(cardId);
    updateCard(
      c.copyWith(
        comments: [
          ...c.comments,
          Comment(_id('comment'), 'me', text.trim(), DateTime.now()),
        ],
      ),
    );
  }

  void toggleLabel(String cardId, String labelId) {
    final c = card(cardId);
    final labels = [...c.labels];
    labels.contains(labelId) ? labels.remove(labelId) : labels.add(labelId);
    updateCard(c.copyWith(labels: labels));
  }

  void toggleMember(String cardId, String personId) {
    final c = card(cardId);
    final members = [...c.members];
    if (members.contains(personId)) {
      members.remove(personId);
    } else {
      members.add(personId);
      if (personId == 'me') _log(cardId, 'joined this card');
    }
    updateCard(c.copyWith(members: members));
  }

  void setDue(String cardId, DateTime? due) {
    final c = card(cardId);
    if (due != null) _log(cardId, 'set this card to be due ${shortDate(due)}');
    updateCard(c.copyWith(due: () => due, dueDone: due == null ? false : null));
  }

  void toggleDueDone(String cardId) {
    final c = card(cardId);
    if (!c.dueDone) _log(cardId, 'marked the due date complete');
    updateCard(c.copyWith(dueDone: !c.dueDone));
  }

  // ---- Filters -------------------------------------------------------------

  CardFilter filterOf(String boardId) =>
      _filters[boardId] ?? const CardFilter();

  void setFilter(String boardId, CardFilter filter) {
    _filters[boardId] = filter;
    notifyListeners();
  }

  // ---- Notifications ---------------------------------------------------------

  List<Notice> get notices => List.unmodifiable(_notices);

  int get unread => _notices.where((n) => n.unread).length;

  void markRead(String noticeId) {
    final i = _notices.indexWhere((n) => n.id == noticeId);
    if (i < 0 || !_notices[i].unread) return;
    final n = _notices[i];
    _notices[i] = Notice(
      id: n.id,
      kind: n.kind,
      actorId: n.actorId,
      text: n.text,
      boardId: n.boardId,
      cardId: n.cardId,
      at: n.at,
    );
    notifyListeners();
  }

  void markAllRead() {
    for (final n in [..._notices]) {
      if (n.unread) markRead(n.id);
    }
  }
}

final sessionProvider = Provider<CoworkSession>(
  (_) => CoworkSession(),
  dispose: (session) => session.dispose(),
);

extension CoworkSessionContext on BuildContext {
  /// The session above this context.
  CoworkSession get cowork => sessionProvider.of(this);
}
