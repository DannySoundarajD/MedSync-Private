import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/health_provider.dart';
import '../providers/auth_provider.dart' as local_auth;
import '../theme/app_theme.dart';

import 'doctor_list_screen.dart';
import 'triage_chat_screen.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _symptomsController = TextEditingController();
  final _historyController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      final auth = Provider.of<local_auth.AuthProvider>(context, listen: false);
      final health = Provider.of<HealthProvider>(context, listen: false);
      
      if (auth.currentUser != null) {
        _nameController.text = auth.currentUser!.name;
      }
      
      if (health.currentPatient != null) {
        final p = health.currentPatient!;
        _nameController.text = p.name;
        _ageController.text = p.age.toString();
        _historyController.text = p.history;
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _symptomsController.dispose();
    _historyController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      final auth = Provider.of<local_auth.AuthProvider>(context, listen: false);
      final health = Provider.of<HealthProvider>(context, listen: false);
      final user = auth.currentUser;
      
      String name = _nameController.text.isEmpty ? (user?.name ?? '') : _nameController.text;
      int age = 0;
      if (_ageController.text.isNotEmpty) {
        age = int.tryParse(_ageController.text) ?? 0;
      } else if (user?.dob != null) {
        // Simple age calculation placeholder or just use DOB string
        age = 0; // For now default to 0 if DOB is complex, or parse if simple
      }
      
      String history = _historyController.text.isEmpty ? (user?.conditions?.join(', ') ?? '') : _historyController.text;

      await health.registerPatient(
        name: name,
        age: age,
        symptoms: _symptomsController.text,
        history: history,
      );

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => TriageChatScreen(
              initialSymptoms: _symptomsController.text,
              age: age,
              history: history,
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.backgroundColor,
              AppTheme.backgroundColor.withBlue(60),
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Image.asset('assets/logo.png', height: 60, fit: BoxFit.contain),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            'Welcome to\nMedSync',
                            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: -1,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Register from home and avoid the queue.',
                      style: TextStyle(color: Colors.white.withAlpha((255 * 0.6).toInt()), fontSize: 16),
                    ),
                    const SizedBox(height: 40),
                    Consumer2<local_auth.AuthProvider, HealthProvider>(
                      builder: (context, auth, health, child) {
                        final user = auth.currentUser;
                        final hasName = user?.name != null && user!.name.isNotEmpty;
                        final hasAge = user?.dob != null && user!.dob!.isNotEmpty;
                        final hasHistory = user?.conditions != null && user!.conditions!.isNotEmpty && !user.conditions!.contains('None');
                        
                        return Column(
                          children: [
                            if (!hasName) ...[
                              _buildTextField(
                                controller: _nameController,
                                label: 'Full Name',
                                hint: 'Enter your name',
                                icon: Icons.person_outline,
                              ),
                              const SizedBox(height: 20),
                            ],
                            if (!hasAge) ...[
                              _buildTextField(
                                controller: _ageController,
                                label: 'Age / DOB',
                                hint: 'Your age or DOB',
                                icon: Icons.cake_outlined,
                                keyboardType: TextInputType.number,
                              ),
                              const SizedBox(height: 20),
                            ],
                            _buildTextField(
                              controller: _symptomsController,
                              label: 'Current Symptoms',
                              hint: 'Fever, Cough, Chest Pain...',
                              icon: Icons.medical_services_outlined,
                              maxLines: 3,
                            ),
                            if (!hasHistory) ...[
                              const SizedBox(height: 20),
                              _buildTextField(
                                controller: _historyController,
                                label: 'Medical History (Optional)',
                                hint: 'Diabetes, Hypertension, etc.',
                                icon: Icons.history,
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 40),
                    Consumer<HealthProvider>(
                      builder: (context, provider, child) {
                        return SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: provider.isLoading ? null : _submit,
                            child: provider.isLoading
                                ? const CircularProgressIndicator(color: Colors.white)
                                : const Text('ANALYZE SYMPTOMS', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        );
                      }
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.indigoAccent),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          validator: (value) => (value == null || value.isEmpty) ? 'Please enter this field' : null,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: Colors.white.withValues(alpha: 0.5)),
          ),
        ),
      ],
    );
  }
}
