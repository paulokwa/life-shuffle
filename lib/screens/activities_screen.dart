import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/activity.dart';
import '../services/starter_activity_library.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/category_chip.dart';
import '../widgets/life_shuffle_header.dart';
import '../widgets/ls_card.dart';
import 'outside_events_screen.dart';

enum _ActivityVisibility { all, active, paused }

class ActivitiesScreen extends StatefulWidget {
  const ActivitiesScreen({super.key});

  @override
  State<ActivitiesScreen> createState() => _ActivitiesScreenState();
}

class _ActivitiesScreenState extends State<ActivitiesScreen> {
  final _searchController = TextEditingController();
  _ActivityVisibility _visibility = _ActivityVisibility.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Activity> _filteredActivities(List<Activity> activities) {
    final query = _searchController.text.trim().toLowerCase();
    return activities.where((activity) {
      final matchesQuery = query.isEmpty ||
          activity.title.toLowerCase().contains(query) ||
          activity.category.toLowerCase().contains(query);
      final matchesVisibility = switch (_visibility) {
        _ActivityVisibility.all => true,
        _ActivityVisibility.active => activity.enabled,
        _ActivityVisibility.paused => !activity.enabled,
      };
      return matchesQuery && matchesVisibility;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final activities = state.activities;
    final filteredActivities = _filteredActivities(activities);

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LifeShuffleHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 128),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        'Activities',
                        style: GoogleFonts.lora(
                          fontSize: 32,
                          fontWeight: FontWeight.w500,
                          color: textPrimary,
                          height: 1.2,
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () => showActivityFormSheet(context),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          backgroundColor: primaryTerracotta,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Add'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () => _showStarterPicker(context),
                    borderRadius: BorderRadius.circular(20),
                    child: LsCard(
                      color: const Color(0xFFFFF8F5),
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: primaryTerracotta.withValues(alpha: 0.12),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.auto_awesome_rounded,
                              size: 16,
                              color: primaryTerracotta,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Browse starter activities',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: textPrimary,
                                  ),
                                ),
                                Text(
                                  'Pick from a built-in library to get started quickly',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 12,
                                    color: textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 14,
                            color: textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    key: const ValueKey('activities-outside-events-entry'),
                    onTap: () => _openOutsideEvents(context, state),
                    borderRadius: BorderRadius.circular(20),
                    child: LsCard(
                      color: const Color(0xFFEEF6F2),
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: accentSage.withValues(alpha: 0.14),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.travel_explore_rounded,
                              size: 17,
                              color: accentSage,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Discover outside events',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: textPrimary,
                                  ),
                                ),
                                Text(
                                  'Browse sourced local ideas and add one to your plan',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 12,
                                    color: textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 14,
                            color: textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'YOUR ACTIVITIES',
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1.0,
                      color: textMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (activities.isNotEmpty) ...[
                    TextField(
                      key: const ValueKey('activities-search-field'),
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Search activities',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _searchController.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear search',
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.close_rounded),
                              ),
                        filled: true,
                        fillColor: surfaceWhite,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: const BorderSide(color: borderWarm),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: const BorderSide(color: borderWarm),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final option in _ActivityVisibility.values)
                          ChoiceChip(
                            label: Text(switch (option) {
                              _ActivityVisibility.all => 'All',
                              _ActivityVisibility.active => 'Active',
                              _ActivityVisibility.paused => 'Paused',
                            }),
                            selected: _visibility == option,
                            onSelected: (_) =>
                                setState(() => _visibility = option),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (activities.isEmpty)
                    LsCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'No activities yet',
                            style: GoogleFonts.dmSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Browse the starter library above to get started quickly, or tap + Add to create your own.',
                            style: GoogleFonts.dmSans(
                              fontSize: 13,
                              color: textMuted,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton(
                                onPressed: () => _showStarterPicker(context),
                                child: const Text('Choose starters'),
                              ),
                              OutlinedButton(
                                onPressed: () => showActivityFormSheet(context),
                                child: const Text('Add your own'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                  else if (filteredActivities.isEmpty)
                    LsCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'No matching activities',
                            style: GoogleFonts.dmSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Try a different search or show all activities.',
                            style: GoogleFonts.dmSans(
                              fontSize: 13,
                              color: textMuted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _visibility = _ActivityVisibility.all;
                              });
                            },
                            child: const Text('Clear filters'),
                          ),
                        ],
                      ),
                    )
                  else
                    ...filteredActivities.map(
                      (activity) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _ActivityCard(
                          activity: activity,
                          onEdit: () => showActivityFormSheet(
                            context,
                            activity: activity,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openOutsideEvents(BuildContext context, AppState state) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AppStateScope(
          state: state,
          child: const OutsideEventsScreen(),
        ),
      ),
    );
  }

