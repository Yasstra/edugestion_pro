import 'package:flutter/material.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../students/data/student.dart';
import '../../students/data/students_repository.dart';
import '../../workspace/data/workspace_repository.dart';
import '../data/assessments_repository.dart';
import '../data/bulletin_service.dart';
import '../data/grade_appreciation.dart';

class ClassStatisticsPage extends StatefulWidget {
  const ClassStatisticsPage({super.key});

  @override
  State<ClassStatisticsPage> createState() => _ClassStatisticsPageState();
}

class _ClassStatisticsPageState extends State<ClassStatisticsPage> {
  final _repository = const AssessmentsRepository();
  final _bulletinService = const BulletinService();
  final String _period = '';
  bool _busy = false;
  ClassStatistics? _stats;
  List<StudentAverage> _averages = [];
  List<Student> _students = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    if (!SupabaseConfig.isConfigured) return;
    setState(() => _busy = true);
    try {
      final stats = await _repository.fetchClassStatistics(period: _period);
      final students = await StudentsRepository().fetchStudents();
      final averages = await _repository.fetchAverages(period: _period);
      if (!mounted) return;
      setState(() {
        _stats = stats;
        _averages = averages;
        _students = students;
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _imprimerBulletin(StudentAverage average) async {
    final student = _students.firstWhere(
      (s) => s.id == average.studentId,
      orElse: () => Student(
        id: average.studentId,
        firstName: '',
        lastName: average.studentName,
        registration: '',
        gender: StudentGender.boy,
      ),
    );
    final workspace = await WorkspaceRepository().fetchActiveWorkspace();
    setState(() => _busy = true);
    try {
      final report = await _repository.fetchStudentReport(
        student: student,
        period: _period.isEmpty ? null : _period,
      );
      final rank = _stats?.studentRanks[average.studentId] ?? 0;
      final pdf = await _bulletinService.genererBulletin(
        student: student,
        lines: report.lines,
        average: report.average,
        rank: rank,
        rankedStudents: _stats?.rankedStudents ?? 0,
        classAverage: _stats?.classAverage ?? 0,
        nomEcole: workspace.schoolName,
        ville: workspace.schoolCity ?? '',
        directeur: workspace.schoolDirector ?? '',
        adresse: workspace.schoolAddress,
        tel: workspace.schoolPhone,
      );
      await _bulletinService.imprimer(
        document: pdf,
        title: 'Bulletin - ${average.studentName}',
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur bulletin : $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Statistiques de classe')),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          : _stats == null
              ? const Center(child: Text('Aucune donnée disponible.'))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text('Résultats de la classe',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    _statCard(
                      'Moyenne de la classe',
                      '${_stats!.classAverageFormatted} / 10',
                      Colors.blue,
                    ),
                    const SizedBox(height: 8),
                    _statCard(
                      'Meilleure moyenne',
                      '${_stats!.bestAverageFormatted} / 10',
                      Colors.green,
                    ),
                    const SizedBox(height: 8),
                    _statCard(
                      'Plus faible moyenne',
                      '${_stats!.lowestAverageFormatted} / 10',
                      Colors.red,
                    ),
                    const SizedBox(height: 24),
                    const Text('Élèves',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    ..._averages.asMap().entries.map((entry) {
                      final index = entry.key;
                      final avg = entry.value;
                      final rank = _stats!.studentRanks[avg.studentId] ?? index + 1;
                      final appreciation = gradeAppreciation(avg.average, 10);
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text('$rank. ${avg.studentName}'),
                          subtitle: Text(
                            'Moyenne : ${avg.average.toStringAsFixed(1)} / 10  •  $appreciation',
                          ),
                          trailing: FilledButton(
                            onPressed: () => _imprimerBulletin(avg),
                            child: const Text('Bulletin'),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
    );
  }

  Widget _statCard(String label, String value, Color color) {
    return Card(
      color: color.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 12)),
            Text(value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: color,
                )),
          ],
        ),
      ),
    );
  }
}
