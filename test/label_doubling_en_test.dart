// The label-doubling walk for one language, in its own process.
//
// The guard itself lives in label_doubling_support.dart and is shared with the
// other language's file; running both in one process left the second walk
// hanging, and a guard that stalls CI is worse than no guard.
import 'package:flutter_test/flutter_test.dart';

import 'label_doubling_support.dart';

void main() {
  runLabelDoubling('en');
}