  void _showStarterPicker(BuildContext context) {
    final appState = AppStateScope.of(context);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return _StarterPickerSheet(appState: appState);
      },
    );
  }
}

/// Opens the activity add/edit form as a bottom sheet. The single editor
/// behind both [ActivitiesScreen]'s "+ Add"/edit-card taps and the Plan
/// screen's day sheet "Edit activity" action, so there is only one place
/// that knows how to add or edit an [Activity].
Future<void> showActivityFormSheet(BuildContext context, {Activity? activity}) {
  final appState = AppStateScope.of(context);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return _ActivityFormSheet(
        appState: appState,
        activity: activity,
        onSave: ({
          required String title,
          required String category,
          required int durationMinutes,
          required String preferredTime,
          required int difficulty,
          required String energy,
          required String social,
          required int maxPerWeek,
          required List<int> allowedWeekdays,
          required bool noConsecutiveDays,
          required bool enabled,
          required bool mustIncludeInPlans,
        }) {
          if (activity == null) {
            appState.addActivity(
              title: title,
              category: category,
              durationMinutes: durationMinutes,
              preferredTime: preferredTime,
              difficulty: difficulty,
              energy: energy,
              social: social,
              maxPerWeek: maxPerWeek,
              allowedWeekdays: allowedWeekdays,
              noConsecutiveDays: noConsecutiveDays,
              enabled: enabled,
              mustIncludeInPlans: mustIncludeInPlans,
            );
          } else {
            appState.updateActivity(
              activity.id,
              title: title,
              category: category,
              durationMinutes: durationMinutes,
              preferredTime: preferredTime,
              difficulty: difficulty,
              energy: energy,
              social: social,
              maxPerWeek: maxPerWeek,
              allowedWeekdays: allowedWeekdays,
              noConsecutiveDays: noConsecutiveDays,
              enabled: enabled,
              mustIncludeInPlans: mustIncludeInPlans,
            );
          }
          Navigator.of(sheetContext).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                activity == null ? 'Activity added.' : 'Activity saved.',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
      );
    },
  );
}

class _StarterPickerSheet extends StatefulWidget {
  const _StarterPickerSheet({required this.appState});

  final AppState appState;

  @override
  State<_StarterPickerSheet> createState() => _StarterPickerSheetState();
}

