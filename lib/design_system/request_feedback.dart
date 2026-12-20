import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

String requestMessage(BuildContext context, Object error) => switch (error) {
  ApiFailure(status: 401) => context.l.sessionExpired,
  ApiFailure(status: 403) => context.l.accessDenied,
  ApiFailure(status: 429) => context.l.tryLater,
  ApiFailure(status: 400 || 409 || 422) => context.l.checkEntries,
  TimeoutException() ||
  SocketException() ||
  http.ClientException() => context.l.connectionError,
  _ => context.l.requestFailed,
};

class RequestFeedback extends StatelessWidget {
  const RequestFeedback(this.error, this.retry, {super.key});
  final Object error;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(Space.xl),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            requestMessage(context, error),
            textAlign: TextAlign.center,
          ),
        ),
        TextButton.icon(
          onPressed: retry,
          icon: const Icon(Icons.refresh),
          label: Text(context.l.tryAgain),
        ),
      ],
    ),
  );
}
