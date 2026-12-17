import '../../models/health_models.dart';

sealed class ProfileState {
  const ProfileState();
}

final class ProfileInitial extends ProfileState {
  const ProfileInitial();
}

final class ProfileLoading extends ProfileState {
  const ProfileLoading();
}

final class ProfileOnboarding extends ProfileState {
  const ProfileOnboarding();
}

final class ProfileLoaded extends ProfileState {
  const ProfileLoaded({
    required this.profile,
    this.busyDemo = false,
    this.demoMessage,
  });

  final UserProfile profile;
  final bool busyDemo;
  final String? demoMessage;

  ProfileLoaded copyWith({
    UserProfile? profile,
    bool? busyDemo,
    String? demoMessage,
  }) {
    return ProfileLoaded(
      profile: profile ?? this.profile,
      busyDemo: busyDemo ?? this.busyDemo,
      demoMessage: demoMessage,
    );
  }
}

final class ProfileError extends ProfileState {
  const ProfileError(this.message);
  final String message;
}
