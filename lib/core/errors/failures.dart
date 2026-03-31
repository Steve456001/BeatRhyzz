abstract class Failure {
  final String message;
  const Failure(this.message);
}

class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

class MusicFailure extends Failure {
  const MusicFailure(super.message);
}

class ChatFailure extends Failure {
  const ChatFailure(super.message);
}

class NetworkFailure extends Failure {
  const NetworkFailure(super.message);
}

class UploadFailure extends Failure {
  const UploadFailure(super.message);
}

class UnknownFailure extends Failure {
  const UnknownFailure(super.message);
}