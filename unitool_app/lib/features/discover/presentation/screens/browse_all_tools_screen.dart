import 'package:flutter/material.dart';
import 'package:unitool_app/features/discover/presentation/screens/discover_screen.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';

class BrowseAllToolsScreen extends StatelessWidget {
  const BrowseAllToolsScreen({
    super.key,
    this.tools = const [],
    this.isEmbedded = false,
  });

  final List<ToolModel> tools;
  final bool isEmbedded;

  @override
  Widget build(BuildContext context) {
    return DiscoverScreen(isEmbedded: isEmbedded, initialTools: tools);
  }
}