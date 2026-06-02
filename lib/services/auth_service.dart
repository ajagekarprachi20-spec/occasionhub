import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'user_profile_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  // =============================
  // EMAIL REGISTRATION
  // =============================
  Future<User?> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = cred.user;
    if (user == null) return null;

    // Set display name
    await user.updateDisplayName(name);

    // 🔐 Send verification email
    await user.sendEmailVerification();

    // ❗ DO NOT navigate to home
    // ❗ DO NOT insert into Supabase yet

    return user;
  }

  // =============================
  // EMAIL LOGIN (VERIFIED ONLY)
  // =============================
  Future<User?> signInWithEmail(
      String email,
      String password,
      ) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = cred.user;
    if (user == null) return null;

    // 🔒 Enforce email verification
    if (!user.emailVerified) {
      await _auth.signOut();
      throw FirebaseAuthException(
        code: 'email-not-verified',
        message: 'Please verify your email before logging in.',
      );
    }

    return user;
  }

  // =============================
  // GOOGLE LOGIN
  // =============================
  Future<User?> signInWithGoogle() async {
    final GoogleSignInAccount? googleUser =
    await _googleSignIn.signIn();

    if (googleUser == null) return null;

    final googleAuth = await googleUser.authentication;

    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final cred = await _auth.signInWithCredential(credential);

    return cred.user;
  }

  // =============================
  // RESEND VERIFICATION EMAIL
  // =============================
  Future<void> resendVerificationEmail() async {
    final user = _auth.currentUser;
    if (user != null && !user.emailVerified) {
      await user.sendEmailVerification();
    }
  }

  // =============================
  // PHONE OTP - SEND
  // =============================
  Future<void> sendPhoneOtp({
    required String phone,
    required Function(String verificationId) onCodeSent,
    required Function(String error) onError,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phone,
      verificationCompleted: (credential) async {
        await _auth.signInWithCredential(credential);
      },
      verificationFailed: (e) {
        onError(e.message ?? 'OTP verification failed');
      },
      codeSent: (verificationId, _) {
        onCodeSent(verificationId);
      },
      codeAutoRetrievalTimeout: (_) {},
    );
  }

  // =============================
  // PHONE OTP - VERIFY
  // =============================
  Future<User?> verifyOtp(
      String verificationId,
      String smsCode,
      ) async {
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );

    final cred = await _auth.signInWithCredential(credential);
    return cred.user;
  }

  // =============================
  // SIGN OUT
  // =============================
  Future<void> signOut() async {
    final user = _auth.currentUser;
    await UserProfileService().clearCachedRole(user);
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  // =============================
  // CURRENT USER
  // =============================
  User? get currentUser => _auth.currentUser;
}
