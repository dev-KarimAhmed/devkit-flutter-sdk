import 'package:vcloud/vcloud.dart';

/// Thin facade over the V.cloud room resource.
class QriibRooms {
  const QriibRooms(this.delegate);

  final RoomsResource delegate;
}
