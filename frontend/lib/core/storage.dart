import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'chart_history.dart';
import 'photo_chart.dart';

class MusicProject {
  const MusicProject({
    required this.id,
    required this.title,
    required this.description,
    required this.createdAt,
    required this.updatedAt,
    this.chart,
    this.photoSource,
  });
  final String id, title, description;
  final DateTime createdAt, updatedAt;
  final ChartHistory? chart;
  final PhotoSource? photoSource;
  factory MusicProject.fromJson(Map<String, dynamic> json) => MusicProject(
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
    chart: json['chart'] == null
        ? null
        : ChartHistory.fromJson(json['chart'] as Map<String, dynamic>),
    photoSource: json['photoSource'] == null
        ? null
        : PhotoSource.fromJson(json['photoSource'] as Map<String, dynamic>),
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    if (chart != null) 'chart': chart!.toJson(),
    if (photoSource != null) 'photoSource': photoSource!.toJson(),
  };
  MusicProject copyWith({
    String? title,
    String? description,
    ChartHistory? chart,
    PhotoSource? photoSource,
  }) => MusicProject(
    id: id,
    title: title ?? this.title,
    description: description ?? this.description,
    chart: chart ?? this.chart,
    photoSource: photoSource ?? this.photoSource,
    createdAt: createdAt,
    updatedAt: DateTime.now().toUtc(),
  );
}

class AppSettings {
  const AppSettings({
    this.theme = 'dark',
    this.a4 = 440,
    this.apiUrl = 'http://localhost:8000',
  });
  final String theme, apiUrl;
  final double a4;
  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final theme = json['theme'] as String;
    final a4 = (json['a4'] as num).toDouble();
    if (!['dark', 'light', 'system'].contains(theme) ||
        !a4.isFinite ||
        a4 < 400 ||
        a4 > 480) {
      throw const FormatException('Invalid settings');
    }
    return AppSettings(
      theme: theme,
      a4: a4,
      apiUrl: validateApiUrl(json['apiUrl'] as String),
    );
  }
  Map<String, dynamic> toJson() => {'theme': theme, 'a4': a4, 'apiUrl': apiUrl};
}

String validateApiUrl(String value) {
  final uri = Uri.tryParse(value.trim());
  if (uri == null ||
      !['http', 'https'].contains(uri.scheme) ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      (uri.path.isNotEmpty && uri.path != '/')) {
    throw const FormatException(
      'Use an HTTP(S) origin without credentials, query or path.',
    );
  }
  return '${uri.scheme}://${uri.authority}';
}

class LocalStore {
  LocalStore(this.preferences);
  final SharedPreferences preferences;
  static const projectsKey = 'musicmind.projects.v1';
  static const settingsKey = 'musicmind.settings.v1';
  List<MusicProject> readProjects() {
    final raw = preferences.getString(projectsKey);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => MusicProject.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  AppSettings readSettings() {
    final raw = preferences.getString(settingsKey);
    return raw == null
        ? const AppSettings()
        : AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> writeProjects(List<MusicProject> projects) async {
    final encoded = jsonEncode(projects.map((e) => e.toJson()).toList());
    if (utf8.encode(encoded).length > 2000000) {
      throw const FormatException(
        'Local project storage limit is 2 MB. Export backups before removing old projects.',
      );
    }
    if (!await preferences.setString(projectsKey, encoded)) {
      throw StateError('Could not save projects.');
    }
  }

  Future<void> writeSettings(AppSettings settings) async {
    if (!await preferences.setString(
      settingsKey,
      jsonEncode(settings.toJson()),
    )) {
      throw StateError('Could not save settings.');
    }
  }

  MusicProject create(
    String title,
    String description, {
    ChartHistory? chart,
    PhotoSource? photoSource,
  }) {
    final clean = title.trim();
    if (clean.isEmpty || clean.length > 120 || description.length > 4000) {
      throw const FormatException(
        'Title must be 1–120 characters; description at most 4000.',
      );
    }
    final now = DateTime.now().toUtc();
    return MusicProject(
      id: const Uuid().v4(),
      title: clean,
      description: description,
      createdAt: now,
      updatedAt: now,
      chart: chart,
      photoSource: photoSource,
    );
  }
}