class _StarterPickerSheetState extends State<_StarterPickerSheet> {
  final Set<String> _expandedCategories = <String>{};

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.86;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: backgroundCream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: borderWarmStrong,
                      borderRadius: BorderRadius.circular(100),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Starter library',
                  style: GoogleFonts.lora(
                    fontSize: 26,
                    fontWeight: FontWeight.w500,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Add a few useful options now. You can edit every starter later.',
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color: textMuted,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              itemCount: StarterActivityLibrary.groups.length,
              itemBuilder: (context, index) {
                final group = StarterActivityLibrary.groups[index];
                final expanded = _expandedCategories.contains(group.category);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _StarterCategorySection(
                    group: group,
                    expanded: expanded,
                    appState: widget.appState,
                    onToggleExpanded: () {
                      setState(() {
                        if (expanded) {
                          _expandedCategories.remove(group.category);
                        } else {
                          _expandedCategories.add(group.category);
                        }
                      });
                    },
                    onChanged: () => setState(() {}),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StarterCategorySection extends StatelessWidget {
  const _StarterCategorySection({
    required this.group,
    required this.expanded,
    required this.appState,
    required this.onToggleExpanded,
    required this.onChanged,
  });

  final StarterActivityGroup group;
  final bool expanded;
  final AppState appState;
  final VoidCallback onToggleExpanded;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final visibleActivities =
        expanded ? group.activities : group.activities.take(2).toList();
    final hiddenCount = group.activities.length - visibleActivities.length;

    return LsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CategoryChip(category: group.category),
              const Spacer(),
              if (group.activities.length > 2)
                GestureDetector(
                  onTap: onToggleExpanded,
                  child: Text(
                    expanded ? 'Show less' : 'See more',
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: primaryTerracotta,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          ...visibleActivities.map(
            (activity) {
              final isAdded = appState.hasStarterActivity(activity);
              return _StarterActivityRow(
                activity: activity,
                isAdded: isAdded,
                isUnavailable:
                    !isAdded && appState.hasActivityTitle(activity.title),
                onAdd: () {
                  appState.addStarterActivity(activity);
                  onChanged();
                },
                onRemove: () {
                  appState.removeStarterActivity(activity);
                  onChanged();
                },
              );
            },
          ),
          if (!expanded && hiddenCount > 0) ...[
            const SizedBox(height: 4),
            Text(
              '$hiddenCount more in ${group.category}',
              style: GoogleFonts.dmSans(
                fontSize: 12,
                color: textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StarterActivityRow extends StatelessWidget {
  const _StarterActivityRow({
    required this.activity,
    required this.isAdded,
    required this.isUnavailable,
    required this.onAdd,
    required this.onRemove,
  });

  final Activity activity;
  final bool isAdded;
  final bool isUnavailable;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final label = isAdded
        ? 'Undo'
        : isUnavailable
            ? 'In list'
            : 'Add';
    final canTap = isAdded || !isUnavailable;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity.title,
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${activity.duration} / ${_preferredTimeLabel(activity.preferredTime)} / Max ${activity.maxPerWeek}/week',
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    color: textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Semantics(
            button: true,
            enabled: canTap,
            label: isAdded
                ? 'Undo adding ${activity.title}'
                : isUnavailable
                    ? '${activity.title} is already in your activities'
                    : 'Add ${activity.title}',
            child: GestureDetector(
              onTap: canTap ? (isAdded ? onRemove : onAdd) : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                height: 34,
                padding: EdgeInsets.only(
                  left: isAdded ? 10 : 12,
                  right: 12,
                ),
                decoration: BoxDecoration(
                  color:
                      isAdded || isUnavailable ? warmBeige : primaryTerracotta,
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(
                    color: isAdded
                        ? primaryTerracotta
                        : isUnavailable
                            ? borderWarmStrong
                            : primaryTerracotta,
                  ),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isAdded) ...[
                      const Icon(
                        Icons.undo_rounded,
                        size: 14,
                        color: primaryTerracotta,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      label,
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isAdded
                            ? primaryTerracotta
                            : isUnavailable
                                ? textMuted
                                : Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _preferredTimeLabel(String value) {
    return switch (value) {
      'morning' => 'Morning',
      'afternoon' => 'Afternoon',
      'evening' => 'Evening',
      _ => 'Anytime',
    };
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    required this.activity,
    required this.onEdit,
  });

  final Activity activity;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);

    return AnimatedOpacity(
      opacity: activity.enabled ? 1.0 : 0.52,
      duration: const Duration(milliseconds: 200),
      child: GestureDetector(
        onTap: onEdit,
        behavior: HitTestBehavior.opaque,
        child: LsCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activity.title,
                      style: GoogleFonts.dmSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _ActivityMetaChip(
                          child: CategoryChip(category: activity.category),
                        ),
                        _ActivityMetaText(label: activity.duration),
                        _ActivityMetaText(
                          label: _preferredTimeLabel(activity.preferredTime),
                        ),
                        _ActivityMetaText(
                          label: _ruleSummary(activity),
                        ),
                        if (state.difficultyEnabled)
                          _DimensionChip(
                            label: 'Difficulty ${activity.difficulty}/5',
                          ),
                        if (state.energyEnabled)
                          _DimensionChip(
                            label: Activity.optionLabel(activity.energy),
                          ),
                        if (state.socialEnabled)
                          _DimensionChip(
                            label: Activity.optionLabel(activity.social),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _ActivityCardActions(
                enabled: activity.enabled,
                onToggle: () => state.setActivityEnabled(
                  activity.id,
                  enabled: !activity.enabled,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _preferredTimeLabel(String value) {
    return switch (value) {
      'morning' => 'Morning',
      'afternoon' => 'Afternoon',
      'evening' => 'Evening',
      _ => 'Anytime',
    };
  }

  static String _ruleSummary(Activity activity) {
    final days = activity.allowedWeekdays.length == 7
        ? 'any day'
        : '${activity.allowedWeekdays.length} days';
    final consecutive = activity.noConsecutiveDays ? ', no back-to-back' : '';
    return 'Up to ${activity.maxPerWeek}/week, $days$consecutive';
  }
}

class _ActivityMetaText extends StatelessWidget {
  const _ActivityMetaText({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 24),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          label,
          style: GoogleFonts.dmSans(fontSize: 12, color: textMuted),
        ),
      ),
    );
  }
}

class _ActivityMetaChip extends StatelessWidget {
  const _ActivityMetaChip({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 24),
      child: Align(alignment: Alignment.centerLeft, child: child),
    );
  }
}

class _ActivityCardActions extends StatelessWidget {
  const _ActivityCardActions({
    required this.enabled,
    required this.onToggle,
  });

  final bool enabled;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: onToggle,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Icon(
              enabled ? Icons.toggle_on_rounded : Icons.toggle_off_rounded,
              size: 34,
              color: enabled ? accentSage : textMuted,
            ),
          ),
        ),
        const SizedBox(width: 4),
        const Icon(Icons.edit_rounded, size: 16, color: textMuted),
      ],
    );
  }
}

class _DimensionChip extends StatelessWidget {
  const _DimensionChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: warmBeige,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        label,
        style: GoogleFonts.dmSans(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: textMuted,
        ),
      ),
    );
  }
}

class DimensionFields extends StatelessWidget {
  const DimensionFields({
    super.key,
    required this.difficultyEnabled,
    required this.energyEnabled,
    required this.socialEnabled,
    required this.difficulty,
    required this.energy,
    required this.social,
    required this.onDifficultyChanged,
    required this.onEnergyChanged,
    required this.onSocialChanged,
    required this.inputDecoration,
  });

  final bool difficultyEnabled;
  final bool energyEnabled;
  final bool socialEnabled;
  final int difficulty;
  final String energy;
  final String social;
  final ValueChanged<int> onDifficultyChanged;
  final ValueChanged<String> onEnergyChanged;
  final ValueChanged<String> onSocialChanged;
  final InputDecoration Function(String label) inputDecoration;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surfaceWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderWarm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Extra planning details',
            style: GoogleFonts.dmSans(
              fontSize: 12,
              color: textMuted,
            ),
          ),
          const SizedBox(height: 10),
          if (difficultyEnabled)
            DropdownButtonFormField<int>(
              initialValue: difficulty,
              decoration: inputDecoration('Difficulty'),
              items: List.generate(
                5,
                (index) {
                  final value = index + 1;
                  return DropdownMenuItem(
                    value: value,
                    child: Text('$value/5'),
                  );
                },
              ),
              onChanged: (value) {
                if (value != null) onDifficultyChanged(value);
              },
            ),
          if (difficultyEnabled && (energyEnabled || socialEnabled))
            const SizedBox(height: 10),
          if (energyEnabled)
            DropdownButtonFormField<String>(
              initialValue: energy,
              decoration: inputDecoration('Energy'),
              items: Activity.energyLevels
                  .map(
                    (value) => DropdownMenuItem(
                      value: value,
                      child: Text(Activity.optionLabel(value)),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) onEnergyChanged(value);
              },
            ),
          if (energyEnabled && socialEnabled) const SizedBox(height: 10),
          if (socialEnabled)
            DropdownButtonFormField<String>(
              initialValue: social,
              decoration: inputDecoration('Social'),
              items: Activity.socialLevels
                  .map(
                    (value) => DropdownMenuItem(
                      value: value,
                      child: Text(Activity.optionLabel(value)),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) onSocialChanged(value);
              },
            ),
        ],
      ),
    );
  }
}

