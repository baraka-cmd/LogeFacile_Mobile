import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../auth/presentation/providers/auth_provider.dart';

class AccountSecurityScreen extends StatefulWidget {
  const AccountSecurityScreen({super.key});

  @override
  State<AccountSecurityScreen> createState() => _AccountSecurityScreenState();
}

class _AccountSecurityScreenState extends State<AccountSecurityScreen> {
  bool _biometricSupported = false;
  bool _biometricEnabled = false;
  bool _loading = true;
  bool _linkingGoogle = false;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    final auth = context.read<AuthProvider>();
    final supported = await auth.canUseBiometrics;
    final enabled = await auth.isBiometricLoginEnabled;
    if (!mounted) return;
    setState(() {
      _biometricSupported = supported;
      _biometricEnabled = enabled;
      _loading = false;
    });
  }

  Future<void> _setBiometricEnabled(bool value) async {
    final auth = context.read<AuthProvider>();
    setState(() => _loading = true);
    final success = value
        ? await auth.enableBiometricLogin()
        : await auth.disableBiometricLogin();
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (success) _biometricEnabled = value;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? (value
                    ? 'Connexion biométrique activée sur cet appareil.'
                    : 'Connexion biométrique désactivée.')
              : 'Impossible de modifier la protection biométrique. Réessayez ou connectez-vous avec votre mot de passe.',
        ),
      ),
    );
  }

  Future<void> _linkGoogleAccount() async {
    final auth = context.read<AuthProvider>();
    setState(() => _linkingGoogle = true);
    final linked = await auth.linkGoogleAccount();
    if (!mounted) return;
    setState(() => _linkingGoogle = false);
    final message = linked
        ? 'Compte Google associé à votre compte LogeFacile.'
        : auth.errorMessage ?? 'Association Google annulée.';
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Sécurité du compte')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  value: _biometricEnabled,
                  onChanged:
                      _loading || (!_biometricSupported && !_biometricEnabled)
                      ? null
                      : _setBiometricEnabled,
                  secondary: const Icon(Icons.fingerprint),
                  title: const Text('Connexion biométrique'),
                  subtitle: Text(
                    _loading
                        ? 'Vérification de cet appareil…'
                        : _biometricSupported
                        ? (_biometricEnabled
                              ? 'Votre jeton de renouvellement est protégé par le téléphone.'
                              : 'Utilisez Face ID ou votre empreinte pour rouvrir votre session.')
                        : 'Aucune biométrie compatible n’est disponible sur cet appareil.',
                  ),
                ),
                if (_biometricEnabled)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    child: Text(
                      'La biométrie protège le secret de renouvellement. Laravel vérifie toujours votre compte et votre session.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.account_circle_outlined),
              title: const Text('Associer un compte Google'),
              subtitle: const Text(
                'Connectez-vous d’abord à ce compte LogeFacile. Google ne remplacera pas votre compte existant.',
              ),
              trailing: _linkingGoogle
                  ? const SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.chevron_right),
              onTap: _linkingGoogle ? null : _linkGoogleAccount,
            ),
          ),
        ],
      ),
    );
  }
}
