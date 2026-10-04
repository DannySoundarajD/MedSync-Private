import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart' as local_auth;
import '../models/user_model.dart';
import '../theme/app_theme.dart';
import 'main_shell.dart';
import 'login_screen.dart';
import '../utils/constants.dart';
import '../services/auth_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geoflutterfire_plus/geoflutterfire_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  DateTime? _selectedDob;
  String _selectedGender = 'Male';
  String? _selectedState;
  String? _selectedCity;
  final _pincodeController = TextEditingController();
  final _hospitalCityController = TextEditingController();
  final _hospitalStateController = TextEditingController();

  static const Map<String, List<String>> _indiaCities = {
    'Andhra Pradesh': ['Visakhapatnam','Vijayawada','Guntur','Nellore','Kurnool','Rajamahendravaram','Kakinada','Tirupati','Eluru','Kadapa','Anantapur','Vizianagaram','Ongole','Hindupur','Chittoor','Tenali','Bhimavaram','Nandyal','Adoni','Proddatur','Machilipatnam','Srikakulam'],
    'Arunachal Pradesh': ['Itanagar','Naharlagun','Pasighat','Bomdila','Ziro','Along','Roing','Tezu','Daporijo','Khonsa','Changlang','Aalo','Namsai'],
    'Assam': ['Guwahati','Silchar','Dibrugarh','Jorhat','Nagaon','Tinsukia','Tezpur','Bongaigaon','Dhubri','Diphu','Goalpara','Barpeta','Lakhimpur','Haflong','Sibsagar','Golaghat','Karimganj','Hailakandi','Kokrajhar'],
    'Bihar': ['Patna','Gaya','Bhagalpur','Muzaffarpur','Darbhanga','Arrah','Begusarai','Katihar','Munger','Chhapra','Saharsa','Sitamarhi','Hajipur','Bihar Sharif','Purnia','Samastipur','Motihari','Siwan','Buxar','Madhubani','Aurangabad','Nawada','Kishanganj'],
    'Chhattisgarh': ['Raipur','Bhilai','Bilaspur','Korba','Durg','Rajnandgaon','Jagdalpur','Raigarh','Ambikapur','Dhamtari','Kawardha','Mahasamund','Kanker','Janjgir','Bemetara'],
    'Goa': ['Panaji','Margao','Vasco da Gama','Mapusa','Ponda','Bicholim','Curchorem','Sanquelim','Valpoi','Canacona','Pernem','Quepem'],
    'Gujarat': ['Ahmedabad','Surat','Vadodara','Rajkot','Bhavnagar','Jamnagar','Junagadh','Gandhinagar','Anand','Nadiad','Mehsana','Morbi','Surendranagar','Bharuch','Vapi','Navsari','Veraval','Porbandar','Godhra','Palanpur','Amreli','Dahod','Kutch (Bhuj)','Patan'],
    'Haryana': ['Faridabad','Gurugram','Panipat','Ambala','Yamunanagar','Rohtak','Hisar','Karnal','Sonipat','Panchkula','Bhiwani','Sirsa','Rewari','Jhajjar','Fatehabad','Jind','Kaithal','Kurukshetra','Palwal','Mahendragarh'],
    'Himachal Pradesh': ['Shimla','Solan','Dharamshala','Mandi','Hamirpur','Kullu','Bilaspur','Chamba','Una','Paonta Sahib','Nahan','Sundernagar','Kangra','Nurpur','Baddi'],
    'Jharkhand': ['Ranchi','Jamshedpur','Dhanbad','Bokaro','Hazaribagh','Deoghar','Giridih','Dumka','Phusro','Adityapur','Medininagar','Ramgarh','Chaibasa','Simdega','Pakur','Gumla'],
    'Karnataka': ['Bengaluru','Mysuru','Mangaluru','Hubli','Dharwad','Belagavi','Kalaburagi','Davangere','Ballari','Udupi','Shivamogga','Tumakuru','Raichur','Bidar','Vijayapura','Hassan','Mandya','Chikkamagaluru','Chitradurga','Gadag','Bagalkot','Koppal','Haveri'],
    'Kerala': ['Thiruvananthapuram','Kochi','Kozhikode','Kollam','Thrissur','Alappuzha','Palakkad','Malappuram','Kannur','Kasaragod','Kottayam','Pathanamthitta','Ernakulam','Punalur','Vatakara','Tirur','Perinthalmanna','Thalassery','Manjeri'],
    'Madhya Pradesh': ['Bhopal','Indore','Gwalior','Jabalpur','Ujjain','Sagar','Dewas','Satna','Ratlam','Rewa','Singrauli','Burhanpur','Khandwa','Bhind','Chhindwara','Guna','Shivpuri','Vidisha','Chhatarpur','Damoh','Mandsaur','Khargone','Neemuch','Hoshangabad'],
    'Maharashtra': ['Mumbai','Pune','Nagpur','Nashik','Aurangabad','Solapur','Amravati','Kolhapur','Thane','Navi Mumbai','Pimpri-Chinchwad','Nanded','Sangli','Malegaon','Jalgaon','Akola','Latur','Dhule','Ahmednagar','Chandrapur','Parbhani','Jalna','Bhiwandi','Ratnagiri','Satara','Wardha'],
    'Manipur': ['Imphal','Thoubal','Kakching','Churachandpur','Bishnupur','Ukhrul','Senapati','Tamenglong','Chandel','Jiribam'],
    'Meghalaya': ['Shillong','Tura','Jowai','Nongstoin','Williamnagar','Resubelpara','Ampati','Baghmara','Nongpoh'],
    'Mizoram': ['Aizawl','Lunglei','Serchhip','Champhai','Kolasib','Lawngtlai','Mamit','Saitual'],
    'Nagaland': ['Kohima','Dimapur','Mokokchung','Tuensang','Wokha','Zunheboto','Mon','Phek','Kiphire','Peren'],
    'Odisha': ['Bhubaneswar','Cuttack','Brahmapur','Sambalpur','Rourkela','Puri','Balasore','Baripada','Bhadrak','Balangir','Jeypore','Bargarh','Paradip','Kendrapara','Jharsuguda','Sundargarh','Phulbani','Koraput','Rayagada'],
    'Punjab': ['Ludhiana','Amritsar','Jalandhar','Patiala','Bathinda','Hoshiarpur','Mohali','Gurdaspur','Sangrur','Kapurthala','Faridkot','Barnala','Moga','Muktsar','Ropar','Mansa','Pathankot','Firozpur','Tarn Taran'],
    'Rajasthan': ['Jaipur','Jodhpur','Kota','Bikaner','Ajmer','Udaipur','Bhilwara','Alwar','Bharatpur','Sikar','Sri Ganganagar','Pali','Barmer','Nagaur','Chittorgarh','Tonk','Bundi','Jhunjhunu','Hanumangarh','Dungarpur','Sirohi','Jalore','Rajsamand'],
    'Sikkim': ['Gangtok','Namchi','Mangan','Gyalshing','Jorethang','Rangpo','Singtam'],
    'Tamil Nadu': ['Chennai','Coimbatore','Madurai','Tiruchirappalli','Salem','Tirunelveli','Vellore','Erode','Tiruppur','Thanjavur','Thoothukudi','Dindigul','Cuddalore','Kanchipuram','Villupuram','Pudukkottai','Karur','Namakkal','Nagapattinam','Ramanathapuram','Virudhunagar','Krishnagiri','Dharmapuri'],
    'Telangana': ['Hyderabad','Warangal','Nizamabad','Karimnagar','Khammam','Ramagundam','Mahbubnagar','Nalgonda','Adilabad','Suryapet','Siddipet','Miryalaguda','Jagtial','Mancherial','Nirmal','Kothagudem','Bhongir','Sangareddy','Vikarabad'],
    'Tripura': ['Agartala','Dharmanagar','Udaipur','Kailasahar','Belonia','Ambassa','Khowai','Sabroom','Sonamura'],
    'Uttar Pradesh': ['Lucknow','Kanpur','Ghaziabad','Agra','Varanasi','Meerut','Prayagraj','Bareilly','Noida','Aligarh','Moradabad','Saharanpur','Gorakhpur','Faizabad','Jhansi','Mathura','Hapur','Rampur','Shahjahanpur','Muzaffarnagar','Firozabad','Etawah','Budaun','Sitapur','Hardoi','Lakhimpur Kheri','Unnao','Rae Bareli','Sultanpur','Azamgarh','Jaunpur','Ballia'],
    'Uttarakhand': ['Dehradun','Haridwar','Roorkee','Haldwani','Rudrapur','Kashipur','Rishikesh','Nainital','Mussoorie','Almora','Pithoragarh','Bageshwar','Chamoli','Uttarkashi','Tehri','Pauri'],
    'West Bengal': ['Kolkata','Asansol','Siliguri','Durgapur','Bardhaman','Malda','Barasat','Habra','Krishnanagar','Haldia','Kalyani','Raiganj','Balurghat','Kharagpur','Midnapore','Bankura','Purulia','Cooch Behar','Jalpaiguri','Darjeeling','Murshidabad','Barrackpore'],
    'Delhi': ['New Delhi','Dwarka','Rohini','Janakpuri','Pitampura','Saket','Lajpat Nagar','Karol Bagh','Connaught Place','Chandni Chowk','Shahdara','Preet Vihar','Mayur Vihar','Vasant Kunj','South Extension','Greater Kailash','Dilshad Garden','Uttam Nagar','Najafgarh','Narela'],
    'Chandigarh': ['Chandigarh','Manimajra','Panchkula','Mohali'],
    'Jammu & Kashmir': ['Srinagar','Jammu','Anantnag','Baramulla','Sopore','Pulwama','Budgam','Bandipora','Ganderbal','Kulgam','Shopian','Rajouri','Poonch','Udhampur','Reasi','Kishtwar','Ramban','Kathua','Doda','Samba'],
    'Ladakh': ['Leh','Kargil','Diskit','Padum'],
    'Puducherry': ['Puducherry','Karaikal','Mahe','Yanam','Ozhukarai'],
    'Andaman & Nicobar': ['Port Blair','Diglipur','Car Nicobar','Mayabunder'],
    'Dadra & Nagar Haveli': ['Silvassa','Amli','Khanvel'],
    'Daman & Diu': ['Daman','Diu','Nani Daman'],
    'Lakshadweep': ['Kavaratti','Agatti','Minicoy','Andrott'],
  };

  static List<String> get _indiaStates => _indiaCities.keys.toList()..sort();

  final List<String> _selectedConditions = [];
  final _emergencyNameController = TextEditingController();
  final _emergencyRelationController = TextEditingController();
  final _emergencyPhoneController = TextEditingController();
  final _degreeController = TextEditingController();
  final _specializationController = TextEditingController();
  String? _selectedSpecialization;
  final _experienceController = TextEditingController();
  final _licenseNoController = TextEditingController();
  final _hospitalsController = TextEditingController();
  final List<String> _selectedConsultationTypes = [];
  final _regNoController = TextEditingController();
  String _selectedHospitalType = 'Private';
  final _fullAddressController = TextEditingController();
  final _websiteController = TextEditingController();
  final _adminNameController = TextEditingController();
  final _adminDesignationController = TextEditingController();
  final _adminPhoneController = TextEditingController();
  final List<String> _selectedFacilities = [];
  final _bedsController = TextEditingController();
  final _doctorsCountController = TextEditingController();
  UserRole _selectedRole = UserRole.patient;
  bool _obscurePassword = true;
  bool _privacyAccepted = false;
  bool _dataAccessAllowed = false;
  List<MedSyncUser> _availableDoctors = [];
  final List<String> _selectedDoctorIds = [];
  bool _isFetchingDoctors = false;

  Color get _primaryColor => switch (_selectedRole) {
    UserRole.patient => const Color(0xFF5B3FA0),
    UserRole.doctor => const Color(0xFF1565C0),
    UserRole.hospital => const Color(0xFF00897B),
  };
  Color get _bgColor => switch (_selectedRole) {
    UserRole.patient => const Color(0xFFF3F0FA),
    UserRole.doctor => const Color(0xFFF0F6FF),
    UserRole.hospital => const Color(0xFFF5F9F8),
  };
  Color get _textPrimary => switch (_selectedRole) {
    UserRole.patient => const Color(0xFF1E1640),
    UserRole.doctor => const Color(0xFF0D2137),
    UserRole.hospital => const Color(0xFF1A2E2A),
  };
  Color get _textSecondary => switch (_selectedRole) {
    UserRole.patient => const Color(0xFF4A3D6E),
    UserRole.doctor => const Color(0xFF1565C0),
    UserRole.hospital => const Color(0xFF5F7B74),
  };
  List<Color> get _bgGradient => switch (_selectedRole) {
    UserRole.patient => [const Color(0xFFEDE8F7), const Color(0xFFF3F0FA)],
    UserRole.doctor => [const Color(0xFFE8F1FF), const Color(0xFFF0F6FF)],
    UserRole.hospital => [const Color(0xFFF0F4F3), const Color(0xFFF5F9F8)],
  };

  @override
  void initState() { super.initState(); _fetchDoctors(); }

  Future<void> _fetchDoctors() async {
    setState(() => _isFetchingDoctors = true);
    final doctors = await AuthService().getAllDoctors();
    if (mounted) setState(() { _availableDoctors = doctors; _isFetchingDoctors = false; });
  }

  @override
  void dispose() {
    for (final c in [_nameController,_phoneController,_emailController,_passwordController,_pincodeController,_hospitalCityController,_hospitalStateController,_emergencyNameController,_emergencyRelationController,_emergencyPhoneController,_degreeController,_specializationController,_experienceController,_licenseNoController,_hospitalsController,_regNoController,_fullAddressController,_websiteController,_adminNameController,_adminDesignationController,_adminPhoneController,_bedsController,_doctorsCountController]) { c.dispose(); }
    super.dispose();
  }

  String? _validatePhone(String? v) {
    final p = v?.trim() ?? '';
    if (p.isEmpty) return 'Mobile number is required';
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(p)) return 'Enter a valid 10-digit Indian mobile number';
    return null;
  }
  String? _validatePincode(String? v) {
    final p = v?.trim() ?? '';
    if (p.isEmpty) return 'Pincode is required';
    if (!RegExp(r'^[1-9][0-9]{5}$').hasMatch(p)) return 'Enter a valid 6-digit pincode';
    return null;
  }
  String? _validateEmergencyPhone(String? v) {
    final p = v?.trim() ?? '';
    if (p.isEmpty) return 'Emergency phone is required';
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(p)) return 'Enter a valid 10-digit mobile number';
    return null;
  }
  String? _validateEmergencyName(String? v) {
    final n = v?.trim() ?? '';
    if (n.isEmpty) return 'Contact name is required';
    if (n.length < 2) return 'Name must be at least 2 characters';
    if (!RegExp(r"^[a-zA-Z\s.'-]+$").hasMatch(n)) return 'Name can only contain letters and spaces';
    return null;
  }
  String? _validateDegree(String? v) {
    final d = v?.trim() ?? '';
    if (d.isEmpty) return 'Medical degree is required';
    if (d.length < 2) return 'Enter a valid degree (e.g. MBBS, MD)';
    return null;
  }
  String? _validateExperience(String? v) {
    final val = v?.trim() ?? '';
    if (val.isEmpty) return 'Years of experience is required';
    final y = int.tryParse(val);
    if (y == null) return 'Enter a valid number';
    if (y < 0 || y > 60) return 'Experience must be between 0 and 60 years';
    return null;
  }
  String? _validateLicense(String? v) {
    final val = v?.trim() ?? '';
    if (val.isEmpty) return 'Registration number is required';
    if (val.length < 5) return 'Min 5 characters required';
    if (!RegExp(r'^[a-zA-Z0-9/\-]+$').hasMatch(val)) return 'Should be alphanumeric';
    return null;
  }
  String? _validateHospitalReg(String? v) {
    final val = v?.trim() ?? '';
    if (val.isEmpty) return 'Registration number is required';
    if (val.length < 5) return 'Min 5 characters required';
    return null;
  }
  String? _validateFullAddress(String? v) {
    final val = v?.trim() ?? '';
    if (val.isEmpty) return 'Full address is required';
    if (val.length < 10) return 'Please enter a complete address (min 10 chars)';
    return null;
  }
  String? _validateAdminName(String? v) {
    final val = v?.trim() ?? '';
    if (val.isEmpty) return 'Admin name is required';
    if (val.length < 2) return 'Name must be at least 2 characters';
    if (!RegExp(r"^[a-zA-Z\s.'-]+$").hasMatch(val)) return 'Name can only contain letters and spaces';
    return null;
  }
  String? _validateBedsCount(String? v) {
    final val = v?.trim() ?? '';
    if (val.isEmpty) return 'Beds count is required';
    final n = int.tryParse(val);
    if (n == null || n < 1) return 'Enter a valid number (min 1)';
    if (n > 10000) return 'Value seems too high';
    return null;
  }
  String? _validateDoctorsCount(String? v) {
    final val = v?.trim() ?? '';
    if (val.isEmpty) return 'Doctors count is required';
    final n = int.tryParse(val);
    if (n == null || n < 1) return 'Enter a valid number (min 1)';
    if (n > 1000) return 'Value seems too high';
    return null;
  }
  String? _validateWebsite(String? v) {
    final val = v?.trim() ?? '';
    if (val.isEmpty) return null;
    if (!RegExp(r'^https?://[^\s/$.?#].[^\s]*$').hasMatch(val)) {
      return 'Enter a valid URL (http:// or https://)';
    }
    return null;
  }

  Future<void> _signUp() async {
    if (!_privacyAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please accept the Privacy Policy')));
      return;
    }
    if (_formKey.currentState!.validate()) {
      if (_selectedRole == UserRole.patient) {
        final email = _emailController.text.trim().toLowerCase();
        if (!email.endsWith('@gmail.com') || email.length <= '@gmail.com'.length ||
            !RegExp(r'^[a-zA-Z0-9._%+-]+@gmail\.com$').hasMatch(email)) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Patient registration requires a valid @gmail.com address'),
            backgroundColor: Colors.redAccent,
          ));
          return;
        }
      }
      final authProvider = Provider.of<local_auth.AuthProvider>(context, listen: false);
      MedSyncUser? extraData;
      
      Map<String, dynamic>? locationData;
      if (_selectedRole == UserRole.doctor || _selectedRole == UserRole.hospital) {
        try {
          bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
          if (!serviceEnabled) throw Exception('Location services are disabled.');

          LocationPermission permission = await Geolocator.checkPermission();
          if (permission == LocationPermission.denied) {
            permission = await Geolocator.requestPermission();
            if (permission == LocationPermission.denied) {
              throw Exception('Location permissions are denied');
            }
          }
          if (permission == LocationPermission.deniedForever) {
            throw Exception('Location permissions are permanently denied, we cannot request permissions.');
          }

          Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
          final geoFirePoint = GeoFirePoint(GeoPoint(position.latitude, position.longitude));
          locationData = geoFirePoint.data;
        } catch (e) {
          if (mounted) {
             ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not get location: $e. You can update it later in your dashboard.')));
          }
        }
      }

      if (_selectedRole == UserRole.patient) {
        extraData = MedSyncUser(uid: '', email: '', name: '', role: UserRole.patient,
          phone: _phoneController.text.trim(),
          dob: _selectedDob != null ? '${_selectedDob!.day.toString().padLeft(2,'0')}/${_selectedDob!.month.toString().padLeft(2,'0')}/${_selectedDob!.year}' : '',
          gender: _selectedGender, conditions: _selectedConditions,
          address: {'city': _selectedCity ?? '', 'state': _selectedState ?? '', 'pincode': _pincodeController.text.trim()},
          emergencyContact: {'name': _emergencyNameController.text.trim(), 'relation': _emergencyRelationController.text.trim(), 'phone': _emergencyPhoneController.text.trim()},
          whatsappEnabled: false,
        );
      } else if (_selectedRole == UserRole.doctor) {
        extraData = MedSyncUser(uid: '', email: '', name: '', role: UserRole.doctor,
          phone: _phoneController.text.trim(), degree: _degreeController.text.trim(),
          specialization: _specializationController.text.trim(), experience: _experienceController.text.trim(),
          licenseNo: _licenseNoController.text.trim(),
          affiliatedHospitals: _hospitalsController.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
          consultationTypes: _selectedConsultationTypes,
          location: locationData,
        );
      } else if (_selectedRole == UserRole.hospital) {
        extraData = MedSyncUser(uid: '', email: '', name: '', role: UserRole.hospital,
          phone: _phoneController.text.trim(), regNo: _regNoController.text.trim(),
          hospitalType: _selectedHospitalType,
          address: {'full': _fullAddressController.text.trim(), 'city': _hospitalCityController.text.trim(), 'state': _hospitalStateController.text.trim(), 'pincode': _pincodeController.text.trim()},
          website: _websiteController.text.trim(),
          adminInfo: {'name': _adminNameController.text.trim(), 'designation': _adminDesignationController.text.trim(), 'phone': _adminPhoneController.text.trim()},
          facilities: _selectedFacilities, capacity: {'beds': _bedsController.text.trim()},
          relatedDoctorIds: _selectedDoctorIds,
          location: locationData,
        );
      }
      final success = await authProvider.signUp(
        email: _emailController.text.trim(), password: _passwordController.text.trim(),
        name: _nameController.text.trim(), role: _selectedRole, userData: extraData,
      );
      if (success && mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainShell()));
    }
  }

  void _goToLogin() => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: _bgGradient)),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 24),
                      Center(child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: _primaryColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                        child: Image.asset('assets/logo.png', height: 50, fit: BoxFit.contain),
                      )),
                      const SizedBox(height: 24),
                      Text('Create Account', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: _textPrimary, letterSpacing: -0.5)),
                      Text('Join MedSync - Your health, prioritized.', style: TextStyle(color: _textSecondary, fontSize: 15, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 32),
                      Text('I am a...', style: TextStyle(color: _textPrimary.withValues(alpha: 0.7), fontWeight: FontWeight.w700, fontSize: 16)),
                      const SizedBox(height: 12),
                      Row(children: [
                        _roleCard(UserRole.patient, Icons.person_outline, 'Patient'),
                        const SizedBox(width: 8),
                        _roleCard(UserRole.doctor, Icons.medical_services_outlined, 'Doctor'),
                        const SizedBox(width: 8),
                        _roleCard(UserRole.hospital, Icons.local_hospital_outlined, 'Hospital'),
                      ]),
                      const SizedBox(height: 24),
                      // Full Name
                      TextFormField(
                        controller: _nameController,
                        keyboardType: TextInputType.name,
                        textCapitalization: TextCapitalization.words,
                        style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Full name is required';
                          if (v.trim().length < 3) return 'Name must be at least 3 characters';
                          if (!RegExp(r"^[a-zA-Z\s.'-]+$").hasMatch(v.trim())) return 'Name can only contain letters and spaces';
                          return null;
                        },
                        decoration: _inputDecoration('Full Name', icon: Icons.badge_outlined),
                      ),
                      const SizedBox(height: 16),
                      // Mobile
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                        style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500),
                        validator: _validatePhone,
                        decoration: _inputDecoration('Mobile Number (10 digits)', icon: Icons.phone_android_outlined),
                      ),
                      const SizedBox(height: 16),
                      // Email
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        enableSuggestions: false,
                        style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500),
                        validator: (v) {
                          final email = v?.trim() ?? '';
                          if (email.isEmpty) return 'Email address is required';
                          if (_selectedRole == UserRole.patient) {
                            if (!email.toLowerCase().endsWith('@gmail.com')) return 'Patient email must end with @gmail.com';
                            final u = email.substring(0, email.length - '@gmail.com'.length);
                            if (u.isEmpty || !RegExp(r'^[a-zA-Z0-9._%+-]+$').hasMatch(u)) return 'Please enter a valid Gmail address';
                          } else {
                            if (!RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$').hasMatch(email)) return 'Please enter a valid email address';
                          }
                          return null;
                        },
                        decoration: _inputDecoration(_selectedRole == UserRole.patient ? 'Email Address (e.g. name@gmail.com)' : 'Email Address', icon: Icons.mail_outline),
                      ),
                      const SizedBox(height: 16),
                      // Password
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        style: TextStyle(color: _textPrimary),
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Password is required';
                          if (v.length < 8) return 'Password must be at least 8 characters';
                          if (!RegExp(r'[a-zA-Z]').hasMatch(v)) return 'Password must contain at least one letter';
                          if (!RegExp(r'[0-9]').hasMatch(v)) return 'Password must contain at least one number';
                          return null;
                        },
                        decoration: InputDecoration(
                          filled: true, fillColor: Colors.white,
                          hintText: 'Password (8+ chars, letters + numbers)',
                          hintStyle: TextStyle(color: _textPrimary.withValues(alpha: 0.4), fontSize: 13),
                          prefixIcon: Icon(Icons.lock_outline, color: _primaryColor.withValues(alpha: 0.5)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: _primaryColor.withValues(alpha: 0.1), width: 1.5)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: _primaryColor, width: 1.5)),
                          errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.redAccent, width: 1.5)),
                          focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.redAccent, width: 1.5)),
                          suffixIcon: IconButton(
                            icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: _primaryColor.withValues(alpha: 0.4)),
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      if (_selectedRole == UserRole.patient) _buildPatientForm(),
                      if (_selectedRole == UserRole.doctor) _buildDoctorForm(),
                      if (_selectedRole == UserRole.hospital) _buildHospitalForm(),
                      const SizedBox(height: 24),
                      _buildPrivacySection(),
                      const SizedBox(height: 32),
                      Consumer<local_auth.AuthProvider>(
                        builder: (context, auth, child) {
                          final isEmailTaken = auth.errorMessage == 'This email is already registered.';
                          return Column(children: [
                            if (auth.errorMessage != null) ...[
                              Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4))),
                                child: Row(children: [
                                  const Icon(Icons.error_outline, color: Colors.redAccent, size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(auth.errorMessage!, style: const TextStyle(color: Colors.redAccent))),
                                ]),
                              ),
                              if (isEmailTaken) TextButton.icon(
                                onPressed: _goToLogin,
                                icon: const Icon(Icons.login_rounded, size: 16, color: AppTheme.primaryColor),
                                label: const Text('Sign in with this account instead', style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
                              ),
                              const SizedBox(height: 12),
                            ],
                            SizedBox(width: double.infinity, height: 56,
                              child: ElevatedButton(
                                onPressed: auth.isLoading ? null : _signUp,
                                style: ElevatedButton.styleFrom(backgroundColor: _primaryColor, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), elevation: 4, shadowColor: _primaryColor.withValues(alpha: 0.4)),
                                child: auth.isLoading
                                    ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                    : const Text('CREATE ACCOUNT', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2, fontSize: 16)),
                              ),
                            ),
                          ]);
                        },
                      ),
                      const SizedBox(height: 24),
                      Center(child: TextButton(
                        onPressed: _goToLogin,
                        child: Text.rich(TextSpan(children: [
                          TextSpan(text: 'Already have an account? ', style: TextStyle(color: _textSecondary)),
                          TextSpan(text: 'Sign In', style: TextStyle(color: _primaryColor, fontWeight: FontWeight.w800)),
                        ])),
                      )),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPatientForm() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Patient Details', style: TextStyle(color: _textPrimary, fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: FormField<DateTime>(
          validator: (_) => _selectedDob == null ? 'Date of birth is required' : null,
          builder: (field) => GestureDetector(
            onTap: () async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: context,
                initialDate: _selectedDob ?? DateTime(now.year - 25, now.month, now.day),
                firstDate: DateTime(1900),
                lastDate: DateTime(now.year - 1, now.month, now.day),
                helpText: 'Select Date of Birth',
                builder: (ctx, child) => Theme(data: Theme.of(ctx).copyWith(colorScheme: ColorScheme.light(primary: _primaryColor, onPrimary: Colors.white, onSurface: _textPrimary)), child: child!),
              );
              if (picked != null) { setState(() => _selectedDob = picked); field.didChange(picked); }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: field.hasError ? Colors.redAccent : _primaryColor.withValues(alpha: 0.15), width: 1.5)),
              child: Row(children: [
                Icon(Icons.calendar_month_rounded, color: _primaryColor.withValues(alpha: 0.5), size: 20),
                const SizedBox(width: 10),
                Expanded(child: Text(
                  _selectedDob != null ? '${_selectedDob!.day.toString().padLeft(2,'0')}/${_selectedDob!.month.toString().padLeft(2,'0')}/${_selectedDob!.year}' : 'Date of Birth',
                  style: TextStyle(color: _selectedDob != null ? _textPrimary : _textPrimary.withValues(alpha: 0.4), fontSize: 14, fontWeight: FontWeight.w500),
                )),
                Icon(Icons.arrow_drop_down_rounded, color: _primaryColor.withValues(alpha: 0.5)),
              ]),
            ),
          ),
        )),
        const SizedBox(width: 12),
        Expanded(child: Theme(
          data: Theme.of(context).copyWith(canvasColor: Colors.white),
          child: DropdownButtonFormField<String>(
            initialValue: _selectedGender,
            style: TextStyle(color: _textPrimary),
            items: ['Male','Female','Other'].map((e) => DropdownMenuItem(value: e, child: Text(e, style: TextStyle(color: _textPrimary)))).toList(),
            onChanged: (v) => setState(() => _selectedGender = v!),
            decoration: _inputDecoration('Gender'),
          ),
        )),
      ]),
      const SizedBox(height: 16),
      Theme(
        data: Theme.of(context).copyWith(canvasColor: Colors.white),
        child: DropdownButtonFormField<String>(
          initialValue: _selectedState, isExpanded: true,
          style: TextStyle(color: _textPrimary, fontSize: 14),
          items: _indiaStates.map((s) => DropdownMenuItem(value: s, child: Text(s, style: TextStyle(color: _textPrimary)))).toList(),
          onChanged: (v) => setState(() { _selectedState = v; _selectedCity = null; }),
          decoration: _inputDecoration('State', icon: Icons.map_outlined),
          validator: (v) => v == null ? 'Please select a state' : null,
          hint: Text('Select State', style: TextStyle(color: _textPrimary.withValues(alpha: 0.4), fontSize: 14)),
        ),
      ),
      const SizedBox(height: 12),
      Theme(
        data: Theme.of(context).copyWith(canvasColor: Colors.white),
        child: DropdownButtonFormField<String>(
          initialValue: _selectedCity, isExpanded: true,
          style: TextStyle(color: _textPrimary, fontSize: 14),
          items: (_selectedState != null ? (_indiaCities[_selectedState!] ?? []) : <String>[])
              .map((c) => DropdownMenuItem(value: c, child: Text(c, style: TextStyle(color: _textPrimary)))).toList(),
          onChanged: _selectedState == null ? null : (v) => setState(() => _selectedCity = v),
          decoration: _inputDecoration(_selectedState == null ? 'Select State First' : 'City', icon: Icons.location_city_outlined),
          validator: (v) => v == null ? 'Please select a city' : null,
          hint: Text(_selectedState == null ? 'Select State First' : 'Select City', style: TextStyle(color: _textPrimary.withValues(alpha: 0.4), fontSize: 14)),
        ),
      ),
      const SizedBox(height: 12),
      TextFormField(
        controller: _pincodeController,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
        style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500),
        validator: _validatePincode,
        decoration: _inputDecoration('Pincode (6 digits)', icon: Icons.pin_drop_outlined),
      ),
      const SizedBox(height: 24),
      Text('Medical Background', style: TextStyle(color: _textSecondary, fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: ['Diabetes','BP','Heart Problem','Asthma','Thyroid','None'].map((cond) {
        final isSel = _selectedConditions.contains(cond);
        return FilterChip(
          label: Text(cond, style: TextStyle(color: isSel ? Colors.white : _textSecondary)),
          selected: isSel,
          onSelected: (selected) => setState(() {
            if (selected) {
              if (cond == 'None') { _selectedConditions.clear(); } else { _selectedConditions.remove('None'); }
              _selectedConditions.add(cond);
            } else {
              _selectedConditions.remove(cond);
            }
          }),
          backgroundColor: Colors.white,
          selectedColor: const Color(0xFF00897B),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: isSel ? const Color(0xFF00897B) : _primaryColor.withValues(alpha: 0.1))),
          checkmarkColor: Colors.white,
        );
      }).toList()),
      const SizedBox(height: 24),
      Text('Emergency Contact', style: TextStyle(color: _textSecondary, fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      TextFormField(controller: _emergencyNameController, keyboardType: TextInputType.name, textCapitalization: TextCapitalization.words, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500), validator: _validateEmergencyName, decoration: _inputDecoration('Contact Name', icon: Icons.person_outline)),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: TextFormField(
          controller: _emergencyRelationController, keyboardType: TextInputType.text,
          style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500),
          validator: (v) { if (v == null || v.trim().isEmpty) return 'Required'; if (v.trim().length < 2) return 'Min 2 chars'; return null; },
          decoration: _inputDecoration('Relation', icon: Icons.family_restroom_outlined),
        )),
        const SizedBox(width: 12),
        Expanded(child: TextFormField(
          controller: _emergencyPhoneController, keyboardType: TextInputType.phone,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
          style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500),
          validator: _validateEmergencyPhone,
          decoration: _inputDecoration('Phone (10 digits)', icon: Icons.phone_outlined),
        )),
      ]),
    ]);
  }

  Widget _buildDoctorForm() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Professional Details', style: TextStyle(color: _textPrimary, fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      TextFormField(controller: _degreeController, keyboardType: TextInputType.text, textCapitalization: TextCapitalization.characters, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500), validator: _validateDegree, decoration: _inputDecoration('Medical Degree (MBBS, MD, etc.)', icon: Icons.school_outlined)),
      const SizedBox(height: 16),
      Theme(
        data: Theme.of(context).copyWith(canvasColor: Colors.white),
        child: DropdownButtonFormField<String>(
          initialValue: _selectedSpecialization, isExpanded: true,
          style: TextStyle(color: _textPrimary),
          items: AppConstants.specializations.map((spec) => DropdownMenuItem(value: spec, child: Text(spec, style: TextStyle(color: _textPrimary)))).toList(),
          onChanged: (v) => setState(() { _selectedSpecialization = v; _specializationController.text = v ?? ''; }),
          decoration: _inputDecoration('Select Specialization'),
          validator: (v) => v == null ? 'Please select a specialization' : null,
        ),
      ),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: TextFormField(controller: _experienceController, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)], style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500), validator: _validateExperience, decoration: _inputDecoration('Years of Experience', icon: Icons.work_history_outlined))),
        const SizedBox(width: 12),
        Expanded(child: TextFormField(controller: _licenseNoController, keyboardType: TextInputType.text, textCapitalization: TextCapitalization.characters, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500), validator: _validateLicense, decoration: _inputDecoration('Registration Number', icon: Icons.verified_user_outlined))),
      ]),
      const SizedBox(height: 16),
      TextFormField(
        controller: _hospitalsController, keyboardType: TextInputType.text,
        style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500),
        validator: (v) { if (v == null || v.trim().isEmpty) return 'Affiliated hospital is required'; if (v.trim().length < 3) return 'Enter a valid hospital name'; return null; },
        decoration: _inputDecoration('Affiliated Hospital(s) (comma-separated)', icon: Icons.business_outlined),
      ),
      const SizedBox(height: 16),
      Text('Clinic / Practice Location', style: TextStyle(color: _textSecondary, fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      TextFormField(controller: _fullAddressController, keyboardType: TextInputType.streetAddress, maxLines: 2, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500), validator: _validateFullAddress, decoration: _inputDecoration('Full Address (min 10 characters)', icon: Icons.location_on_outlined)),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: TextFormField(controller: _hospitalCityController, keyboardType: TextInputType.text, textCapitalization: TextCapitalization.words, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500), validator: (v) { if (v == null || v.trim().isEmpty) return 'Required'; if (v.trim().length < 2) return 'Min 2 chars'; return null; }, decoration: _inputDecoration('City', icon: Icons.location_city_outlined))),
        const SizedBox(width: 8),
        Expanded(child: TextFormField(controller: _hospitalStateController, keyboardType: TextInputType.text, textCapitalization: TextCapitalization.words, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500), validator: (v) { if (v == null || v.trim().isEmpty) return 'Required'; if (v.trim().length < 2) return 'Min 2 chars'; return null; }, decoration: _inputDecoration('State', icon: Icons.map_outlined))),
      ]),
      const SizedBox(height: 16),
      TextFormField(controller: _pincodeController, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)], style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500), validator: _validatePincode, decoration: _inputDecoration('Pincode (6 digits)', icon: Icons.pin_drop_outlined)),
      const SizedBox(height: 24),
      Text('Consultation Type', style: TextStyle(color: _textSecondary, fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      Wrap(spacing: 8, children: ['OPD','Emergency','Tele'].map((type) {
        final isSel = _selectedConsultationTypes.contains(type);
        return FilterChip(
          label: Text(type, style: TextStyle(color: isSel ? _primaryColor : _textSecondary)),
          selected: isSel,
          onSelected: (selected) => setState(() { selected ? _selectedConsultationTypes.add(type) : _selectedConsultationTypes.remove(type); }),
          backgroundColor: Colors.white, selectedColor: _primaryColor.withValues(alpha: 0.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: isSel ? _primaryColor : _primaryColor.withValues(alpha: 0.1))),
          checkmarkColor: _primaryColor,
        );
      }).toList()),
    ]);
  }

  Widget _buildHospitalForm() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Hospital Info', style: TextStyle(color: _textPrimary, fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      TextFormField(controller: _regNoController, keyboardType: TextInputType.text, textCapitalization: TextCapitalization.characters, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500), validator: _validateHospitalReg, decoration: _inputDecoration('Registration Number', icon: Icons.numbers_outlined)),
      const SizedBox(height: 16),
      Theme(data: Theme.of(context).copyWith(canvasColor: Colors.white),
        child: DropdownButtonFormField<String>(
          initialValue: _selectedHospitalType, style: TextStyle(color: _textPrimary),
          items: ['Government','Private','Clinic'].map((e) => DropdownMenuItem(value: e, child: Text(e, style: TextStyle(color: _textPrimary)))).toList(),
          onChanged: (v) => setState(() => _selectedHospitalType = v!),
          decoration: _inputDecoration('Hospital Type'),
        ),
      ),
      const SizedBox(height: 16),
      TextFormField(controller: _fullAddressController, keyboardType: TextInputType.streetAddress, maxLines: 2, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500), validator: _validateFullAddress, decoration: _inputDecoration('Full Address (min 10 characters)', icon: Icons.location_on_outlined)),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: TextFormField(controller: _hospitalCityController, keyboardType: TextInputType.text, textCapitalization: TextCapitalization.words, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500), validator: (v) { if (v == null || v.trim().isEmpty) return 'Required'; if (v.trim().length < 2) return 'Min 2 chars'; return null; }, decoration: _inputDecoration('City', icon: Icons.location_city_outlined))),
        const SizedBox(width: 8),
        Expanded(child: TextFormField(controller: _hospitalStateController, keyboardType: TextInputType.text, textCapitalization: TextCapitalization.words, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500), validator: (v) { if (v == null || v.trim().isEmpty) return 'Required'; if (v.trim().length < 2) return 'Min 2 chars'; return null; }, decoration: _inputDecoration('State', icon: Icons.map_outlined))),
      ]),
      const SizedBox(height: 16),
      TextFormField(controller: _pincodeController, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)], style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500), validator: _validatePincode, decoration: _inputDecoration('Pincode (6 digits)', icon: Icons.pin_drop_outlined)),
      const SizedBox(height: 16),
      TextFormField(controller: _websiteController, keyboardType: TextInputType.url, autocorrect: false, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500), validator: _validateWebsite, decoration: _inputDecoration('Website URL (Optional, e.g. https://...)', icon: Icons.language_outlined)),
      const SizedBox(height: 24),
      Text('Admin / Primary Operator', style: TextStyle(color: _textSecondary, fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      TextFormField(controller: _adminNameController, keyboardType: TextInputType.name, textCapitalization: TextCapitalization.words, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500), validator: _validateAdminName, decoration: _inputDecoration('Admin Name', icon: Icons.admin_panel_settings_outlined)),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: TextFormField(controller: _adminDesignationController, keyboardType: TextInputType.text, textCapitalization: TextCapitalization.words, style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500), validator: (v) { if (v == null || v.trim().isEmpty) return 'Required'; if (v.trim().length < 2) return 'Min 2 chars'; return null; }, decoration: _inputDecoration('Designation', icon: Icons.badge_outlined))),
        const SizedBox(width: 12),
        Expanded(child: TextFormField(controller: _adminPhoneController, keyboardType: TextInputType.phone, inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)], style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500), validator: (v) { final p = v?.trim() ?? ''; if (p.isEmpty) return 'Required'; if (!RegExp(r'^[6-9]\d{9}$').hasMatch(p)) return 'Invalid mobile'; return null; }, decoration: _inputDecoration('Admin Mobile', icon: Icons.phone_android_outlined))),
      ]),
      const SizedBox(height: 24),
      Text('Infrastructure', style: TextStyle(color: _textSecondary, fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: ['OPD','Emergency','ICU','Lab','Pharmacy'].map((fac) {
        final isSel = _selectedFacilities.contains(fac);
        return FilterChip(
          label: Text(fac, style: TextStyle(color: isSel ? _primaryColor : _textSecondary)),
          selected: isSel,
          onSelected: (selected) => setState(() { selected ? _selectedFacilities.add(fac) : _selectedFacilities.remove(fac); }),
          backgroundColor: Colors.white, selectedColor: _primaryColor.withValues(alpha: 0.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: isSel ? _primaryColor : _primaryColor.withValues(alpha: 0.1))),
          checkmarkColor: _primaryColor,
        );
      }).toList()),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: TextFormField(controller: _bedsController, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)], style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500), validator: _validateBedsCount, decoration: _inputDecoration('Beds Count', icon: Icons.bed_outlined))),
        const SizedBox(width: 12),
        Expanded(child: TextFormField(controller: _doctorsCountController, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)], style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500), validator: _validateDoctorsCount, decoration: _inputDecoration('Total Doctors', icon: Icons.group_outlined))),
      ]),
      const SizedBox(height: 24),
      Text('Linked Doctors', style: TextStyle(color: _textSecondary, fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      if (_isFetchingDoctors) const Center(child: CircularProgressIndicator())
      else if (_availableDoctors.isEmpty) Text('No doctors found to link.', style: TextStyle(color: _textSecondary.withValues(alpha: 0.5), fontSize: 13))
      else Wrap(spacing: 8, runSpacing: 8, children: _availableDoctors.map((doc) {
        final isSel = _selectedDoctorIds.contains(doc.uid);
        return FilterChip(
          label: Text(doc.name), selected: isSel,
          onSelected: (selected) => setState(() { selected ? _selectedDoctorIds.add(doc.uid) : _selectedDoctorIds.remove(doc.uid); }),
          backgroundColor: Colors.white, selectedColor: _primaryColor.withValues(alpha: 0.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: isSel ? _primaryColor : _primaryColor.withValues(alpha: 0.1))),
          checkmarkColor: _primaryColor,
        );
      }).toList()),
    ]);
  }

  Widget _buildPrivacySection() {
    return Column(children: [
      CheckboxListTile(
        title: Text('Accept Data Privacy Policy', style: TextStyle(color: _textSecondary, fontSize: 13, fontWeight: FontWeight.w500)),
        value: _privacyAccepted, onChanged: (v) => setState(() => _privacyAccepted = v!),
        controlAffinity: ListTileControlAffinity.leading, contentPadding: EdgeInsets.zero, activeColor: _primaryColor,
      ),
      CheckboxListTile(
        title: Text('Allow Doctors to Access Records', style: TextStyle(color: _textSecondary, fontSize: 13, fontWeight: FontWeight.w500)),
        value: _dataAccessAllowed, onChanged: (v) => setState(() => _dataAccessAllowed = v!),
        controlAffinity: ListTileControlAffinity.leading, contentPadding: EdgeInsets.zero, activeColor: _primaryColor,
      ),
    ]);
  }

  Widget _roleCard(UserRole role, IconData icon, String label) {
    final isSelected = _selectedRole == role;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedRole = role),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected ? _primaryColor.withValues(alpha: 0.15) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isSelected ? _primaryColor : _primaryColor.withValues(alpha: 0.1), width: 2),
            boxShadow: isSelected ? [BoxShadow(color: _primaryColor.withValues(alpha: 0.2), blurRadius: 10, offset: const Offset(0, 4))] : [],
          ),
          child: Column(children: [
            Icon(icon, color: isSelected ? _primaryColor : _textSecondary.withValues(alpha: 0.4), size: 32),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(color: isSelected ? _primaryColor : _textSecondary.withValues(alpha: 0.6), fontWeight: FontWeight.w800)),
          ]),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, {IconData? icon}) {
    return InputDecoration(
      filled: true, fillColor: Colors.white,
      hintText: hint,
      hintStyle: TextStyle(color: _textPrimary.withValues(alpha: 0.4), fontSize: 13),
      prefixIcon: icon != null ? Icon(icon, color: _primaryColor.withValues(alpha: 0.5), size: 20) : null,
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: _primaryColor.withValues(alpha: 0.1), width: 1.5)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: _primaryColor, width: 1.5)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.redAccent, width: 1.5)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.redAccent, width: 1.5)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }
}