class _ActivityFormSheet extends StatefulWidget {
  const _ActivityFormSheet({
    required this.appState,
    required this.activity,
    required this.onSave,
  });

  final AppState appState;
  final Activity? activity;
  final void Function({
    required String title,
    required String category,
    required int durationMinutes,
    required String preferredTime,
    required int difficulty,
    required String energy,
    required String social,
    required int maxPerWeek,
    required List<int> allowedWeekdays,
    required bool noConsecutiveDays,
    required bool enabled,
    required bool mustIncludeInPlans,
  }) onSave;

  @override
  State<_ActivityFormSheet> createState() => _ActivityFormSheetState();
}

class _ActivityFormSheetState extends State<_ActivityFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _durationController;
  late final TextEditingController _maxPerWeekController;
  late String _category;
  late String _preferredTime;
  late int _difficulty;
  late String _energy;
  late String _social;
  late Set<int> _allowedWeekdays;
  late bool _noConsecutiveDays;
  late bool _enabled;
  late bool _mustIncludeInPlans;

  @override
  void initState() {
    super.initState();
    final activity = widget.activity;
    _titleController = TextEditingController(text: activity?.title ?? '');
    _durationController = TextEditingController(
      text: '${activity?.durationMinutes ?? 45}',
    );
    _maxPerWeekController = TextEditingController(
      text: '${activity?.maxPerWeek ?? 1}',
    );
    _category = activity?.category ?? 'Outside';
    _preferredTime = activity?.preferredTime ?? 'anytime';
    _difficulty = activity?.difficulty ?? widget.appState.defaultDifficulty;
    _energy = activity?.energy ?? widget.appState.defaultEnergy;
    _social = activity?.social ?? widget.appState.defaultSocial;
    _allowedWeekdays = Set<int>.from(
      activity?.allowedWeekdays ?? Activity.allWeekdays,
    );
    _noConsecutiveDays = activity?.noConsecutiveDays ?? false;
    _enabled = activity?.enabled ?? true;
    _mustIncludeInPlans = activity?.mustIncludeInPlans ?? false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _durationController.dispose();
    _maxPerWeekController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: const BoxDecoration(
          color: backgroundCream,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: borderWarmStrong,
                      borderRadius: BorderRadius.circular(100),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  widget.activity == null ? 'Add activity' : 'Edit activity',
                  style: GoogleFonts.lora(
                    fontSize: 26,
                    fontWeight: FontWeight.w500,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _titleController,
                  textInputAction: TextInputAction.next,
                  decoration: _inputDecoration('Title'),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Add a title';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: _inputDecoration('Category'),
                  items: Activity.categories
                      .map(
                        (category) => DropdownMenuItem(
                          value: category,
                          child: Text(category),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _category = value);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _durationController,
                  keyboardType: TextInputType.number,
                  decoration: _inputDecoration('Duration minutes'),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return null;
                    final parsed = int.tryParse(value.trim());
                    if (parsed == null || parsed <= 0) {
                      return 'Use a number of minutes';
                    }
                    if (parsed > 720) return 'Keep it under 12 hours';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _preferredTime,
                  decoration: _inputDecoration('Preferred time'),
                  items: Activity.preferredTimes
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(_preferredTimeLabel(value)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _preferredTime = value);
                  },
                ),
                if (_hasEnabledDimensions) ...[
                  const SizedBox(height: 12),
                  DimensionFields(
                    difficultyEnabled: widget.appState.difficultyEnabled,
                    energyEnabled: widget.appState.energyEnabled,
                    socialEnabled: widget.appState.socialEnabled,
                    difficulty: _difficulty,
                    energy: _energy,
                    social: _social,
                    onDifficultyChanged: (value) {
                      setState(() => _difficulty = value);
                    },
                    onEnergyChanged: (value) {
                      setState(() => _energy = value);
                    },
                    onSocialChanged: (value) {
                      setState(() => _social = value);
                    },
                    inputDecoration: _inputDecoration,
                  ),
                ],
                const SizedBox(height: 12),
                Theme(
                  data: Theme.of(context).copyWith(
                    dividerColor: Colors.transparent,
                  ),
                  child: Material(
                    color: surfaceWhite,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: const BorderSide(color: borderWarm),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ExpansionTile(
                      key: const ValueKey('activity-planning-options'),
                      initiallyExpanded: true,
                      title: Text(
                        'Planning options',
                        style: GoogleFonts.dmSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        'Choose how often and when this can appear.',
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          color: textMuted,
                        ),
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                      children: [
                        TextFormField(
                          controller: _maxPerWeekController,
                          keyboardType: TextInputType.number,
                          decoration: _inputDecoration(
                            'How often each week?',
                            helperText: 'Up to ${_allowedWeekdays.length}, '
                                'based on your available days',
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return null;
                            }
                            final parsed = int.tryParse(value.trim());
                            if (parsed == null || parsed <= 0) {
                              return 'Use a number from 1 to 7';
                            }
                            if (parsed > 7) return 'Keep it to 7 or fewer';
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        _WeekdaySelector(
                          selectedWeekdays: _allowedWeekdays,
                          onChanged: (weekday) {
                            setState(() {
                              if (_allowedWeekdays.contains(weekday)) {
                                if (_allowedWeekdays.length > 1) {
                                  _allowedWeekdays.remove(weekday);
                                }
                              } else {
                                _allowedWeekdays.add(weekday);
                              }
                              _clampMaxPerWeekToAllowedDays();
                            });
                          },
                        ),
                        const SizedBox(height: 12),
                        SwitchListTile.adaptive(
                          value: _mustIncludeInPlans,
                          activeThumbColor: accentSage,
                          activeTrackColor: accentSage.withValues(alpha: 0.28),
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'Always try to include this',
                            style: GoogleFonts.dmSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: textPrimary,
                            ),
                          ),
                          subtitle: Text(
                            'Adds this first, then fills the rest of the plan.',
                            style: GoogleFonts.dmSans(
                              fontSize: 12,
                              color: textMuted,
                            ),
                          ),
                          onChanged: (value) {
                            setState(() => _mustIncludeInPlans = value);
                          },
                        ),
                        const Divider(height: 1, color: borderWarm),
                        SwitchListTile.adaptive(
                          value: _noConsecutiveDays,
                          activeThumbColor: accentSage,
                          activeTrackColor: accentSage.withValues(alpha: 0.28),
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'Avoid back-to-back days',
                            style: GoogleFonts.dmSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: textPrimary,
                            ),
                          ),
                          subtitle: Text(
                            'Spreads this out when another day is available.',
                            style: GoogleFonts.dmSans(
                              fontSize: 12,
                              color: textMuted,
                            ),
                          ),
                          onChanged: (value) {
                            setState(() => _noConsecutiveDays = value);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Material(
                  color: surfaceWhite,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(color: borderWarm),
                  ),
                  child: SwitchListTile.adaptive(
                    value: _enabled,
                    activeThumbColor: accentSage,
                    activeTrackColor: accentSage.withValues(alpha: 0.28),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 2,
                    ),
                    title: Text(
                      'Use in future plans',
                      style: GoogleFonts.dmSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      'Turn this off to pause it without losing it.',
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        color: textMuted,
                      ),
                    ),
                    onChanged: (value) => setState(() => _enabled = value),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: SheetButton(
                        label: 'Cancel',
                        foreground: textMuted,
                        background: Colors.transparent,
                        hasBorder: true,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SheetButton(
                        label: 'Save',
                        foreground: Colors.white,
                        background: primaryTerracotta,
                        onTap: _save,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, {String? helperText}) {
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.dmSans(color: textMuted),
      helperText: helperText,
      helperStyle: GoogleFonts.dmSans(fontSize: 11, color: textMuted),
      filled: true,
      fillColor: surfaceWhite,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: borderWarm),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: borderWarm),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: primaryTerracotta),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: primaryTerracotta),
      ),
    );
  }

  /// Prevents an impossible rule (more occurrences per week than there are
  /// allowed days to place them on) by lowering the max-per-week field
  /// whenever it no longer fits the current allowed-days selection.
  void _clampMaxPerWeekToAllowedDays() {
    final parsed = int.tryParse(_maxPerWeekController.text.trim());
    if (parsed == null) return;
    final maxAllowed = _allowedWeekdays.length;
    if (parsed > maxAllowed) {
      _maxPerWeekController.text = '$maxAllowed';
    }
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final duration = int.tryParse(_durationController.text.trim()) ?? 45;
    final allowedWeekdays = _allowedWeekdays.toList()..sort();
    final maxPerWeek = int.tryParse(_maxPerWeekController.text.trim()) ?? 1;
    final clampedMaxPerWeek =
        maxPerWeek.clamp(1, 7).toInt().clamp(1, allowedWeekdays.length).toInt();
    widget.onSave(
      title: _titleController.text.trim(),
      category: _category,
      durationMinutes: duration.clamp(5, 720).toInt(),
      preferredTime: _preferredTime,
      difficulty: _difficulty,
      energy: _energy,
      social: _social,
      maxPerWeek: clampedMaxPerWeek,
      allowedWeekdays: allowedWeekdays,
      noConsecutiveDays: _noConsecutiveDays,
      enabled: _enabled,
      mustIncludeInPlans: _mustIncludeInPlans,
    );
  }

  bool get _hasEnabledDimensions =>
      widget.appState.difficultyEnabled ||
      widget.appState.energyEnabled ||
      widget.appState.socialEnabled;

  static String _preferredTimeLabel(String value) {
    return switch (value) {
      'morning' => 'Morning',
      'afternoon' => 'Afternoon',
      'evening' => 'Evening',
      _ => 'Anytime',
    };
  }
}

