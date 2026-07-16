import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gem_app/widgets/navigation_icons.dart';
import 'package:gem_app/views/register_page.dart';
import 'package:gem_app/viewmodels/login_viewmodel.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  // Questo metodo crea e restituisce l'istanza dello State per LoginPage.
  State<LoginPage> createState() => _LoginPageState();
}

// La classe State associata a LoginPage
class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _resetEmailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _resetEmailController.dispose();
    super.dispose(); // Chiamare sempre super.dispose()
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => LoginViewModel(),
      child: Consumer<LoginViewModel>( // Ascolta i cambiamenti nel LoginViewModel
        builder: (context, loginViewModel, child) {
          return Scaffold(
            appBar: AppBar(title: const Text("GEM LOGIN")),
            body: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color.fromARGB(255, 255, 249, 196),
                    Color.fromARGB(255, 248, 187, 208),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ClipOval(
                        child: Image.asset(
                          'assets/logo.png',
                          width: 300,
                          height: 300,
                        ),
                      ),
                      const SizedBox(height: 50),
                      TextField(
                        controller: _emailController,
                        decoration: const InputDecoration(
                          labelText: "Email",
                          border: OutlineInputBorder(),
                          fillColor: Colors.white,
                          filled: true,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _passwordController,
                        obscureText: loginViewModel.obscurePassword, // Usa lo stato dal ViewModel
                        decoration: InputDecoration(
                          labelText: "Password",
                          border: const OutlineInputBorder(),
                          fillColor: Colors.white,
                          filled: true,
                          suffixIcon: IconButton(
                            icon: Icon(
                              loginViewModel.obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () {
                              loginViewModel.toggleObscurePassword(); // Chiama il metodo del ViewModel
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Mostra l'errore dal ViewModel
                      Text(
                        loginViewModel.errorMessage,
                        style: const TextStyle(color: Colors.red),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: 150,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: loginViewModel.isLoading
                              ? null // Disabilita il bottone durante il caricamento
                              : () async {
                                  // Chiama il metodo di login del ViewModel
                                  var user = await loginViewModel.login(
                                    _emailController.text,
                                    _passwordController.text,
                                  );
                                  if (!mounted) {
                                    return; // Se il widget non è più montato, esci dalla funzione.
                                  }
                                  if (user != null) {
                                    // Se il login ha successo, naviga
                                    Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(
                                          builder: (context) => const NavigationIcons()), // Aggiungi const
                                    );
                                  }
                                  // Se il login fallisce, il ViewModel avrà già aggiornato errorMessage,
                                  // e la UI si aggiornerà automaticamente tramite Consumer.
                                },
                          child: loginViewModel.isLoading
                              ? const CircularProgressIndicator(color: Colors.white)
                              : const Text(
                                  "Login",
                                  style: TextStyle(color: Color.fromARGB(255, 0, 0, 0)),
                                ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => RegisterPage()),
                          );
                        },
                        child: const Text(
                          "Non hai un account? Registrati",
                          style: TextStyle(color: Color.fromARGB(255, 0, 0, 0)),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: loginViewModel.isLoading
                            ? null
                            : () async {
                                String? email = await showDialog<String>(
                                  context: context,
                                  builder: (context) {
                                    return AlertDialog(
                                      title: const Text('Reset Password'),
                                      content: TextField(
                                        controller: _resetEmailController,
                                        decoration: const InputDecoration(
                                          labelText: 'Inserisci la tua email',
                                        ),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(context),
                                          child: const Text('Annulla'),
                                        ),
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context, _resetEmailController.text),
                                          child: const Text('Invia'),
                                        ),
                                      ],
                                    );
                                  },
                                );
                                if (email != null && email.isNotEmpty) {
                                  // Chiama il metodo del ViewModel per il reset password
                                  bool success =
                                      await loginViewModel.sendPasswordResetEmail(email);
                                  _resetEmailController.clear(); // Pulisci il controller
                                  if (success) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Email di reset inviata!')),
                                    );
                                  } else {
                                    // L'errore è già gestito dal ViewModel
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Errore: ${loginViewModel.errorMessage}')),
                                    );
                                  }
                                }
                              },
                        child: const Text(
                          "Hai dimenticato la tua password?",
                          style: TextStyle(color: Color.fromARGB(255, 0, 0, 0)),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}