import 'package:get/get.dart';
import 'package:komnotmorng2/models/schedules/schedules_model.dart';
import 'package:komnotmorng2/viewmodels/schedules/select_sche_vm.dart';

Schedule schedule(
  int id,
  String title,
  DateTime end, {
  DateTime? start,
  String status = 'scheduled',
}) => Schedule(
  id: id,
  userId: 42,
  categoryId: 1,
  title: title,
  startAt: start ?? end.subtract(const Duration(minutes: 30)),
  endAt: end,
  priority: 'medium',
  status: status,
  categoryName: 'Study',
  createdAt: end,
  updatedAt: end,
);

class StubScheduleList extends SelectScheduleVM {
  StubScheduleList([this.fixtures = const []]) {
    schedules.assignAll(fixtures);
  }

  final List<Schedule> fixtures;
  int fetchCount = 0;

  @override
  Future<void> fetchSchedules() async {
    fetchCount++;
    schedules.assignAll(fixtures);
  }
}
