import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:sadafm_mobile/features/profile/models/profile_details.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

String profileInterestLabel(BuildContext context, String code) =>
    switch (code) {
      'MUSIC' => context.l.interestMusic,
      'FILM_TV' => context.l.interestFilmTv,
      'BOOKS' => context.l.interestBooks,
      'SPORT' => context.l.interestSport,
      'FOOTBALL' => context.l.interestFootball,
      'RUNNING' => context.l.interestRunning,
      'COOKING' => context.l.interestCooking,
      'TRAVEL' => context.l.interestTravel,
      'TECHNOLOGY' => context.l.interestTechnology,
      'SCIENCE' => context.l.interestScience,
      'HISTORY' => context.l.interestHistory,
      'ART' => context.l.interestArt,
      'PHOTOGRAPHY' => context.l.interestPhotography,
      'GAMING' => context.l.interestGaming,
      'BUSINESS' => context.l.interestBusiness,
      'CAREER' => context.l.interestCareer,
      'EDUCATION' => context.l.interestEducation,
      'FAMILY' => context.l.interestFamily,
      'NATURE' => context.l.interestNature,
      'FASHION' => context.l.interestFashion,
      'COMEDY' => context.l.interestComedy,
      'NEWS_POLITICS' => context.l.interestNewsPolitics,
      'RELIGION_CULTURE' => context.l.interestReligionCulture,
      'HEALTH_FITNESS' => context.l.interestHealthFitness,
      _ => _fallbackLabel(code),
    };

String profileObjectiveLabel(BuildContext context, String code) =>
    switch (code) {
      'TRAVEL' => context.l.objectiveTravel,
      'WORK' => context.l.objectiveWork,
      'STUDY_EXAMS' => context.l.objectiveStudyExams,
      'MOVING_ABROAD' => context.l.objectiveMovingAbroad,
      'FAMILY_FRIENDS' => context.l.objectiveFamilyFriends,
      'CULTURE_MEDIA' => context.l.objectiveCultureMedia,
      'CONFIDENCE_SPEAKING' => context.l.objectiveConfidenceSpeaking,
      'JUST_FOR_FUN' => context.l.objectiveJustForFun,
      _ => _fallbackLabel(code),
    };

String availabilitySlotLabel(BuildContext context, String slot) =>
    switch (slot) {
      'MORNING' => context.l.availabilityMorning,
      'AFTERNOON' => context.l.availabilityAfternoon,
      'EVENING' => context.l.availabilityEvening,
      'NIGHT' => context.l.availabilityNight,
      _ => _fallbackLabel(slot),
    };

String matchReasonText(BuildContext context, MatchReason reason) {
  final language = Localizations.localeOf(context).languageCode;
  final items = switch (reason.code) {
    'NATIVE_TARGET_MATCH' || 'TARGET_NATIVE_MATCH' => _joinLocalized(
      reason.values.map((code) => languageLabel(context, code)).toList(),
      language,
    ),
    'SHARED_INTERESTS' => _joinLocalized(
      reason.values
          .map((code) => profileInterestLabel(context, code).toLowerCase())
          .toList(),
      language,
    ),
    'SHARED_OBJECTIVES' => _joinLocalized(
      reason.values
          .map((code) => profileObjectiveLabel(context, code).toLowerCase())
          .toList(),
      language,
    ),
    _ => null,
  };

  return switch (reason.code) {
    'NATIVE_TARGET_MATCH' when items != null => context.l.matchReasonSpeaks(
      items,
    ),
    'TARGET_NATIVE_MATCH' when items != null => context.l.matchReasonLearning(
      items,
    ),
    'SIMILAR_LEVEL' => context.l.matchReasonSimilar,
    'SHARED_INTERESTS' when items != null => context.l.matchReasonInterests(
      items,
    ),
    'SHARED_OBJECTIVES' when items != null => context.l.matchReasonObjectives(
      items,
    ),
    'AVAILABILITY_OVERLAP' => _availabilityMatchReason(context, reason),
    _ => '',
  };
}

String _availabilityMatchReason(BuildContext context, MatchReason reason) {
  if (reason.values.isEmpty) return '';
  final hours = int.tryParse(reason.values.first);
  return hours == null ? '' : context.l.matchReasonAvailability(hours);
}

String _joinLocalized(List<String> values, String language) {
  if (values.isEmpty) return '';
  if (values.length == 1) return values.first;
  final separator = switch (language) {
    'ar' => ' و ',
    'fr' => ' et ',
    _ => ' and ',
  };
  return '${values.take(values.length - 1).join(', ')}$separator${values.last}';
}

String _fallbackLabel(String code) => code.toLowerCase().replaceAll('_', ' ');

String availabilityDayLabel(BuildContext context, int dayOfWeek) {
  final date = DateTime(2024, 1, dayOfWeek);
  final locale = Localizations.localeOf(context).toLanguageTag();
  return DateFormat.E(locale).format(date);
}

String describeAvailability(BuildContext context, ProfileDetails details) {
  final days = <int, List<String>>{};
  for (final entry in details.availability) {
    days.putIfAbsent(entry.dayOfWeek, () => []).add(entry.slot);
  }
  return days.entries
      .map((entry) {
        final slots = entry.value
            .map((slot) => availabilitySlotLabel(context, slot))
            .join(', ');
        return '${availabilityDayLabel(context, entry.key)}: $slots';
      })
      .join(' · ');
}
