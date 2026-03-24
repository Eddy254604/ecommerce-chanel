import 'package:flutter/material.dart';
import 'package:ecommerce_eddy/auth/login.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  late Color myColor;
  late Size mediaSize;
  TextEditingController emailController = TextEditingController();
  TextEditingController passwordController = TextEditingController();
  TextEditingController confirmPasswordController = TextEditingController();
  TextEditingController nameController = TextEditingController();
  TextEditingController adminKeyController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String? _errorMessage;
  bool _isLoading = false;
  bool _showAdminField = false;

  // Tap counter for admin activation
  int _tapCount = 0;
  DateTime? _lastTapTime;

  // Admin registration key (should be stored securely in your backend in production)
  // like Firebase Remote Config, environment variables, or a cloud function
  final String _adminRegistrationKey = "Kakashi_1973";

  @override
  void initState() {
    super.initState();
  }

  // Method to trigger admin field visibility after 5 taps
  void _activateAdminRegistration() {
    final now = DateTime.now();

    // Reset counter if more than 2 seconds between taps
    if (_lastTapTime != null &&
        now.difference(_lastTapTime!) > const Duration(seconds: 2)) {
      _tapCount = 0;
    }

    _lastTapTime = now;
    _tapCount++;

    if (_tapCount >= 5) {
      setState(() {
        _showAdminField = true;
        _tapCount = 0; // Reset counter after activating
      });
    }
  }

  void _showVerificationDialog({bool isAdmin = false}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(isAdmin ? 'Admin Account Created' : 'Verify Your Email'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isAdmin
                    ? 'Your admin account has been created successfully. Please check your email to verify your address.'
                    : 'Please check your email inbox and verify your email address before logging in.',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 16),
              Text(
                isAdmin
                    ? 'You now have administrative privileges.'
                    : 'You will not be able to login until your email is verified.',
                style: const TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginPage()),
                );
              },
              child: const Text('OK, I understand'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _validateAndRegister() async {
    setState(() {
      _errorMessage = null;
    });

    if (nameController.text.isEmpty) {
      setState(() => _errorMessage = 'Please enter your full name');
      return;
    }

    if (emailController.text.isEmpty) {
      setState(() => _errorMessage = 'Please enter your email address');
      return;
    }

    if (passwordController.text.isEmpty) {
      setState(() => _errorMessage = 'Please enter a password');
      return;
    }

    if (passwordController.text.length < 6) {
      setState(
        () => _errorMessage = 'Password must be at least 6 characters long',
      );
      return;
    }

    if (confirmPasswordController.text.isEmpty) {
      setState(() => _errorMessage = 'Please confirm your password');
      return;
    }

    if (passwordController.text != confirmPasswordController.text) {
      setState(() => _errorMessage = 'Passwords do not match');
      return;
    }

    // Validate admin key if admin registration is attempted
    bool isAdmin = _showAdminField && adminKeyController.text.isNotEmpty;
    if (isAdmin && adminKeyController.text != _adminRegistrationKey) {
      setState(() => _errorMessage = 'Invalid admin registration key');
      return;
    }

    try {
      setState(() => _isLoading = true);

      final userCredentials = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: emailController.text.trim(),
            password: passwordController.text.trim(),
          );

      // Set user role based on admin key validation
      String userRole = isAdmin ? 'admin' : 'user';

      // Create user data with admin key if needed
      Map<String, dynamic> userData = {
        'uid': userCredentials.user!.uid,
        'username': nameController.text.trim(),
        'email': emailController.text.trim(),
        'role': userRole,
        'createdAt': Timestamp.now(),
      };

      // Add admin key field if registering as admin
      if (isAdmin) {
        userData['adminKey'] =
            _adminRegistrationKey; 
      }

      // SAVE TO FIRESTORE 
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredentials.user!.uid)
          .set(userData);

      await userCredentials.user!.sendEmailVerification();

      _showVerificationDialog(isAdmin: isAdmin);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        setState(() {
          _errorMessage = 'Email already registered. Redirecting to login...';
        });
        Future.delayed(const Duration(seconds: 2), () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const LoginPage()),
          );
        });
      } else {
        setState(() {
          _errorMessage = 'Registration failed: ${e.message}';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'An error occurred: $e';
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    myColor = Theme.of(context).primaryColor;
    mediaSize = MediaQuery.of(context).size;

    return Container(
      decoration: BoxDecoration(
        color: myColor,
        image: DecorationImage(
          image: const AssetImage("assets/images/ecommercebg.jpg"),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            myColor.withOpacity(0.1),
            BlendMode.dstATop,
          ),
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(height: mediaSize.height * 0.1),
              // Make the top section tappable for admin activation
              GestureDetector(
                onTap: () {
                  // Tap 5 times to show admin field (hidden feature)
                  _activateAdminRegistration();
                },
                child: _buildTop(),
              ),
              SizedBox(height: mediaSize.height * 0.05),
              _buildBottom(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTop() {
    return SizedBox(
      width: mediaSize.width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _showAdminField ? Icons.admin_panel_settings : Icons.person_add,
            size: 100,
            color: _showAdminField ? Colors.amber : Colors.white,
          ),
          const SizedBox(height: 20),
          Text(
            _showAdminField ? "ADMIN REGISTRATION" : "CREATE ACCOUNT",
            style: TextStyle(
              color: _showAdminField ? Colors.amber : Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 32,
              letterSpacing: 2,
            ),
            textAlign: TextAlign.center,
          ),
          if (_showAdminField)
            const Padding(
              padding: EdgeInsets.only(top: 8.0),
              child: Text(
                "Secure admin registration activated",
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottom() {
    return SizedBox(
      width: mediaSize.width,
      child: Card(
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(30)),
        ),
        margin: const EdgeInsets.only(bottom: 20),
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: _buildForm(),
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onLongPress: () {
            // Long press to toggle admin field
            _activateAdminRegistration();
          },
          child: Text(
            _showAdminField ? "Admin Register" : "Register",
            style: TextStyle(
              color: _showAdminField ? Colors.amber : myColor,
              fontSize: 32,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _showAdminField
              ? "Create a new admin account"
              : "Create a new account below",
        ),

        if (_errorMessage != null)
          Padding(
            padding: const EdgeInsets.only(top: 16.0),
            child: Text(
              _errorMessage!,
              style: const TextStyle(color: Colors.red, fontSize: 14),
            ),
          ),

        const SizedBox(height: 24),
        _buildGreyText("Full Name"),
        const SizedBox(height: 8),
        _buildInputField(nameController, hintText: "Enter your full name"),
        const SizedBox(height: 24),
        _buildGreyText("Email address"),
        const SizedBox(height: 8),
        _buildInputField(emailController, hintText: "Enter your email"),

        // Admin key field (only shown when activated)
        if (_showAdminField) ...[
          const SizedBox(height: 24),
          _buildGreyText("Admin Registration Key"),
          const SizedBox(height: 8),
          _buildInputField(
            adminKeyController,
            hintText: "Enter admin registration key",
            isSecret: true,
          ),
        ],

        const SizedBox(height: 24),
        _buildGreyText("Password"),
        const SizedBox(height: 8),
        _buildPasswordField(
          passwordController,
          hintText: "Enter your password",
        ),
        const SizedBox(height: 24),
        _buildGreyText("Confirm Password"),
        const SizedBox(height: 8),
        _buildConfirmPasswordField(
          confirmPasswordController,
          hintText: "Confirm your password",
        ),
        const SizedBox(height: 30),
        _buildRegisterButton(),
        const SizedBox(height: 20),
        Center(
          child: TextButton(
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const LoginPage()),
              );
            },
            child: const Text("Already have an account? Login"),
          ),
        ),
      ],
    );
  }

  Widget _buildGreyText(String text) {
    return Text(text, style: const TextStyle(color: Colors.grey));
  }

  Widget _buildInputField(
    TextEditingController controller, {
    String hintText = "",
    bool isSecret = false,
  }) {
    return TextField(
      controller: controller,
      obscureText: isSecret,
      decoration: InputDecoration(
        hintText: hintText,
        suffixIcon: const Icon(Icons.done),
      ),
    );
  }

  Widget _buildPasswordField(
    TextEditingController controller, {
    String hintText = "",
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        hintText: hintText,
        suffixIcon: IconButton(
          icon: Icon(
            _obscurePassword ? Icons.visibility_off : Icons.visibility,
          ),
          onPressed: () {
            setState(() {
              _obscurePassword = !_obscurePassword;
            });
          },
        ),
      ),
      obscureText: _obscurePassword,
      keyboardType: TextInputType.visiblePassword,
    );
  }

  Widget _buildConfirmPasswordField(
    TextEditingController controller, {
    String hintText = "",
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        hintText: hintText,
        suffixIcon: IconButton(
          icon: Icon(
            _obscureConfirmPassword ? Icons.visibility_off : Icons.visibility,
          ),
          onPressed: () {
            setState(() {
              _obscureConfirmPassword = !_obscureConfirmPassword;
            });
          },
        ),
      ),
      obscureText: _obscureConfirmPassword,
      keyboardType: TextInputType.visiblePassword,
    );
  }

  Widget _buildRegisterButton() {
    return ElevatedButton(
      onPressed: _isLoading ? null : _validateAndRegister,
      style: ElevatedButton.styleFrom(
        shape: const StadiumBorder(),
        elevation: 20,
        shadowColor: _showAdminField ? Colors.amber : myColor,
        backgroundColor: _showAdminField ? Colors.amber : null,
        minimumSize: const Size.fromHeight(60),
      ),
      child: _isLoading
          ? const CircularProgressIndicator(color: Colors.white)
          : Text(_showAdminField ? "REGISTER AS ADMIN" : "REGISTER"),
    );
  }
}
