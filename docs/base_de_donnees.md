# Base de donnees

Appliquer les migrations avec la CLI Supabase, jamais a la main :

    supabase link --project-ref <ref>
    supabase db push

Regles :
- Une migration appliquee ne se modifie jamais : on en ajoute une nouvelle.
- Tester d'abord sur un projet Supabase de test, puis en production.
- Migration 026 : invitations d'enseignants par code et quota IA quotidien.

## Roles
- admin (direction) : cree l'ecole, genere les codes d'invitation, valide les fiches.
- teacher : rejoint l'ecole avec un code, voit uniquement sa classe.

## Invitations
- Direction : `select create_school_invitation(10, 7);` renvoie un code de 8 caracteres (10 usages, 7 jours).
- Enseignant : `select join_school_with_code('CODE');`
- Revocation : `select revoke_school_invitation('CODE');`
