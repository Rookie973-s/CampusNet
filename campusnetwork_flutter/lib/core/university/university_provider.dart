import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kUniCodeKey = 'cn_university';
const _kUniChosenKey = 'cn_university_chosen';

/// Global synchronous mirror of the active university code so Dio interceptors
/// and public API loaders can always attach the `X-University` header cleanly.
String currentSelectedUniversity = 'atbu';

@immutable
class UniversityConfig {
  const UniversityConfig({
    required this.code,
    required this.shortName,
    required this.name,
    required this.location,
    required this.badgeLabel,
    required this.tagline,
    required this.primary,
    required this.primaryDark,
    required this.accent,
    required this.accentLight,
    required this.gradientColors,
  });

  final String code;
  final String shortName;
  final String name;
  final String location;
  final String badgeLabel;
  final String tagline;
  final Color primary;
  final Color primaryDark;
  final Color accent;
  final Color accentLight;
  final List<Color> gradientColors;
}

const Map<String, UniversityConfig> kUniversities = {
  'atbu': UniversityConfig(
    code: 'atbu',
    shortName: 'ATBU',
    name: 'Abubakar Tafawa Balewa University',
    location: 'Bauchi, Bauchi State',
    badgeLabel: 'Bauchi · Federal University of Technology',
    tagline: 'Discover campus conversations, explore academic PDF resources, and stay connected with ATBU Bauchi.',
    primary: Color(0xFF0A1730),
    primaryDark: Color(0xFF000B18),
    accent: Color(0xFF1D9BF0),
    accentLight: Color(0xFF60A5FA),
    gradientColors: [Color(0xFF000B18), Color(0xFF0A1730), Color(0xFF2563EB)],
  ),
  'fuhsa': UniversityConfig(
    code: 'fuhsa',
    shortName: 'FUHSA',
    name: 'Federal University of Health Sciences, Azare',
    location: 'Azare, Bauchi State',
    badgeLabel: 'Azare · Health Sciences Excellence',
    tagline: 'Discover campus conversations, share medical & health sciences resources, and stay connected with FUHSA Azare.',
    primary: Color(0xFF3E3239),
    primaryDark: Color(0xFF281F24),
    accent: Color(0xFF6B5560),
    accentLight: Color(0xFFE8D2C4),
    gradientColors: [Color(0xFF3E3239), Color(0xFF6B5560), Color(0xFF9E8189)],
  ),
  'sazu': UniversityConfig(
    code: 'sazu',
    shortName: 'SAZU',
    name: "Sa'adu Zungur University",
    location: 'Gadau, Bauchi State',
    badgeLabel: 'Gadau · Bauchi State University',
    tagline: "Discover campus conversations, explore academic PDF resources, and stay connected with Sa'adu Zungur University.",
    primary: Color(0xFF051F20),
    primaryDark: Color(0xFF051F20),
    accent: Color(0xFF235347),
    accentLight: Color(0xFF8EB69B),
    gradientColors: [Color(0xFF051F20), Color(0xFF0B2B26), Color(0xFF163832), Color(0xFF235347)],
  ),
};

List<UniversityConfig> get kUniversityList => [
      kUniversities['atbu']!,
      kUniversities['fuhsa']!,
      kUniversities['sazu']!,
    ];

String normalizeUniversityCode(String? raw) {
  final clean = (raw ?? '').trim().toLowerCase();
  return kUniversities.containsKey(clean) ? clean : 'atbu';
}

UniversityConfig universityByCode(String? raw) =>
    kUniversities[normalizeUniversityCode(raw)] ?? kUniversities['atbu']!;

/// ATBU runs 100L–500L; FUHSA and SAZU currently run 100L–400L only.
List<String> levelsForUniversity(String? raw) {
  final code = normalizeUniversityCode(raw);
  if (code == 'fuhsa' || code == 'sazu') {
    return const ['100', '200', '300', '400'];
  }
  return const ['100', '200', '300', '400', '500'];
}

@immutable
class UniversityState {
  const UniversityState({
    this.code = 'atbu',
    this.chosen = false,
  });

  final String code;
  final bool chosen;

  UniversityConfig get config => universityByCode(code);

  UniversityState copyWith({String? code, bool? chosen}) => UniversityState(
        code: code ?? this.code,
        chosen: chosen ?? this.chosen,
      );
}

class UniversityNotifier extends StateNotifier<UniversityState> {
  UniversityNotifier(super.initial) {
    currentSelectedUniversity = state.code;
  }

  Future<void> select(String rawCode, {bool markChosen = true}) async {
    final clean = normalizeUniversityCode(rawCode);
    currentSelectedUniversity = clean;
    state = UniversityState(
      code: clean,
      chosen: markChosen ? true : state.chosen,
    );
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kUniCodeKey, clean);
      if (markChosen) {
        await prefs.setBool(_kUniChosenKey, true);
      }
    } catch (_) {}
  }
}

Future<UniversityState> loadSavedUniversityState() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_kUniCodeKey);
    final chosen = prefs.getBool(_kUniChosenKey) ?? false;
    final clean = normalizeUniversityCode(saved);
    currentSelectedUniversity = clean;
    return UniversityState(code: clean, chosen: chosen && saved != null && kUniversities.containsKey(saved));
  } catch (_) {
    currentSelectedUniversity = 'atbu';
    return const UniversityState(code: 'atbu', chosen: false);
  }
}

final initialUniversityProvider = Provider<UniversityState>(
  (_) => const UniversityState(code: 'atbu', chosen: false),
);

final universityProvider = StateNotifierProvider<UniversityNotifier, UniversityState>(
  (ref) => UniversityNotifier(ref.watch(initialUniversityProvider)),
);

final activeUniversityProvider = Provider<UniversityConfig>(
  (ref) => ref.watch(universityProvider).config,
);
