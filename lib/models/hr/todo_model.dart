class TodoUser {
  final String id;
  final String name;
  final String email;
  final String? epfPretty;

  TodoUser({
    required this.id,
    required this.name,
    required this.email,
    this.epfPretty,
  });

  factory TodoUser.fromJson(Map<String, dynamic> json) {
    final epf = json['epf'];
    String? epfPretty;
    if (epf is Map) {
      epfPretty = epf['pretty']?.toString();
    }
    final nameStr = (json['name'] ?? '').toString().trim();
    final emailStr = (json['email'] ?? '').toString().trim();
    return TodoUser(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: nameStr.isNotEmpty ? nameStr : (emailStr.isNotEmpty ? emailStr : 'Unknown User'),
      email: emailStr,
      epfPretty: epfPretty,
    );
  }
}

class PaginatedTodosResult {
  final List<TodoItem> todos;
  final int page;
  final int limit;
  final int total;
  final int pages;
  final bool hasMore;

  const PaginatedTodosResult({
    required this.todos,
    required this.page,
    required this.limit,
    required this.total,
    required this.pages,
    required this.hasMore,
  });
}

class TodoItem {
  final String id;
  final String title;
  final String type;
  final String zone;
  final bool completed;
  final bool rejected;
  final String status; // pending | approved | rejected
  final String? rejectionReason;
  final TodoUser? user;
  final TodoUser? by;
  final int? cts; // Created timestamp
  final int? uts; // Updated timestamp
  final Map<String, dynamic>? payload;
  final Map<String, dynamic>? meta;
  final bool waitingForPreviousStage;
  final Map<String, dynamic> raw;

  TodoItem({
    required this.id,
    required this.title,
    required this.type,
    required this.zone,
    required this.completed,
    this.rejected = false,
    this.status = 'pending',
    this.rejectionReason,
    this.user,
    this.by,
    this.cts,
    this.uts,
    this.payload,
    this.meta,
    this.waitingForPreviousStage = false,
    required this.raw,
  });

  factory TodoItem.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'];
    final byJson = json['by'];
    final payloadJson = json['payload'];
    final metaJson = json['meta'];

    final bool isCompleted = json['completed'] == true;
    final String rawStatus = (json['status'] ?? '').toString().trim().toLowerCase();
    final bool isRejected = json['rejected'] == true ||
        rawStatus == 'rejected' ||
        (metaJson is Map && metaJson['rejected'] == true);

    final String resolvedStatus = isRejected
        ? 'rejected'
        : ((isCompleted || rawStatus == 'approved' || rawStatus == 'completed')
            ? 'approved'
            : 'pending');

    String? rejReason;
    final dynamic rawRej = json['rejection_reason'] ??
        json['rejectionReason'] ??
        (metaJson is Map ? (metaJson['rejection_reason'] ?? metaJson['reason']) : null) ??
        (payloadJson is Map ? payloadJson['rejection_reason'] : null);
    if (rawRej != null && rawRej.toString().trim().isNotEmpty) {
      rejReason = rawRej.toString().trim();
    }

    return TodoItem(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      title: (json['title'] ?? json['name'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      zone: (json['zone'] ?? '').toString(),
      completed: isCompleted || isRejected,
      rejected: isRejected,
      status: resolvedStatus,
      rejectionReason: rejReason,
      user: userJson is Map ? TodoUser.fromJson(Map<String, dynamic>.from(userJson)) : null,
      by: byJson is Map ? TodoUser.fromJson(Map<String, dynamic>.from(byJson)) : null,
      cts: json['cts'] is num ? (json['cts'] as num).toInt() : null,
      uts: json['uts'] is num ? (json['uts'] as num).toInt() : null,
      payload: payloadJson is Map ? Map<String, dynamic>.from(payloadJson) : null,
      meta: metaJson is Map ? Map<String, dynamic>.from(metaJson) : null,
      waitingForPreviousStage: json['waiting_for_previous_stage'] == true,
      raw: json,
    );
  }
}
