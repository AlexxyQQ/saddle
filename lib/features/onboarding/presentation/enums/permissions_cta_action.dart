import 'package:flutter/material.dart';

enum PermissionsCtaAction {
  retry,
  waiting,
  requestAll,
  proceed;

  IconData get icon => this == retry ? Icons.refresh : Icons.arrow_forward;
}
