import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fin_trace/data/models/business_model.dart';
import 'package:fin_trace/data/repositories/business_repository.dart';
import 'package:fin_trace/presentation/providers/business_provider.dart';
import 'package:fin_trace/presentation/providers/firebase_provider.dart';

const _businessRoles = ['admin', 'manager', 'member', 'viewer'];

class BusinessesScreen extends ConsumerWidget {
  const BusinessesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(currentUserIdProvider);
    if (uid == null) {
      return const Scaffold(
        body: Center(child: Text('Connectez-vous pour gérer une entreprise.')),
      );
    }
    final businessesAsync = ref.watch(businessesProvider(uid));
    final selectedId = ref.watch(selectedBusinessIdProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mes entreprises')),
      body: businessesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ErrorPanel(
          message: BusinessRepository.readableError(error),
          onRetry: () => ref.invalidate(businessesProvider(uid)),
        ),
        data: (businesses) {
          if (businesses.isEmpty) {
            return _EmptyBusinesses(
              onCreate: () => _createBusiness(context, ref, uid),
            );
          }
          final selected = businesses.firstWhere(
            (business) => business.id == selectedId,
            orElse: () => businesses.first,
          );
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(businessesProvider(uid)),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: selected.id,
                        decoration: const InputDecoration(
                          labelText: 'Entreprise active',
                        ),
                        items: businesses
                            .map(
                              (business) => DropdownMenuItem(
                                value: business.id,
                                child: Text(
                                  business.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (id) =>
                            ref
                                    .read(selectedBusinessIdProvider.notifier)
                                    .state =
                                id,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Créer une entreprise',
                      onPressed: () => _createBusiness(context, ref, uid),
                      icon: const Icon(Icons.add_business),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.storefront_outlined),
                          title: Text(selected.name),
                          subtitle: Text(
                            '${_roleLabel(selected.role)} · ${selected.currency}',
                          ),
                        ),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => context.push(
                              '/businesses/${selected.id}/ledger',
                              extra: selected,
                            ),
                            icon: const Icon(
                              Icons.account_balance_wallet_outlined,
                            ),
                            label: const Text('Ouvrir le journal PME'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _MembersSection(business: selected),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _createBusiness(
    BuildContext context,
    WidgetRef ref,
    String uid,
  ) async {
    final nameController = TextEditingController();
    final legalController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Créer une entreprise'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                autofocus: true,
                maxLength: 120,
                decoration: const InputDecoration(labelText: 'Nom commercial'),
                validator: (value) => (value?.trim().length ?? 0) < 2
                    ? 'Saisissez au moins 2 caractères.'
                    : null,
              ),
              TextField(
                controller: legalController,
                maxLength: 160,
                decoration: const InputDecoration(
                  labelText: 'Raison sociale (facultatif)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                final business = await ref
                    .read(businessRepositoryProvider)
                    .createBusiness(
                      name: nameController.text,
                      legalName: legalController.text,
                    );
                ref.read(selectedBusinessIdProvider.notifier).state =
                    business.id;
                ref.invalidate(businessesProvider(uid));
                if (dialogContext.mounted) Navigator.pop(dialogContext, true);
              } catch (error) {
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(
                      content: Text(BusinessRepository.readableError(error)),
                    ),
                  );
                }
              }
            },
            child: const Text('Créer'),
          ),
        ],
      ),
    );
    nameController.dispose();
    legalController.dispose();
    if (result == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Entreprise créée. Vous en êtes propriétaire.'),
        ),
      );
    }
  }
}

