import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../domain/todo.dart';
import 'todos_repository.dart';

final authStateProvider =
    StreamProvider<User?>((_) => FirebaseAuth.instance.authStateChanges());

/// 현재 uid. 로그인하지 않았으면 null.
///
/// 인증 스트림의 첫 값이 오기 전에는 Firebase가 기억하는 사용자를 쓴다. 그러지 않으면 로그인한 사용자가
/// 앱을 켤 때마다 잠깐 기기 저장소(빈 목록)로 연결된다.
final currentUidProvider = Provider<String?>((ref) {
  final auth = ref.watch(authStateProvider);
  if (auth.hasValue) return auth.value?.uid;
  if (auth.hasError) return null;
  return FirebaseAuth.instance.currentUser?.uid;
});

class SignInResult {
  const SignInResult(this.user, this.moved);
  final User user;

  /// 계정으로 옮긴 할 일 수.
  final int moved;
}

/// 로그인은 됐지만 기기의 할 일을 옮기지 못했다. 기기의 할 일은 그대로 남아 있다.
class ImportFailure implements Exception {
  const ImportFailure(this.cause);
  final Object cause;
}

/// Google로 로그인하고, [carry]에 담긴 할 일을 그 계정으로 옮긴다.
///
/// 옮길 곳은 로그인 결과의 uid로 직접 만든다. 화면이 보고 있는 저장소는 인증 스트림을 따라 조금 늦게 바뀌므로,
/// 그것을 쓰면 기기에서 기기로 복사한 뒤 기기를 비우게 된다.
/// [clearSource]는 옮기기가 서버까지 끝난 뒤에만 부른다.
Future<SignInResult> signInWithGoogle({
  List<Todo> carry = const [],
  Future<void> Function()? clearSource,
}) async {
  final auth = FirebaseAuth.instance;
  final before = auth.currentUser;
  final wasAnonymous = before != null && before.isAnonymous;

  final account = await GoogleSignIn.instance.authenticate();
  final idToken = account.authentication.idToken;
  if (idToken == null) throw StateError('Google idToken missing');
  final credential = GoogleAuthProvider.credential(idToken: idToken);

  var items = carry;
  UserCredential result;
  if (wasAnonymous) {
    // 1.1.x 익명 사용자는 uid를 유지한 채 Google 계정에 묶는다.
    // 이미 쓰던 계정이면 묶을 수 없으므로, 익명으로 쓰던 할 일을 읽어 두었다가 그 계정으로 옮긴다.
    items = await FirestoreTodosRepository(before.uid).snapshot();
    try {
      result = await before.linkWithCredential(credential);
      return SignInResult(result.user!, 0);
    } on FirebaseAuthException catch (e) {
      if (e.code != 'credential-already-in-use' &&
          e.code != 'email-already-in-use') {
        rethrow;
      }
    }
  }
  result = await auth.signInWithCredential(credential);
  final user = result.user!;
  if (items.isEmpty) return SignInResult(user, 0);

  try {
    await FirestoreTodosRepository(user.uid).importAll([
      // 익명 문서는 주인이 달라 같은 이름으로 쓸 수 없다.
      for (final t in items) wasAnonymous ? t.copyWith(id: 'm-${t.id}') : t,
    ]);
  } catch (e) {
    throw ImportFailure(e);
  }
  await clearSource?.call();
  return SignInResult(user, items.length);
}

Future<void> signOutCompletely() async {
  await FirebaseAuth.instance.signOut();
  try {
    await GoogleSignIn.instance.signOut();
  } on GoogleSignInException {
    // 익명 사용자처럼 Google 세션이 없던 경우. Firebase에서는 이미 로그아웃됐다.
  }
}

/// 계정과 서버의 할 일을 지운다. 되돌릴 수 없다.
///
/// Firebase는 로그인한 지 오래된 사용자의 계정 삭제를 거절한다. 할 일만 지워지고 계정이 남지 않도록 먼저 다시 인증한다.
Future<void> deleteAccount() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;
  if (!user.isAnonymous) {
    final account = await GoogleSignIn.instance.authenticate();
    await user.reauthenticateWithCredential(
      GoogleAuthProvider.credential(idToken: account.authentication.idToken),
    );
  }
  await FirestoreTodosRepository(user.uid).deleteEverything();
  await user.delete();
  await signOutCompletely();
}
