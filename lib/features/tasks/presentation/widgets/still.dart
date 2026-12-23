import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../../core/settings/app_settings.dart';
import '../../../../core/settings/options.dart';
import '../../../../core/theme/gloss.dart';

/// El fondo no se mueve: lo pide el sistema o se apago en configuracion.
bool backdropStill(BuildContext context) =>
    motionOff(context) || !context.watch<AppSettings>().on(Flag.motion);
