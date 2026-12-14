import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});
  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final email = TextEditingController(), password = TextEditingController();
  final form = GlobalKey<FormState>();
  bool register = false, busy = false;
  String? message;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit({bool reset = false}) async {
    if (busy) return;
    if (!email.text.contains('@') ||
        (!reset && !form.currentState!.validate())) {
      setState(() => message = 'Enter a valid email and password.');
      return;
    }
    setState(() {
      busy = true;
      message = null;
    });
    try {
      final auth = FirebaseAuth.instance;
      if (reset) {
        await auth.sendPasswordResetEmail(email: email.text.trim());
        if (mounted)
          setState(
            () => message = 'If an account exists, check your email for reset instructions.',
          );
      } else if (register) {
        final result = await auth.createUserWithEmailAndPassword(
          email: email.text.trim(),
          password: password.text,
        );
        await FirebaseFirestore.instance
            .collection('users')
            .doc(result.user!.uid)
            .set({
              'createdAt': FieldValue.serverTimestamp(),
              'aiOptIn': false,
              'theme': 'system',
              'remindersEnabled': false,
            }, SetOptions(merge: true));
      } else {
        await auth.signInWithEmailAndPassword(
          email: email.text.trim(),
          password: password.text,
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted)
        setState(
          () => message = e.code == 'network-request-failed'
              ? 'No connection. Try again online.'
              : 'Could not complete the request. Check your credentials or try again.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  static Future<void>? _googleInitialization;
  Future<void> signInGoogle() async {
    if (busy) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      final auth = FirebaseAuth.instance;
      late final UserCredential result;
      if (kIsWeb) {
        result = await auth.signInWithPopup(GoogleAuthProvider());
      } else {
        await (_googleInitialization ??= GoogleSignIn.instance.initialize());
        final account = await GoogleSignIn.instance.authenticate();
        final idToken = account.authentication.idToken;
        if (idToken == null) throw StateError('Google sign in token missing');
        result = await auth.signInWithCredential(
          GoogleAuthProvider.credential(idToken: idToken),
        );
      }
      if (result.additionalUserInfo?.isNewUser == true && result.user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(result.user!.uid)
            .set({
              'createdAt': FieldValue.serverTimestamp(),
              'aiOptIn': false,
              'theme': 'system',
              'remindersEnabled': false,
            }, SetOptions(merge: true));
      }
    } catch (_) {
      if (mounted)
        setState(
          () => message = 'Google sign-in unavailable. You can still use email and password.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mental Zen')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Form(
          key: form,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                register ? 'Create your account' : 'Welcome back',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              const Text(
                'Your private journal is synced to your account. Optional cloud sentiment is off by default. Mental Zen is not a clinical service.',
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (v) => v == null || !v.contains('@')
                    ? 'Enter a valid email'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: password,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password'),
                validator: (v) => v == null || v.length < 6
                    ? 'Use at least 6 characters'
                    : null,
              ),
              if (message != null)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(message!),
                ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: busy ? null : () => submit(),
                child: Text(register ? 'Register' : 'Sign in'),
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () => setState(() => register = !register),
                child: Text(
                  register
                      ? 'Already have an account? Sign in'
                      : 'Create account',
                ),
              ),
              OutlinedButton(
                onPressed: busy ? null : signInGoogle,
                child: const Text('Continue with Google'),
              ),
              TextButton(
                onPressed: busy ? null : () => submit(reset: true),
                child: const Text('Reset password'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
