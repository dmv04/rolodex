import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rolodex/data/api/api_client.dart';
import 'package:rolodex/data/auth/auth_api.dart';
import 'package:rolodex/data/auth/auth_repository.dart';
import 'package:rolodex/data/auth/shared_preferences_auth_user_cache.dart';
import 'package:rolodex/data/auth/token_storage.dart';
import 'package:rolodex/data/auth_cubit.dart';
import 'package:rolodex/data/auth_state.dart';
import 'package:rolodex/data/contact_groups_cubit.dart';
import 'package:rolodex/data/contacts_api_repository.dart';
import 'package:rolodex/data/contacts_cache_repository.dart';
import 'package:rolodex/data/contacts_repository.dart';
import 'package:rolodex/data/shared_preferences_contacts_cache.dart';
import 'package:rolodex/screens/auth_gate.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final apiClient = ApiClient();
  final authApi = AuthApi(apiClient);
  final tokenStorage = SecureTokenStorage();
  final prefs = SharedPreferencesAsync();
  final contactsCache = SharedPreferencesContactsCache(prefs);
  final authUserCache = SharedPreferencesAuthUserCache(prefs);
  final authRepository = AuthRepository(
    authApi,
    tokenStorage,
    authUserCache,
    contactsCache,
  );

  final contactsRepository = CachedContactsRepository(
    ContactsApiRepository(apiClient),
    contactsCache,
  );

  runApp(
    RolodexApp(
      authRepository: authRepository,
      contactsRepository: contactsRepository,
    ),
  );
}

class RolodexApp extends StatelessWidget {
  const RolodexApp({
    super.key,
    required this.authRepository,
    required this.contactsRepository,
  });

  final AuthRepository authRepository;
  final ContactsRepository contactsRepository;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: authRepository),
        RepositoryProvider.value(value: contactsRepository),
      ],
      child: BlocProvider(
        create: (_) => AuthCubit(authRepository)..checkSession(),
        child: BlocBuilder<AuthCubit, AuthState>(
          builder: (context, state) {
            const app = CupertinoApp(title: 'Rolodex', home: AuthGate());

            if (state is AuthAuthenticated) {
              return BlocProvider(
                lazy: false,
                create: (_) =>
                    ContactGroupsCubit(contactsRepository)..loadContactGroups(),
                child: app,
              );
            }

            return app;
          },
        ),
      ),
    );
  }
}
