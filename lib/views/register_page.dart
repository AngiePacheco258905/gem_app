import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // Importa Provider
import 'package:gem_app/viewmodels/register_viewmodel.dart'; // Importa il ViewModel
import 'login_page.dart'; // Mantieni l'import per la navigazione

class RegisterPage extends StatefulWidget {
  @override
  _RegisterPageState createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();

  // Aggiungi una variabile per il ViewModel
  late RegisterViewModel _viewModel;
  bool _viewModelInitialized = false; // Flag per inizializzare una sola volta


  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_viewModelInitialized) {
      // Ottieni l'istanza del ViewModel fornita dall'albero dei widget
      _viewModel = Provider.of<RegisterViewModel>(context, listen: false);
      _viewModelInitialized = true;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    // Chiama il metodo di registrazione sul ViewModel
    final bool success = await _viewModel.registerUser(
      email: _emailController.text,
      password: _passwordController.text,
      confirmPassword: _confirmPasswordController.text,
      username: _usernameController.text,
    );

    if (success) {
      // Naviga alla pagina di login solo se la registrazione è riuscita
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Registrazione avvenuta con successo!')),
      );
      Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (context) => LoginPage()));
    } else {
      // Se non è riuscita, il messaggio di errore è già gestito dal ViewModel
      // e sarà mostrato dalla Text widget che osserva errorMessage.
      // Puoi aggiungere qui una SnackBar anche per l'errore se preferisci.
      // ScaffoldMessenger.of(context).showSnackBar(
      //   SnackBar(content: Text(_viewModel.errorMessage)),
      // );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Usa Consumer per ascoltare i cambiamenti nel ViewModel
    return Consumer<RegisterViewModel>(
      builder: (context, viewModel, child) {
        return Scaffold(
          appBar: AppBar(title: const Text("Register")),
          body: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextField(
                  controller: _emailController,
                  decoration: const InputDecoration(labelText: "Email"),
                ),
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: "Password"),
                ),
                TextField(
                  controller: _confirmPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: "Confirm Password"),
                ),
                TextField(
                  controller: _usernameController,
                  decoration: const InputDecoration(labelText: "Username"),
                ),
                const SizedBox(height: 10),
                // Mostra il messaggio di errore dal ViewModel
                if (viewModel.errorMessage.isNotEmpty)
                  Text(viewModel.errorMessage, style: const TextStyle(color: Colors.red)),
                const SizedBox(height: 20),
                // Bottone di registrazione, disabilitato durante il caricamento
                ElevatedButton(
                  onPressed: viewModel.isLoading ? null : _handleRegister,
                  child: viewModel.isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("Register"),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}