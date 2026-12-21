import 'package:flutter_test/flutter_test.dart';
import 'package:jal_sanchar/features/announcements/data/models/official_update_model.dart';
import 'package:jal_sanchar/features/announcements/presentation/announcements_screen.dart';
import 'package:jal_sanchar/features/important_notices/presentation/important_notices_screen.dart';

OfficialUpdateModel _update({
  OfficialUpdateKind kind = OfficialUpdateKind.announcement,
  String scope = 'Pune',
  String category = 'interruption',
  OfficialUpdatePriority priority = OfficialUpdatePriority.high,
  String message = 'Supply will be reduced on Monday for pipeline repairs.',
  String? area,
}) {
  return OfficialUpdateModel(
    id: 'u1',
    kind: kind,
    scopeId: scope,
    category: category,
    priority: priority,
    title: 'Pipeline repair',
    message: message,
    areaDescription: area,
    dataSource: 'Pune Municipal Corporation',
    status: UpdateStatus.published,
    publishedAt: DateTime(2026, 12, 20),
  );
}

void main() {
  test('a complete update passes validation', () {
    expect(_update().validate(), isEmpty);
  });

  test('a category from the other kind is rejected', () {
    expect(_update(category: 'maintenance').validate(), isNotEmpty);
  });

  test('announcement view shows area, date, priority and source', () {
    final view = WaterAnnouncement.fromOfficial(_update(area: 'Ward 5'));

    expect(view.area, 'Ward 5, Pune');
    expect(view.publishedLabel, 'Published 20 Dec 2026');
    expect(view.category, AnnouncementCategory.interruption);
    expect(view.isImportant, isTrue);
    expect(view.source, 'Pune Municipal Corporation');
  });

  test('state-wide updates are labelled for all of Maharashtra', () {
    final view = WaterAnnouncement.fromOfficial(_update(scope: 'Maharashtra'));

    expect(view.area, 'All of Maharashtra');
  });

  test('notice view maps category and priority', () {
    final view = ImportantNotice.fromOfficial(
      _update(
        kind: OfficialUpdateKind.notice,
        category: 'safety',
        priority: OfficialUpdatePriority.urgent,
      ),
    );

    expect(view.category, NoticeCategory.safety);
    expect(view.priority, NoticePriority.urgent);
  });

  test('long notice messages get a short summary', () {
    final view = ImportantNotice.fromOfficial(
      _update(kind: OfficialUpdateKind.notice, message: 'A' * 300),
    );

    expect(view.summary.length, lessThanOrEqualTo(140));
    expect(view.details.length, 300);
  });
}
