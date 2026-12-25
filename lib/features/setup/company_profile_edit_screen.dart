// company_profile_edit_screen.dart
//
// Thin wrapper so the router has a distinct route name. Reuses the setup form.

import 'package:flutter/material.dart';

import 'company_setup_screen.dart';

class CompanyProfileEditScreen extends StatelessWidget {
  const CompanyProfileEditScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const CompanySetupScreen(editMode: true);
  }
}