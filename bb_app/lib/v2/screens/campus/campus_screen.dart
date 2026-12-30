import 'package:flutter/material.dart';

import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';

class CampusScreen extends StatelessWidget {
  const CampusScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: BBColors.of(context).bg,
        body: const SafeArea(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: PageHeader('Campus Intelligence',
                'Weather and satellite data for the CSUN campus.'),
          ),
        ),
      );
}
