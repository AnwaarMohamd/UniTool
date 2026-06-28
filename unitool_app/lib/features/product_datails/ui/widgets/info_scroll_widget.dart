import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/home/data/models/home_tool_model.dart';

class InfoScrollWidget extends StatelessWidget {
  final ToolModel tool;

  const InfoScrollWidget({super.key, required this.tool});

  @override
  Widget build(BuildContext context) {
    final items = [
      {
        'icon': Remix.tools_line,
        'title': 'Condition',
        'val': tool.condition,
        'color': AppColors.primary,
      },
      {
        'icon': Remix.map_pin_line,
        'title': 'Location',
        'val': tool.location,
        'color': Colors.blue,
      },
      if (tool.isForRent)
        {
          'icon': Remix.calendar_event_line,
          'title': 'Rent Period',
          'val': tool.rentalPeriod,
          'color': Colors.orange,
        }
      else
        {
          'icon': Remix.shopping_bag_3_line,
          'title': 'Quantity',
          'val': tool.quantity.toString(),
          'color': Colors.orange,
        },
      {
        'icon': Remix.checkbox_circle_line,
        'title': 'Status',
        'val': tool.availabilityLabel,
        'color': tool.available ? Colors.green : Colors.red,
      },
    ];

    return SizedBox(
      height: 95,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        itemBuilder: (context, i) {
          final item = items[i];

          return Container(
            width: 150,
            margin: const EdgeInsets.symmetric(horizontal: 5),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Icon(
                      item['icon'] as IconData,
                      size: 20,
                      color: item['color'] as Color,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      item['title'] as String,
                      style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  item['val'] as String,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: item['title'] == 'Status'
                        ? item['color'] as Color
                        : Colors.black87,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