class _MembersSection extends ConsumerWidget {
  final BusinessModel business;
  const _MembersSection({required this.business});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membersAsync = ref.watch(businessMembersProvider(business.id));
    final isOwner = business.role == 'owner';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Membres',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            if (isOwner)
              IconButton(
                tooltip: 'Ajouter un membre',
                onPressed: () => _addMember(context, ref),
                icon: const Icon(Icons.person_add_alt_1),
              ),
          ],
        ),
        membersAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => _ErrorPanel(
            message: BusinessRepository.readableError(error),
            onRetry: () => ref.invalidate(businessMembersProvider(business.id)),
          ),
          data: (members) => Card(
            child: Column(
              children: members
                  .map((member) => _memberTile(context, ref, member, isOwner))
                  .toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _memberTile(
    BuildContext context,
    WidgetRef ref,
    BusinessMemberModel member,
    bool canManage,
  ) {
    final title = member.displayName?.isNotEmpty == true
        ? member.displayName!
        : (member.email ?? member.uid);
    return ListTile(
      leading: const CircleAvatar(child: Icon(Icons.person_outline)),
      title: Text(title),
      subtitle: member.displayName != null && member.email != null
          ? Text(member.email!)
          : null,
      trailing: canManage && member.role != 'owner'
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButton<String>(
                  value: _businessRoles.contains(member.role)
                      ? member.role
                      : 'viewer',
                  items: _businessRoles
                      .map(
                        (role) => DropdownMenuItem(
                          value: role,
                          child: Text(_roleLabel(role)),
                        ),
                      )
                      .toList(),
                  onChanged: (role) async {
                    if (role == null) {
                      return;
                    }
                    try {
                      await ref
                          .read(businessRepositoryProvider)
                          .updateMemberRole(business.id, member.uid, role);
                      ref.invalidate(businessMembersProvider(business.id));
                    } catch (error) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              BusinessRepository.readableError(error),
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
                IconButton(
                  tooltip: 'Retirer le membre',
                  icon: const Icon(Icons.person_remove_outlined),
                  onPressed: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: const Text('Retirer ce membre ?'),
                        content: const Text(
                          'Son accès à cette entreprise sera désactivé.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.pop(dialogContext, false),
                            child: const Text('Annuler'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(dialogContext, true),
                            child: const Text('Retirer'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed != true) {
                      return;
                    }
                    try {
                      await ref
                          .read(businessRepositoryProvider)
                          .removeMember(business.id, member.uid);
                      ref.invalidate(businessMembersProvider(business.id));
                    } catch (error) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              BusinessRepository.readableError(error),
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
              ],
            )
          : Chip(label: Text(_roleLabel(member.role))),
    );
  }

  Future<void> _addMember(BuildContext context, WidgetRef ref) async {
    final emailController = TextEditingController();
    var role = 'viewer';
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Ajouter un membre'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Le membre doit déjà posséder un compte FinTrace.'),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'E-mail du compte',
                ),
              ),
              DropdownButtonFormField<String>(
                initialValue: role,
                decoration: const InputDecoration(labelText: 'Rôle'),
                items: _businessRoles
                    .map(
                      (item) => DropdownMenuItem(
                        value: item,
                        child: Text(_roleLabel(item)),
                      ),
                    )
                    .toList(),
                onChanged: (value) =>
                    setDialogState(() => role = value ?? 'viewer'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  await ref
                      .read(businessRepositoryProvider)
                      .addMember(business.id, emailController.text, role);
                  ref.invalidate(businessMembersProvider(business.id));
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext);
                  }
                } catch (error) {
                  if (dialogContext.mounted) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(
                        content: Text(BusinessRepository.readableError(error)),
                      ),
                    );
                  }
                }
              },
              child: const Text('Ajouter'),
            ),
          ],
        ),
      ),
    );
    emailController.dispose();
  }
}

class _EmptyBusinesses extends StatelessWidget {
  final VoidCallback onCreate;
  const _EmptyBusinesses({required this.onCreate});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.storefront_outlined, size: 56),
          const SizedBox(height: 12),
          const Text('Aucune entreprise associée.'),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add),
            label: const Text('Créer mon entreprise'),
          ),
        ],
      ),
    ),
  );
}

class _ErrorPanel extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorPanel({required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ],
      ),
    ),
  );
}

String _roleLabel(String role) => switch (role) {
  'owner' => 'Propriétaire',
  'admin' => 'Administrateur',
  'manager' => 'Gestionnaire',
  'member' => 'Membre',
  _ => 'Lecture seule',
};
