import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unitool_app/core/constants/item_categories.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/features/home/presentation/cubit/home_cubit.dart';
import 'package:unitool_app/features/home/presentation/cubit/home_state.dart';

Future<void> showHomeFilterSheet(BuildContext context, HomeLoaded state) async {
  var draftConditions = Set<String>.from(state.selectedConditions);
  var draftListingTypes = Set<String>.from(state.selectedListingTypes);
  var draftStatuses = Set<String>.from(state.selectedStatuses);

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setSheetState) {
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              18,
              20,
              MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Filters',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 18),
                _MultiChoiceGroup(
                  title: 'Condition',
                  options: ItemCategories.conditions,
                  selected: draftConditions,
                  onChanged: (value) => setSheetState(() {
                    draftConditions = _toggleSetValue(draftConditions, value);
                  }),
                ),
                _MultiChoiceGroup(
                  title: 'Tool Type',
                  options: ItemCategories.listingTypes,
                  selected: draftListingTypes,
                  onChanged: (value) => setSheetState(() {
                    draftListingTypes =
                        _toggleSetValue(draftListingTypes, value);
                  }),
                ),
                _MultiChoiceGroup(
                  title: 'Status',
                  options: ItemCategories.availabilityStatuses,
                  selected: draftStatuses,
                  onChanged: (value) => setSheetState(() {
                    draftStatuses = _toggleSetValue(draftStatuses, value);
                  }),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          context.read<HomeCubit>().clearFilters();
                        },
                        child: const Text('Clear'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          context.read<HomeCubit>().updateFilters(
                            conditions: draftConditions,
                            listingTypes: draftListingTypes,
                            statuses: draftStatuses,
                          );
                        },
                        child: const Text('Apply'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

Set<String> _toggleSetValue(Set<String> current, String value) {
  final updated = Set<String>.from(current);
  if (updated.contains(value)) {
    updated.remove(value);
  } else {
    updated.add(value);
  }
  return updated;
}

class _MultiChoiceGroup extends StatelessWidget {
  const _MultiChoiceGroup({
    required this.title,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final String title;
  final List<String> options;
  final Set<String> selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: options
                .map(
                  (option) => FilterChip(
                    label: Text(option),
                    selected: selected.contains(option),
                    onSelected: (_) => onChanged(option),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}