class _WeekdaySelector extends StatelessWidget {
  const _WeekdaySelector({
    required this.selectedWeekdays,
    required this.onChanged,
  });

  final Set<int> selectedWeekdays;
  final ValueChanged<int> onChanged;

  static const _labels = {
    1: 'M',
    2: 'T',
    3: 'W',
    4: 'T',
    5: 'F',
    6: 'S',
    7: 'S',
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surfaceWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderWarm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Allowed days',
            style: GoogleFonts.dmSans(
              fontSize: 12,
              color: textMuted,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: Activity.allWeekdays.map((weekday) {
              final selected = selectedWeekdays.contains(weekday);
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: weekday == Activity.allWeekdays.last ? 0 : 6,
                  ),
                  child: GestureDetector(
                    onTap: () => onChanged(weekday),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      height: 36,
                      decoration: BoxDecoration(
                        color: selected ? primaryTerracotta : backgroundCream,
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(
                          color: selected ? primaryTerracotta : borderWarm,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _labels[weekday]!,
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class SheetButton extends StatelessWidget {
  const SheetButton({
    super.key,
    required this.label,
    required this.foreground,
    required this.background,
    required this.onTap,
    this.hasBorder = false,
  });

  final String label;
  final Color foreground;
  final Color background;
  final VoidCallback onTap;
  final bool hasBorder;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(100),
          border: hasBorder ? Border.all(color: borderWarmStrong) : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: GoogleFonts.dmSans(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: foreground,
          ),
        ),
      ),
    );
  }
}
